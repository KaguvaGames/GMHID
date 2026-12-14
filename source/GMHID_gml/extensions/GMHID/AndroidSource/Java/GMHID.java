package ${YYAndroidPackageName};

import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.hardware.usb.UsbConstants;
import android.hardware.usb.UsbDevice;
import android.hardware.usb.UsbDeviceConnection;
import android.hardware.usb.UsbEndpoint;
import android.hardware.usb.UsbInterface;
import android.hardware.usb.UsbManager;
import android.os.Build;
import android.util.Log;

import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * GMHID for Android: USB HID devices through the USB host API (android.hardware.usb). hidapi does not run here, so
 * this class talks to the HID interfaces itself: interrupt IN / OUT endpoints for reports, class control requests
 * (GET_REPORT / SET_REPORT) for feature and input reports, GET_DESCRIPTOR for the report descriptor. The API and the
 * report layout match the desktop build (numbered reports start with their report ID).
 *
 * Paths are "<UsbDevice.getDeviceName()>:<interface number>", e.g. "/dev/bus/usb/001/002:0". Bluetooth HID devices
 * (gamepads, keyboards paired in Settings) are owned by the system and are not visible to apps.
 *
 * Threads: every hid_* entry point runs on the runner thread. Each open handle has a reader thread for its IN
 * endpoint. Broadcasts (permission, attach, detach) arrive on the main thread. Callbacks go through GMFunction.call,
 * which is thread-safe and delivers them on the next frame.
 */
public class GMHID extends GMHIDInternal {

    private static final String LOG_TAG = "GMHID";
    private static final String VERSION = "GMHID 1.0.0 (Android USB host)";

    // HidError
    private static final int OK = 0;
    private static final int INVALID_HANDLE = -1;
    private static final int INVALID_ARGUMENT = -2;
    private static final int NOT_FOUND = -3;
    private static final int ACCESS_DENIED = -4;
    private static final int OPEN_FAILED = -5;
    private static final int IO_FAILED = -6;
    private static final int DISCONNECTED = -7;
    private static final int BUSY = -9;
    private static final int BUFFER_TOO_SMALL = -10;
    private static final int NO_ACTIVITY = -100;

    private static final int USB_CLASS_HID = 3;
    private static final int MAX_REPORT = 4096;
    private static final int DEFAULT_QUEUE = 256;
    private static final int MAX_QUEUE = 4096;
    private static final int DEFAULT_INPUT_BUFFERS = 64;   // reports kept for hid_read, like an OS input buffer
    private static final int CONTROL_TIMEOUT_MS = 1000;
    private static final int WRITE_TIMEOUT_MS = 1000;
    private static final int READ_POLL_MS = 100;

    // HID class requests
    private static final int REQ_GET_REPORT = 0x01;
    private static final int REQ_SET_REPORT = 0x09;
    private static final int REPORT_INPUT = 1, REPORT_OUTPUT = 2, REPORT_FEATURE = 3;
    private static final int TYPE_IN_CLASS_IFACE = 0xA1;
    private static final int TYPE_OUT_CLASS_IFACE = 0x21;
    private static final int TYPE_IN_STD_IFACE = 0x81;
    private static final int TYPE_IN_STD_DEVICE = 0x80;

    // ---------------------------------------------------------------------------------------------------------------
    // State
    // ---------------------------------------------------------------------------------------------------------------

    private final Object initLock = new Object();
    private Context appContext = null;            // guarded by initLock
    private String permissionAction = null;       // guarded by initLock
    private boolean receiversRegistered = false;  // guarded by initLock

    private volatile GMFunction watchCallback = null;
    private final Object accessLock = new Object();
    private AccessRequest access = null;          // the one request waiting for the player, guarded by accessLock

    private final Map<Integer, Dev> handles = new ConcurrentHashMap<>();
    private final AtomicInteger nextHandle = new AtomicInteger(1);
    /** Usage page / usage read from report descriptors, by path: the enumeration shows them once a device was opened. */
    private final Map<String, int[]> knownUsages = new ConcurrentHashMap<>();

    private final Object errorLock = new Object();
    private String lastError = "";

    /** hid_request_access waiting for the player: asks for each device in turn, then calls back once. */
    private static final class AccessRequest {
        final GMFunction callback;
        final int vendorId, productId, usagePage, usage;
        final ArrayDeque<UsbDevice> remaining = new ArrayDeque<>();
        UsbDevice current = null;

        AccessRequest(GMFunction callback, int vendorId, int productId, int usagePage, int usage) {
            this.callback = callback;
            this.vendorId = vendorId;
            this.productId = productId;
            this.usagePage = usagePage;
            this.usage = usage;
        }
    }

    /** One open interface. It stays in `handles` (valid) until hid_close, even after it was unplugged. */
    private final class Dev {
        final int handle;
        final String path;
        final UsbDevice device;
        final UsbInterface iface;
        final UsbDeviceConnection connection;
        final UsbEndpoint in, out;
        final GMFunction callback;
        final HidDeviceInfo info;
        final byte[] descriptor;
        final boolean numbered;

        final Object ioLock = new Object();           // serializes writes and control transfers
        final Object qLock = new Object();            // guards everything below; notified when a report arrives
        final ArrayDeque<byte[]> queue = new ArrayDeque<>();
        int mode = -1;                                // -1 none (hid_read), else HidReadMode value
        int queueCap = DEFAULT_QUEUE;
        int inputBuffers = DEFAULT_INPUT_BUFFERS;
        boolean notified = false;
        long dropped = 0;
        volatile boolean nonblocking = true;
        volatile boolean gone = false;                // unplugged: no more I/O
        volatile boolean closed = false;
        Thread reader;

        Dev(int handle, String path, UsbDevice device, UsbInterface iface, UsbDeviceConnection connection,
            UsbEndpoint in, UsbEndpoint out, GMFunction callback, HidDeviceInfo info, byte[] descriptor,
            boolean numbered) {
            this.handle = handle;
            this.path = path;
            this.device = device;
            this.iface = iface;
            this.connection = connection;
            this.in = in;
            this.out = out;
            this.callback = callback;
            this.info = info;
            this.descriptor = descriptor;
            this.numbered = numbered;
        }

        void post(HidEvent e) {
            if (!closed) callback.call(e);
        }

        // Reader thread: interrupt IN transfers. A timeout and an error both return -1, so a lost device is noticed
        // through the detach broadcast, or here when it has left the device list.
        void readLoop() {
            int packet = Math.max(1, Math.min(in.getMaxPacketSize(), MAX_REPORT));
            byte[] buf = new byte[packet];
            int misses = 0;
            while (!closed && !gone) {
                int n;
                try {
                    n = connection.bulkTransfer(in, buf, buf.length, READ_POLL_MS);
                } catch (Exception e) {
                    n = -1;
                }
                if (closed || gone) break;
                if (n <= 0) {
                    if (++misses % 20 == 0 && !present(device)) {
                        markGone(this, "device " + path + " was unplugged");
                        break;
                    }
                    continue;
                }
                misses = 0;
                byte[] report = new byte[n];
                System.arraycopy(buf, 0, report, 0, n);
                deliver(report);
            }
        }

        void deliver(byte[] report) {
            int rid = numbered ? (report[0] & 0xFF) : 0;
            HidEvent e = null;
            synchronized (qLock) {
                if (mode == HidReadMode.Events.value()) {
                    e = event(HidEventType.Input, handle, OK, "", rid, report.length, toList(report), null);
                } else {
                    boolean queued = (mode == HidReadMode.Queue.value());
                    int cap = queued ? queueCap : inputBuffers;
                    while (queue.size() >= cap) {
                        queue.pollFirst();
                        if (queued) dropped++;
                    }
                    queue.addLast(report);
                    qLock.notifyAll();
                    if (queued && !notified) {
                        notified = true;
                        e = event(HidEventType.Input, handle, OK, "", 0, queue.size(), null, null);
                    }
                }
            }
            if (e != null) post(e);
        }
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Helpers
    // ---------------------------------------------------------------------------------------------------------------

    private int fail(int error, String message) {
        synchronized (errorLock) {
            lastError = message;
        }
        Log.w(LOG_TAG, message);
        return error;
    }

    private static String safe(String s) {
        return s == null ? "" : s;
    }

    private static List<Double> toList(byte[] b) {
        List<Double> out = new ArrayList<>(b == null ? 0 : b.length);
        if (b != null) for (byte x : b) out.add((double) (x & 0xFF));
        return out;
    }

    private static HidEvent event(HidEventType type, int handle, int error, String message, int reportId, int size,
                                  List<Double> data, HidDeviceInfo device) {
        return new HidEvent(type, handle, error, safe(message), reportId, size,
                data == null ? new ArrayList<>() : data, Optional.ofNullable(device));
    }

    /** Registers the broadcast receivers once. Returns false when there is no activity yet. */
    private boolean ensureInit() {
        synchronized (initLock) {
            if (receiversRegistered) return true;
            Activity activity = RunnerActivity.CurrentActivity;
            if (activity == null) {
                fail(NO_ACTIVITY, "the game activity is not available yet");
                return false;
            }
            appContext = activity.getApplicationContext();
            permissionAction = appContext.getPackageName() + ".GMHID_USB_PERMISSION";
            IntentFilter permissionFilter = new IntentFilter(permissionAction);
            IntentFilter usbFilter = new IntentFilter();
            usbFilter.addAction(UsbManager.ACTION_USB_DEVICE_ATTACHED);
            usbFilter.addAction(UsbManager.ACTION_USB_DEVICE_DETACHED);
            try {
                if (Build.VERSION.SDK_INT >= 33) {
                    // Our own permission broadcast: not exported. Attach / detach are protected system broadcasts,
                    // which reach a not-exported receiver too.
                    appContext.registerReceiver(permissionReceiver, permissionFilter, Context.RECEIVER_NOT_EXPORTED);
                    appContext.registerReceiver(usbReceiver, usbFilter, Context.RECEIVER_NOT_EXPORTED);
                } else {
                    appContext.registerReceiver(permissionReceiver, permissionFilter);
                    appContext.registerReceiver(usbReceiver, usbFilter);
                }
            } catch (Exception e) {
                fail(IO_FAILED, "could not register the USB receivers: " + e);
                return false;
            }
            receiversRegistered = true;
            return true;
        }
    }

    private UsbManager usbManager() {
        Context ctx;
        synchronized (initLock) {
            ctx = appContext;
        }
        return ctx == null ? null : (UsbManager) ctx.getSystemService(Context.USB_SERVICE);
    }

    private boolean present(UsbDevice device) {
        UsbManager m = usbManager();
        try {
            return m != null && m.getDeviceList().containsKey(device.getDeviceName());
        } catch (Exception e) {
            return true;   // can't tell: keep going
        }
    }

    private static boolean hasPermission(UsbManager m, UsbDevice d) {
        try {
            return m != null && d != null && m.hasPermission(d);
        } catch (Exception e) {
            return false;
        }
    }

    private static String pathOf(UsbDevice d, UsbInterface i) {
        return d.getDeviceName() + ":" + i.getId();
    }

    /** "/dev/bus/usb/001/002:1" -> {"/dev/bus/usb/001/002", "1"}; null when there is no interface part. */
    private static String[] splitPath(String path) {
        if (path == null) return null;
        int colon = path.lastIndexOf(':');
        if (colon <= 0 || colon < path.lastIndexOf('/') || colon == path.length() - 1) return null;
        return new String[] { path.substring(0, colon), path.substring(colon + 1) };
    }

    /** "1.10" (UsbDevice.getVersion, the BCD written out) -> 0x0110. */
    private static int releaseNumber(UsbDevice d) {
        if (Build.VERSION.SDK_INT < 23) return 0;
        try {
            String v = d.getVersion();
            if (v == null) return 0;
            String[] parts = v.split("\\.");
            int major = Integer.parseInt(parts[0], 16);
            int minor = parts.length > 1 ? Integer.parseInt((parts[1] + "00").substring(0, 2), 16) : 0;
            return ((major & 0xFF) << 8) | (minor & 0xFF);
        } catch (Exception e) {
            return 0;
        }
    }

    private HidDeviceInfo describe(UsbManager m, UsbDevice d, UsbInterface i) {
        String path = pathOf(d, i);
        boolean allowed = hasPermission(m, d);
        String serial = "", manufacturer = "", product = "";
        // Android 10+ throws SecurityException for the serial number until the player allowed the device
        try { serial = safe(d.getSerialNumber()); } catch (Exception ignored) { }
        try { manufacturer = safe(d.getManufacturerName()); } catch (Exception ignored) { }
        try { product = safe(d.getProductName()); } catch (Exception ignored) { }
        int page = 0, usage = 0;
        int[] known = knownUsages.get(path);
        if (known != null) {
            page = known[0];
            usage = known[1];
        } else if (i.getInterfaceSubclass() == 1) {
            // boot interface: its protocol says what it is
            if (i.getInterfaceProtocol() == 1) { page = 1; usage = 6; }
            else if (i.getInterfaceProtocol() == 2) { page = 1; usage = 2; }
        }
        return new HidDeviceInfo(path, d.getVendorId() & 0xFFFF, d.getProductId() & 0xFFFF, serial,
                releaseNumber(d), manufacturer, product, page, usage, i.getId(), HidBusType.Usb, allowed);
    }

    private static List<UsbInterface> hidInterfaces(UsbDevice d) {
        List<UsbInterface> out = new ArrayList<>();
        List<Integer> seen = new ArrayList<>();
        for (int k = 0; k < d.getInterfaceCount(); k++) {
            UsbInterface i = d.getInterface(k);
            // alternate settings repeat the interface number: list each interface once
            if (i.getInterfaceClass() == USB_CLASS_HID && !seen.contains(i.getId())) {
                out.add(i);
                seen.add(i.getId());
            }
        }
        return out;
    }

    /** HID interfaces matching the filters (0 = any); `devices` (when given) gets each matching UsbDevice once. */
    private List<HidDeviceInfo> collect(int vendorId, int productId, int usagePage, int usage, List<UsbDevice> devices) {
        List<HidDeviceInfo> out = new ArrayList<>();
        UsbManager m = usbManager();
        if (m == null) return out;
        Map<String, UsbDevice> list;
        try {
            list = m.getDeviceList();
        } catch (Exception e) {
            fail(IO_FAILED, "UsbManager.getDeviceList failed: " + e);
            return out;
        }
        List<String> names = new ArrayList<>(list.keySet());
        Collections.sort(names);
        for (String name : names) {
            UsbDevice d = list.get(name);
            if (d == null) continue;
            if (vendorId != 0 && (d.getVendorId() & 0xFFFF) != vendorId) continue;
            if (productId != 0 && (d.getProductId() & 0xFFFF) != productId) continue;
            boolean added = false;
            for (UsbInterface i : hidInterfaces(d)) {
                HidDeviceInfo info = describe(m, d, i);
                if (usagePage != 0 && info.usage_page() != usagePage) continue;
                if (usage != 0 && info.usage() != usage) continue;
                out.add(info);
                if (devices != null && !added) {
                    devices.add(d);
                    added = true;
                }
            }
        }
        return out;
    }

    private Dev getDev(int handle, String fn) {
        Dev d = handles.get(handle);
        if (d == null) fail(INVALID_HANDLE, fn + ": invalid handle " + handle);
        return d;
    }

    private boolean checkSpan(String fn, ByteBuffer data, int offset, int size) {
        if (data == null || offset < 0 || size < 0 || (long) offset + size > data.capacity()) {
            fail(INVALID_ARGUMENT, fn + ": offset " + offset + " + size " + size + " is outside the buffer ("
                    + (data == null ? 0 : data.capacity()) + " bytes)");
            return false;
        }
        return true;
    }

    private static byte[] readSpan(ByteBuffer buffer, int offset, int size) {
        byte[] bytes = new byte[size];
        ByteBuffer view = buffer.duplicate();
        view.clear();
        view.position(offset);
        view.get(bytes, 0, size);
        return bytes;
    }

    private static void writeSpan(ByteBuffer buffer, int offset, byte[] bytes, int n) {
        ByteBuffer view = buffer.duplicate();
        view.clear();
        view.position(offset);
        view.put(bytes, 0, n);
    }

    private void markGone(Dev d, String why) {
        synchronized (d.qLock) {
            if (d.gone) return;
            d.gone = true;
            d.qLock.notifyAll();
        }
        fail(DISCONNECTED, why);
        d.post(event(HidEventType.Closed, d.handle, DISCONNECTED, why, 0, 0, null, null));
    }

    private static void closeQuietly(Dev d) {
        synchronized (d.qLock) {
            d.closed = true;
            d.qLock.notifyAll();
        }
        Thread t = d.reader;
        if (t != null && t != Thread.currentThread()) {
            try {
                t.join(READ_POLL_MS * 5);
            } catch (InterruptedException ignored) {
                Thread.currentThread().interrupt();
            }
        }
        try { d.connection.releaseInterface(d.iface); } catch (Exception ignored) { }
        try { d.connection.close(); } catch (Exception ignored) { }
    }

    /** {usage page, usage} of the first top-level collection, and 1 when any Report ID item is used. */
    private static int[] summarize(byte[] desc) {
        int page = 0, usage = 0, depth = 0, numbered = 0;
        boolean have = false;
        int i = 0, len = desc.length;
        while (i < len) {
            int b = desc[i] & 0xFF;
            if (b == 0xFE) {                      // long item
                if (i + 2 >= len) break;
                i += 3 + (desc[i + 1] & 0xFF);
                continue;
            }
            int size = b & 3;
            if (size == 3) size = 4;
            int tag = b & 0xFC;
            long v = 0;
            for (int k = 0; k < size && i + 1 + k < len; k++) v |= (long) (desc[i + 1 + k] & 0xFF) << (8 * k);
            switch (tag) {
                case 0x84: numbered = 1; break;                                         // Report ID
                case 0x04: if (depth == 0 && !have) page = (int) (v & 0xFFFF); break;   // Usage Page
                case 0x08:                                                              // Usage
                    if (depth == 0 && !have) {
                        if (size == 4) { page = (int) ((v >> 16) & 0xFFFF); usage = (int) (v & 0xFFFF); }
                        else usage = (int) (v & 0xFFFF);
                    }
                    break;
                case 0xA0: if (depth == 0 && usage != 0) have = true; depth++; break;   // Collection
                case 0xC0: if (depth > 0) depth--; break;                               // End Collection
                default: break;
            }
            i += 1 + size;
        }
        return new int[] { page, usage, numbered };
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Broadcast receivers (main thread)
    // ---------------------------------------------------------------------------------------------------------------

    private final BroadcastReceiver permissionReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            String action;
            synchronized (initLock) {
                action = permissionAction;
            }
            if (intent == null || action == null || !action.equals(intent.getAction())) return;
            continueAccess();   // granted or not: UsbManager.hasPermission tells at the end
        }
    };

    private final BroadcastReceiver usbReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            if (intent == null) return;
            String action = intent.getAction();
            UsbDevice device = intent.getParcelableExtra(UsbManager.EXTRA_DEVICE);
            if (device == null || action == null) return;
            boolean attached = UsbManager.ACTION_USB_DEVICE_ATTACHED.equals(action);
            boolean detached = UsbManager.ACTION_USB_DEVICE_DETACHED.equals(action);
            if (!attached && !detached) return;
            List<UsbInterface> ifaces = hidInterfaces(device);
            if (ifaces.isEmpty()) return;   // not a HID device
            String name = device.getDeviceName();
            boolean askedThis = false;
            if (detached) {
                // its open handles get Closed first, then the watch callback gets DeviceRemoved
                for (Dev d : new ArrayList<>(handles.values())) {
                    if (d.device.getDeviceName().equals(name)) markGone(d, "device " + d.path + " was unplugged");
                }
                synchronized (accessLock) {
                    if (access != null && access.current != null && access.current.getDeviceName().equals(name)) {
                        access.current = null;   // its permission answer may never come
                        askedThis = true;
                    }
                }
                for (UsbInterface i : ifaces) knownUsages.remove(pathOf(device, i));
            }
            GMFunction cb = watchCallback;
            if (cb != null) {
                UsbManager m = usbManager();
                HidEventType type = attached ? HidEventType.DeviceAdded : HidEventType.DeviceRemoved;
                for (UsbInterface i : ifaces) cb.call(event(type, 0, OK, "", 0, 0, null, describe(m, device, i)));
            }
            if (askedThis) continueAccess();
        }
    };

    /** Asks for the next device of the waiting hid_request_access, or answers it once every device was asked. */
    private void continueAccess() {
        for (int guard = 0; guard < 256; guard++) {
            AccessRequest done = null;
            UsbDevice ask = null;
            synchronized (accessLock) {
                AccessRequest r = access;
                if (r == null) return;
                UsbManager m = usbManager();
                while (ask == null && !r.remaining.isEmpty()) {
                    UsbDevice d = r.remaining.pollFirst();
                    if (d != null && present(d) && !hasPermission(m, d)) ask = d;
                }
                r.current = ask;
                if (ask == null) {
                    done = r;
                    access = null;
                }
            }
            if (done != null) {
                finishAccess(done);
                return;
            }
            if (requestPermission(ask)) return;   // the answer comes as a broadcast
        }
    }

    private boolean requestPermission(UsbDevice device) {
        try {
            Context ctx;
            String action;
            synchronized (initLock) {
                ctx = appContext;
                action = permissionAction;
            }
            Intent intent = new Intent(action);
            intent.setPackage(ctx.getPackageName());
            // FLAG_MUTABLE: the system must add EXTRA_DEVICE and EXTRA_PERMISSION_GRANTED to this intent.
            int flags = PendingIntent.FLAG_UPDATE_CURRENT;
            if (Build.VERSION.SDK_INT >= 31) flags |= PendingIntent.FLAG_MUTABLE;
            PendingIntent pending = PendingIntent.getBroadcast(ctx, device.getDeviceName().hashCode(), intent, flags);
            usbManager().requestPermission(device, pending);
            return true;
        } catch (Exception e) {
            fail(IO_FAILED, "permission request failed: " + e);
            return false;
        }
    }

    private void finishAccess(AccessRequest r) {
        List<HidDeviceInfo> devices = collect(r.vendorId, r.productId, r.usagePage, r.usage, null);
        boolean any = false;
        for (HidDeviceInfo i : devices) if (i.has_access()) any = true;
        if (devices.isEmpty()) {
            String message = "no HID device matches (it was unplugged)";
            fail(NOT_FOUND, message);
            r.callback.call(new HidAccessResult(false, NOT_FOUND, message, devices));
        } else if (any) {
            r.callback.call(new HidAccessResult(true, OK, "", devices));
        } else {
            String message = "the player denied access";
            fail(ACCESS_DENIED, message);
            r.callback.call(new HidAccessResult(false, ACCESS_DENIED, message, devices));
        }
        r.callback.release();
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Lifecycle
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public void onDestroy() {
        hid_shutdown();
        synchronized (initLock) {
            if (receiversRegistered && appContext != null) {
                try { appContext.unregisterReceiver(permissionReceiver); } catch (Exception ignored) { }
                try { appContext.unregisterReceiver(usbReceiver); } catch (Exception ignored) { }
            }
            receiversRegistered = false;
        }
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Library
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public String hid_get_version() {
        return VERSION;
    }

    @Override
    public String hid_last_error() {
        synchronized (errorLock) {
            return lastError;
        }
    }

    @Override
    public boolean hid_is_supported() {
        Activity activity = RunnerActivity.CurrentActivity;
        if (activity == null) return false;
        try {
            return activity.getPackageManager().hasSystemFeature(PackageManager.FEATURE_USB_HOST);
        } catch (Exception e) {
            return false;
        }
    }

    @Override
    public void hid_shutdown() {
        GMFunction w = watchCallback;
        watchCallback = null;
        if (w != null) w.release();
        AccessRequest r;
        synchronized (accessLock) {
            r = access;
            access = null;
        }
        if (r != null) r.callback.release();
        for (Dev d : new ArrayList<>(handles.values())) {
            closeQuietly(d);
            d.callback.release();
        }
        handles.clear();
    }

    @Override
    public int hid_get_open_count() {
        return handles.size();
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Finding devices
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public List<HidDeviceInfo> hid_enumerate(int vendor_id, int product_id) {
        if (vendor_id < 0 || vendor_id > 0xFFFF || product_id < 0 || product_id > 0xFFFF) {
            fail(INVALID_ARGUMENT, "hid_enumerate: vendor_id / product_id must be 0-65535");
            return new ArrayList<>();
        }
        if (!ensureInit()) return new ArrayList<>();
        return collect(vendor_id, product_id, 0, 0, null);
    }

    @Override
    public int hid_watch(GMFunction callback, int interval_ms) {
        if (interval_ms == 0) interval_ms = 1000;
        if (interval_ms < 100 || interval_ms > 10000) {
            callback.release();
            return fail(INVALID_ARGUMENT, "hid_watch: interval_ms must be 100-10000 (0 = 1000)");
        }
        if (!ensureInit()) {
            callback.release();
            return NO_ACTIVITY;
        }
        GMFunction old = watchCallback;
        watchCallback = callback;   // attach / detach broadcasts: the interval is not used
        if (old != null) old.release();
        return OK;
    }

    @Override
    public int hid_unwatch() {
        GMFunction old = watchCallback;
        watchCallback = null;
        if (old != null) old.release();
        return OK;
    }

    @Override
    public int hid_request_access(int vendor_id, int product_id, int usage_page, int usage, GMFunction callback) {
        if (vendor_id < 0 || vendor_id > 0xFFFF || product_id < 0 || product_id > 0xFFFF
                || usage_page < 0 || usage_page > 0xFFFF || usage < 0 || usage > 0xFFFF) {
            String message = "hid_request_access: every filter must be 0-65535";
            fail(INVALID_ARGUMENT, message);
            callback.call(new HidAccessResult(false, INVALID_ARGUMENT, message, new ArrayList<>()));
            callback.release();
            return INVALID_ARGUMENT;
        }
        if (!ensureInit()) {
            callback.call(new HidAccessResult(false, NO_ACTIVITY, hid_last_error(), new ArrayList<>()));
            callback.release();
            return NO_ACTIVITY;
        }
        List<UsbDevice> devices = new ArrayList<>();
        List<HidDeviceInfo> infos = collect(vendor_id, product_id, usage_page, usage, devices);
        if (infos.isEmpty()) {
            String message = "no HID device matches";
            fail(NOT_FOUND, message);
            callback.call(new HidAccessResult(false, NOT_FOUND, message, infos));
            callback.release();
            return OK;
        }
        UsbManager m = usbManager();
        List<UsbDevice> ask = new ArrayList<>();
        for (UsbDevice d : devices) if (!hasPermission(m, d)) ask.add(d);
        if (ask.isEmpty()) {
            callback.call(new HidAccessResult(true, OK, "", infos));
            callback.release();
            return OK;
        }
        AccessRequest r = new AccessRequest(callback, vendor_id, product_id, usage_page, usage);
        r.remaining.addAll(ask);
        synchronized (accessLock) {
            if (access != null) {
                String message = "hid_request_access: another request is waiting for the player";
                fail(BUSY, message);
                callback.call(new HidAccessResult(false, BUSY, message, infos));
                callback.release();
                return BUSY;
            }
            access = r;
        }
        continueAccess();
        return OK;
    }

    @Override
    public boolean hid_has_access(String path) {
        String[] parts = splitPath(path);
        if (parts == null || !ensureInit()) return false;
        UsbManager m = usbManager();
        try {
            return hasPermission(m, m.getDeviceList().get(parts[0]));
        } catch (Exception e) {
            return false;
        }
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Opening
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public int hid_open(int vendor_id, int product_id, String serial_number, GMFunction callback) {
        if (vendor_id <= 0 || vendor_id > 0xFFFF || product_id < 0 || product_id > 0xFFFF) {
            callback.release();
            return fail(INVALID_ARGUMENT, "hid_open: vendor_id must be 1-65535 and product_id 0-65535");
        }
        if (!ensureInit()) {
            callback.release();
            return NO_ACTIVITY;
        }
        String serial = safe(serial_number);
        for (HidDeviceInfo info : collect(vendor_id, product_id, 0, 0, null)) {
            if (!serial.isEmpty() && !serial.equals(info.serial_number())) continue;
            return openPath(info.path(), callback, "hid_open");
        }
        callback.release();
        return fail(NOT_FOUND, "hid_open: no HID device " + String.format("%04x:%04x", vendor_id, product_id)
                + (serial.isEmpty() ? "" : " with serial " + serial + " (serial numbers show only once access was allowed)"));
    }

    @Override
    public int hid_open_path(String path, GMFunction callback) {
        if (path == null || path.isEmpty()) {
            callback.release();
            return fail(INVALID_ARGUMENT, "hid_open_path: empty path");
        }
        if (!ensureInit()) {
            callback.release();
            return NO_ACTIVITY;
        }
        return openPath(path, callback, "hid_open_path");
    }

    private int openPath(String path, GMFunction callback, String fn) {
        int result = openInternal(path, callback, fn);
        if (result < 0) callback.release();
        return result;
    }

    private int openInternal(String path, GMFunction callback, String fn) {
        String[] parts = splitPath(path);
        UsbManager m = usbManager();
        if (parts == null || m == null) return fail(NOT_FOUND, fn + ": no HID device '" + path + "'");
        UsbDevice device;
        int ifaceId;
        try {
            device = m.getDeviceList().get(parts[0]);
            ifaceId = Integer.parseInt(parts[1]);
        } catch (Exception e) {
            return fail(NOT_FOUND, fn + ": no HID device '" + path + "'");
        }
        if (device == null) return fail(NOT_FOUND, fn + ": no HID device '" + path + "' (unplugged?)");
        UsbInterface iface = null;
        for (UsbInterface i : hidInterfaces(device)) if (i.getId() == ifaceId) iface = i;
        if (iface == null) return fail(NOT_FOUND, fn + ": '" + path + "' is not a HID interface");
        if (!hasPermission(m, device))
            return fail(ACCESS_DENIED, fn + ": no access to '" + path + "' (call hid_request_access first)");

        UsbEndpoint in = null, out = null;
        for (int k = 0; k < iface.getEndpointCount(); k++) {
            UsbEndpoint e = iface.getEndpoint(k);
            if (e.getType() != UsbConstants.USB_ENDPOINT_XFER_INT) continue;
            if (e.getDirection() == UsbConstants.USB_DIR_IN && in == null) in = e;
            if (e.getDirection() == UsbConstants.USB_DIR_OUT && out == null) out = e;
        }
        if (in == null) return fail(OPEN_FAILED, fn + ": '" + path + "' has no interrupt IN endpoint");

        UsbDeviceConnection c;
        try {
            c = m.openDevice(device);
        } catch (Exception e) {
            return fail(ACCESS_DENIED, fn + ": could not open '" + path + "': " + e);
        }
        if (c == null) return fail(OPEN_FAILED, fn + ": could not open '" + path + "'");
        // force: detach the kernel's driver (a keyboard or mouse stops working for the system while the game has it)
        if (!c.claimInterface(iface, true)) {
            c.close();
            return fail(OPEN_FAILED, fn + ": could not claim interface " + ifaceId + " of '" + path + "'");
        }

        // report descriptor: GET_DESCRIPTOR (type 0x22) to the interface
        byte[] buf = new byte[MAX_REPORT];
        int dl = -1;
        try {
            dl = c.controlTransfer(TYPE_IN_STD_IFACE, 0x06, 0x2200, ifaceId, buf, buf.length, CONTROL_TIMEOUT_MS);
        } catch (Exception ignored) { }
        byte[] descriptor = new byte[Math.max(dl, 0)];
        if (dl > 0) System.arraycopy(buf, 0, descriptor, 0, dl);
        int[] sum = summarize(descriptor);
        if (sum[0] != 0 || sum[1] != 0) knownUsages.put(path, new int[] { sum[0], sum[1] });

        HidDeviceInfo info = describe(m, device, iface);
        int handle = nextHandle.getAndIncrement();
        Dev d = new Dev(handle, path, device, iface, c, in, out, callback, info, descriptor, sum[2] != 0);
        handles.put(handle, d);
        d.post(event(HidEventType.Opened, handle, OK, "", 0, 0, null, info));
        Thread t = new Thread(d::readLoop, "GMHID reader " + handle);
        t.setDaemon(true);
        d.reader = t;
        t.start();
        return handle;
    }

    @Override
    public int hid_close(int handle) {
        Dev d = handles.remove(handle);
        if (d == null) return fail(INVALID_HANDLE, "hid_close: invalid handle " + handle);
        closeQuietly(d);
        d.callback.release();
        return OK;
    }

    @Override
    public boolean hid_is_open(int handle) {
        Dev d = handles.get(handle);
        return d != null && !d.gone;
    }

    @Override
    public Optional<HidDeviceInfo> hid_get_device_info(int handle) {
        Dev d = getDev(handle, "hid_get_device_info");
        return d == null ? Optional.empty() : Optional.of(d.info);
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Reading
    // ---------------------------------------------------------------------------------------------------------------

    @Override
    public int hid_set_nonblocking(int handle, boolean nonblocking) {
        Dev d = getDev(handle, "hid_set_nonblocking");
        if (d == null) return INVALID_HANDLE;
        d.nonblocking = nonblocking;
        return OK;
    }

    private int readCommon(int handle, ByteBuffer buffer, int offset, int size, int timeoutMs, boolean followMode,
                           String fn) {
        Dev d = getDev(handle, fn);
        if (d == null) return INVALID_HANDLE;
        if (!checkSpan(fn, buffer, offset, size)) return INVALID_ARGUMENT;
        if (timeoutMs < -1) return fail(INVALID_ARGUMENT, fn + ": timeout_ms must be -1 or more");
        if (size == 0) return fail(INVALID_ARGUMENT, fn + ": size must be at least 1");
        // hid_read follows the handle's blocking mode; hid_read_timeout its own timeout
        int wait = followMode ? (d.nonblocking ? 0 : -1) : timeoutMs;
        byte[] rep;
        synchronized (d.qLock) {
            if (d.mode == HidReadMode.Events.value())
                return fail(BUSY, fn + ": hid_read_start(Events) is delivering this handle's reports");
            long deadline = System.currentTimeMillis() + Math.max(wait, 0);
            while (d.queue.isEmpty() && !d.gone && !d.closed && wait != 0) {
                long left = deadline - System.currentTimeMillis();
                if (wait > 0 && left <= 0) break;
                try {
                    d.qLock.wait(wait < 0 ? 0 : left);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    break;
                }
                if (d.mode == HidReadMode.Events.value()) break;
            }
            rep = d.queue.pollFirst();
            if (d.queue.isEmpty()) d.notified = false;
        }
        if (rep == null) {
            if (d.gone) return fail(DISCONNECTED, fn + ": the device was disconnected");
            return 0;
        }
        int n = Math.min(rep.length, size);
        writeSpan(buffer, offset, rep, n);
        return n;
    }

    @Override
    public int hid_read(int handle, ByteBuffer buffer, int offset, int size) {
        return readCommon(handle, buffer, offset, size, 0, true, "hid_read");
    }

    @Override
    public int hid_read_timeout(int handle, ByteBuffer buffer, int offset, int size, int timeout_ms) {
        return readCommon(handle, buffer, offset, size, timeout_ms, false, "hid_read_timeout");
    }

    @Override
    public int hid_read_start(int handle, HidReadMode mode, int queue_size) {
        Dev d = getDev(handle, "hid_read_start");
        if (d == null) return INVALID_HANDLE;
        if (mode == null) return fail(INVALID_ARGUMENT, "hid_read_start: mode must be HidReadMode.Events or HidReadMode.Queue");
        if (queue_size == 0) queue_size = DEFAULT_QUEUE;
        if (queue_size < 1 || queue_size > MAX_QUEUE)
            return fail(INVALID_ARGUMENT, "hid_read_start: queue_size must be 1-4096 (0 = 256)");
        if (d.gone) return fail(DISCONNECTED, "hid_read_start: the device was disconnected");
        List<HidEvent> flush = new ArrayList<>();
        synchronized (d.qLock) {
            d.queueCap = queue_size;
            while (d.queue.size() > d.queueCap) {
                d.queue.pollFirst();
                d.dropped++;
            }
            d.mode = mode.value();
            d.notified = false;
            if (mode == HidReadMode.Events) {
                // reports already waiting go out as events, in order
                for (byte[] r : d.queue) {
                    int rid = d.numbered ? (r[0] & 0xFF) : 0;
                    flush.add(event(HidEventType.Input, handle, OK, "", rid, r.length, toList(r), null));
                }
                d.queue.clear();
            } else if (!d.queue.isEmpty()) {
                d.notified = true;
                flush.add(event(HidEventType.Input, handle, OK, "", 0, d.queue.size(), null, null));
            }
            d.qLock.notifyAll();   // a blocked hid_read gives up when Events mode starts
        }
        for (HidEvent e : flush) d.post(e);
        return OK;
    }

    @Override
    public int hid_read_stop(int handle) {
        Dev d = getDev(handle, "hid_read_stop");
        if (d == null) return INVALID_HANDLE;
        synchronized (d.qLock) {
            d.mode = -1;
            d.queue.clear();
            d.notified = false;
        }
        return OK;
    }

    @Override
    public int hid_get_dropped_count(int handle) {
        Dev d = getDev(handle, "hid_get_dropped_count");
        if (d == null) return INVALID_HANDLE;
        synchronized (d.qLock) {
            return (int) Math.min(d.dropped, Integer.MAX_VALUE);
        }
    }

    @Override
    public int hid_set_input_buffers(int handle, int count) {
        Dev d = getDev(handle, "hid_set_input_buffers");
        if (d == null) return INVALID_HANDLE;
        if (count < 1 || count > 1024) return fail(INVALID_ARGUMENT, "hid_set_input_buffers: count must be 1-1024");
        synchronized (d.qLock) {
            d.inputBuffers = count;
        }
        return OK;
    }

    // ---------------------------------------------------------------------------------------------------------------
    // Reports
    // ---------------------------------------------------------------------------------------------------------------

    /** Checks shared by the send functions: the bytes to send, or null with the error in err[0]. */
    private byte[] sendPrep(int handle, ByteBuffer buffer, int offset, int size, String fn, int[] err, Dev[] out) {
        Dev d = getDev(handle, fn);
        if (d == null) { err[0] = INVALID_HANDLE; return null; }
        if (!checkSpan(fn, buffer, offset, size)) { err[0] = INVALID_ARGUMENT; return null; }
        if (size < 1) { err[0] = fail(INVALID_ARGUMENT, fn + ": size must be at least 1 (the report ID byte)"); return null; }
        if (d.gone) { err[0] = fail(DISCONNECTED, fn + ": the device was disconnected"); return null; }
        out[0] = d;
        return readSpan(buffer, offset, size);
    }

    private int ioFailure(Dev d, String message) {
        if (!present(d.device)) {
            markGone(d, "device " + d.path + " was unplugged");
            return DISCONNECTED;
        }
        return fail(IO_FAILED, message);
    }

    /** SET_REPORT. hidapi's layout: the first byte is the report ID (0 = unnumbered: not sent, but counted). */
    private int setReport(Dev d, int type, byte[] bytes, String fn) {
        int rid = bytes[0] & 0xFF;
        int skip = (rid == 0) ? 1 : 0;
        int n;
        synchronized (d.ioLock) {
            try {
                n = d.connection.controlTransfer(TYPE_OUT_CLASS_IFACE, REQ_SET_REPORT, (type << 8) | rid, d.iface.getId(),
                        bytes, skip, bytes.length - skip, CONTROL_TIMEOUT_MS);
            } catch (Exception e) {
                n = -1;
            }
        }
        if (n < 0) return ioFailure(d, fn + ": SET_REPORT failed");
        return n + skip;
    }

    @Override
    public int hid_write(int handle, ByteBuffer buffer, int offset, int size) {
        int[] err = new int[1];
        Dev[] dv = new Dev[1];
        byte[] bytes = sendPrep(handle, buffer, offset, size, "hid_write", err, dv);
        if (bytes == null) return err[0];
        Dev d = dv[0];
        if (d.out == null) return setReport(d, REPORT_OUTPUT, bytes, "hid_write");   // no OUT endpoint: control pipe
        int skip = ((bytes[0] & 0xFF) == 0) ? 1 : 0;
        int n;
        synchronized (d.ioLock) {
            try {
                n = d.connection.bulkTransfer(d.out, bytes, skip, bytes.length - skip, WRITE_TIMEOUT_MS);
            } catch (Exception e) {
                n = -1;
            }
        }
        if (n < 0) return ioFailure(d, "hid_write: the interrupt OUT transfer failed");
        return n + skip;
    }

    @Override
    public int hid_send_output_report(int handle, ByteBuffer buffer, int offset, int size) {
        int[] err = new int[1];
        Dev[] dv = new Dev[1];
        byte[] bytes = sendPrep(handle, buffer, offset, size, "hid_send_output_report", err, dv);
        if (bytes == null) return err[0];
        return setReport(dv[0], REPORT_OUTPUT, bytes, "hid_send_output_report");
    }

    @Override
    public int hid_send_feature_report(int handle, ByteBuffer buffer, int offset, int size) {
        int[] err = new int[1];
        Dev[] dv = new Dev[1];
        byte[] bytes = sendPrep(handle, buffer, offset, size, "hid_send_feature_report", err, dv);
        if (bytes == null) return err[0];
        return setReport(dv[0], REPORT_FEATURE, bytes, "hid_send_feature_report");
    }

    /** GET_REPORT, laid out like hidapi's (report ID first); null on failure with the error in err[0]. */
    private byte[] getReport(Dev d, int type, int rid, int max, String fn, int[] err) {
        byte[] buf = new byte[Math.max(max, 1)];
        int skip = (rid == 0) ? 1 : 0;   // unnumbered: the device sends no ID, hidapi puts a 0 first
        int n = -1;
        if (buf.length - skip > 0) {
            synchronized (d.ioLock) {
                try {
                    n = d.connection.controlTransfer(TYPE_IN_CLASS_IFACE, REQ_GET_REPORT, (type << 8) | rid,
                            d.iface.getId(), buf, skip, buf.length - skip, CONTROL_TIMEOUT_MS);
                } catch (Exception e) {
                    n = -1;
                }
            }
        }
        if (n < 0) {
            err[0] = ioFailure(d, fn + ": GET_REPORT failed (does the device have report " + rid + "?)");
            return null;
        }
        if (skip == 1) buf[0] = 0;
        byte[] out = new byte[n + skip];
        System.arraycopy(buf, 0, out, 0, out.length);
        return out;
    }

    private int getReportInto(int handle, int type, int report_id, ByteBuffer buffer, int offset, int size, String fn) {
        Dev d = getDev(handle, fn);
        if (d == null) return INVALID_HANDLE;
        if (!checkSpan(fn, buffer, offset, size)) return INVALID_ARGUMENT;
        if (report_id < 0 || report_id > 255) return fail(INVALID_ARGUMENT, fn + ": report_id must be 0-255");
        if (size < 1) return fail(INVALID_ARGUMENT, fn + ": size must be at least 1 (the report ID byte)");
        if (d.gone) return fail(DISCONNECTED, fn + ": the device was disconnected");
        int[] err = new int[1];
        byte[] rep = getReport(d, type, report_id, size, fn, err);
        if (rep == null) return err[0];
        writeSpan(buffer, offset, rep, rep.length);
        return rep.length;
    }

    @Override
    public int hid_get_feature_report(int handle, int report_id, ByteBuffer buffer, int offset, int size) {
        return getReportInto(handle, REPORT_FEATURE, report_id, buffer, offset, size, "hid_get_feature_report");
    }

    @Override
    public int hid_get_input_report(int handle, int report_id, ByteBuffer buffer, int offset, int size) {
        return getReportInto(handle, REPORT_INPUT, report_id, buffer, offset, size, "hid_get_input_report");
    }

    @Override
    public int hid_request_feature_report(int handle, int report_id, int max_size) {
        Dev d = getDev(handle, "hid_request_feature_report");
        if (d == null) return INVALID_HANDLE;
        if (report_id < 0 || report_id > 255)
            return fail(INVALID_ARGUMENT, "hid_request_feature_report: report_id must be 0-255");
        if (max_size == 0) max_size = MAX_REPORT;
        if (max_size < 1 || max_size > 65536)
            return fail(INVALID_ARGUMENT, "hid_request_feature_report: max_size must be 1-65536 (0 = 4096)");
        if (d.gone) return fail(DISCONNECTED, "hid_request_feature_report: the device was disconnected");
        int[] err = new int[1];
        byte[] rep = getReport(d, REPORT_FEATURE, report_id, max_size, "hid_request_feature_report", err);
        if (rep == null)
            d.post(event(HidEventType.FeatureReport, handle, err[0], hid_last_error(), report_id, 0, null, null));
        else
            d.post(event(HidEventType.FeatureReport, handle, OK, "", report_id, rep.length, toList(rep), null));
        return OK;
    }

    @Override
    public int hid_get_report_descriptor(int handle, ByteBuffer buffer, int offset, int size) {
        Dev d = getDev(handle, "hid_get_report_descriptor");
        if (d == null) return INVALID_HANDLE;
        if (!checkSpan("hid_get_report_descriptor", buffer, offset, size)) return INVALID_ARGUMENT;
        if (d.descriptor.length == 0)
            return fail(IO_FAILED, "hid_get_report_descriptor: the device did not give its report descriptor");
        if (size < d.descriptor.length)
            return fail(BUFFER_TOO_SMALL, "hid_get_report_descriptor: the descriptor has " + d.descriptor.length
                    + " bytes, the span " + size);
        writeSpan(buffer, offset, d.descriptor, d.descriptor.length);
        return d.descriptor.length;
    }

    @Override
    public String hid_get_indexed_string(int handle, int index) {
        Dev d = getDev(handle, "hid_get_indexed_string");
        if (d == null) return "";
        if (index < 0 || index > 255) {
            fail(INVALID_ARGUMENT, "hid_get_indexed_string: index must be 0-255");
            return "";
        }
        byte[] buf = new byte[255];
        int n;
        synchronized (d.ioLock) {
            try {
                n = d.connection.controlTransfer(TYPE_IN_STD_DEVICE, 0x06, (0x03 << 8) | index, 0x0409, buf, buf.length,
                        CONTROL_TIMEOUT_MS);
            } catch (Exception e) {
                n = -1;
            }
        }
        if (n < 2 || (buf[1] & 0xFF) != 0x03) {
            fail(IO_FAILED, "hid_get_indexed_string: the device has no string " + index);
            return "";
        }
        int len = Math.min(n, buf[0] & 0xFF);
        return new String(buf, 2, Math.max(0, len - 2) & ~1, StandardCharsets.UTF_16LE);
    }
}
