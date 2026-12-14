// GMHID for HTML5: WebHID (Chrome, Edge, Opera on desktop, in a secure context: https or localhost).
//
// The extension's GML wrappers (made by extgen) call these functions with GameMaker buffers: on HTML5
// buffer_get_address() gives the buffer's ArrayBuffer, so this file reads the arguments and writes the results in
// extgen's wire format (little endian; string = u32 length + UTF-8 bytes + NUL; optional = presence byte; array =
// u32 count + items; struct = its fields in order) exactly like the native glue does. Callbacks go through the same
// queue as on the other platforms: GML's dispatcher calls __EXT_NATIVE__GMHID_invocation_handler every frame.
//
// What WebHID changes (see the docs): a page only sees devices the player picked in the browser's chooser
// (hid_request_access, from a click), opening is asynchronous (Opened event), writes are asynchronous (failures come
// as Error events), synchronous feature / input report reads and the raw report descriptor do not exist
// (Unsupported: use hid_request_feature_report), and there are no serial numbers or manufacturer strings.

var GMHID_state = null;

(function () {
    'use strict';

    var VERSION = 'GMHID 1.0.0 (HTML5 WebHID)';

    // HidError
    var OK = 0, INVALID_HANDLE = -1, INVALID_ARGUMENT = -2, NOT_FOUND = -3, ACCESS_DENIED = -4, OPEN_FAILED = -5,
        IO_FAILED = -6, DISCONNECTED = -7, UNSUPPORTED = -8, BUSY = -9, NOT_READY = -11;
    // HidEventType
    var EV_OPENED = 0, EV_INPUT = 1, EV_CLOSED = 2, EV_ERROR = 3, EV_FEATURE = 4, EV_ADDED = 5, EV_REMOVED = 6;
    // HidReadMode
    var MODE_EVENTS = 0, MODE_QUEUE = 1;
    // extgen codec ids
    var CODEC_EVENT = 1, CODEC_ACCESS = 2;

    var SYNC_QUEUE = 64;        // reports kept for hid_read before hid_read_start (like an OS input buffer)
    var DEFAULT_QUEUE = 256, MAX_QUEUE = 4096;

    // -----------------------------------------------------------------------------------------------------------------
    // Wire format
    // -----------------------------------------------------------------------------------------------------------------

    var utf8Encoder = (typeof TextEncoder !== 'undefined') ? new TextEncoder() : null;
    var utf8Decoder = (typeof TextDecoder !== 'undefined') ? new TextDecoder() : null;

    function bytesOf(ab) {
        if (ab instanceof ArrayBuffer) return new Uint8Array(ab);
        if (ab && ab.buffer instanceof ArrayBuffer) return new Uint8Array(ab.buffer, ab.byteOffset || 0, ab.byteLength);
        return null;
    }

    function Reader(ab, len) {
        this.u8 = bytesOf(ab) || new Uint8Array(0);
        this.v = new DataView(this.u8.buffer, this.u8.byteOffset, this.u8.byteLength);
        this.p = 0;
        this.len = len | 0;
    }
    Reader.prototype.s32 = function () { var x = this.v.getInt32(this.p, true); this.p += 4; return x; };
    Reader.prototype.u32 = function () { var x = this.v.getUint32(this.p, true); this.p += 4; return x; };
    Reader.prototype.u64 = function () {
        var lo = this.v.getUint32(this.p, true), hi = this.v.getUint32(this.p + 4, true);
        this.p += 8;
        return { lo: lo, hi: hi };
    };
    Reader.prototype.str = function () {
        var n = this.u32();
        var b = this.u8.subarray(this.p, this.p + n);
        this.p += n;
        if (this.p < this.u8.length && this.u8[this.p] === 0) this.p += 1;   // GML's buffer_string NUL
        if (utf8Decoder) return utf8Decoder.decode(b);
        var s = ''; for (var i = 0; i < b.length; i++) s += String.fromCharCode(b[i]); return s;
    };

    function ByteSink() { this.bytes = []; }
    ByteSink.prototype.u8 = function (x) { this.bytes.push(x & 255); };
    ByteSink.prototype.u16 = function (x) { this.bytes.push(x & 255, (x >>> 8) & 255); };
    ByteSink.prototype.u32 = function (x) { this.bytes.push(x & 255, (x >>> 8) & 255, (x >>> 16) & 255, (x >>> 24) & 255); };
    ByteSink.prototype.s32 = function (x) { this.u32(x | 0); };
    ByteSink.prototype.f64 = function (x) {
        var b = new Uint8Array(new Float64Array([+x || 0]).buffer);   // browsers are little endian
        for (var i = 0; i < 8; i++) this.bytes.push(b[i]);
    };
    ByteSink.prototype.bool = function (x) { this.bytes.push(x ? 1 : 0); };
    ByteSink.prototype.u64 = function (h) { this.u32(h.lo); this.u32(h.hi); };
    ByteSink.prototype.str = function (s) {
        s = (s === undefined || s === null) ? '' : String(s);
        var enc;
        if (utf8Encoder) enc = utf8Encoder.encode(s);
        else { enc = []; for (var i = 0; i < s.length; i++) enc.push(s.charCodeAt(i) & 127); }
        this.u32(enc.length);
        for (var j = 0; j < enc.length; j++) this.bytes.push(enc[j]);
        this.bytes.push(0);
    };

    function writeOut(sink, ab) {
        var u8 = bytesOf(ab);
        if (!u8) return 0;
        var n = Math.min(sink.bytes.length, u8.length);
        for (var i = 0; i < n; i++) u8[i] = sink.bytes[i];
        return 0;
    }

    function encodeInfo(s, d) {
        s.str(d.path); s.s32(d.vendor_id); s.s32(d.product_id); s.str(d.serial_number); s.s32(d.release_number);
        s.str(d.manufacturer); s.str(d.product); s.s32(d.usage_page); s.s32(d.usage); s.s32(d.interface_number);
        s.s32(d.bus_type); s.bool(d.has_access);
    }
    function encodeEvent(s, e) {
        s.s32(e.type); s.s32(e.handle); s.s32(e.error || 0); s.str(e.message || ''); s.s32(e.report_id || 0);
        var data = e.data || [];
        s.s32(e.size !== undefined ? e.size : data.length);
        s.u32(data.length);
        for (var i = 0; i < data.length; i++) s.f64(data[i]);
        if (e.device) { s.bool(true); encodeInfo(s, e.device); } else s.bool(false);
    }
    function encodeAccess(s, r) {
        s.bool(r.success); s.s32(r.error); s.str(r.message);
        s.u32(r.devices.length);
        for (var i = 0; i < r.devices.length; i++) encodeInfo(s, r.devices[i]);
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Callback queue (same packets as gm::runtime::DispatchQueue)
    // -----------------------------------------------------------------------------------------------------------------

    var queue = [];

    function GMFunction(handle) { this.h = handle; this.released = false; }
    // One struct argument: u64 handle, u8 Execute(1), array(254) u16 1, typed struct(249) u32 codec, fields
    GMFunction.prototype.call = function (codec, encode, value) {
        if (this.released) return;
        var s = new ByteSink();
        s.u64(this.h); s.u8(1);
        s.u8(254); s.u16(1);
        s.u8(249); s.u32(codec);
        encode(s, value);
        queue.push(s.bytes);
    };
    // GML counts a reference for every time it handed a function over: each one is released exactly once
    GMFunction.prototype.release = function () {
        if (this.released) return;
        this.released = true;
        var s = new ByteSink();
        s.u64(this.h); s.u8(2);
        queue.push(s.bytes);
    };

    function invocationHandler(ab, len) {
        if (queue.length === 0) return 0;
        var count = 0, need = 3, i, j;
        while (count < queue.length && count < 65535 && need + queue[count].length <= len) { need += queue[count].length; count++; }
        if (count === 0) return -(3 + queue[0].length);   // the dispatcher grows its buffer and asks again
        var u8 = bytesOf(ab);
        u8[0] = 254; u8[1] = count & 255; u8[2] = (count >>> 8) & 255;
        var p = 3;
        for (i = 0; i < count; i++) {
            var b = queue[i];
            for (j = 0; j < b.length; j++) u8[p++] = b[j];
        }
        queue.splice(0, count);   // whatever did not fit goes next frame
        return need;
    }

    // Buffers queued by the wrappers (__GMHID_queue_buffer) for the next call that takes one
    var bufferQueue = [];
    function takeBuffer() {
        var b = bufferQueue.shift();
        return b ? b : { u8: null, size: 0 };
    }

    // -----------------------------------------------------------------------------------------------------------------
    // State
    // -----------------------------------------------------------------------------------------------------------------

    var st = {
        initialized: false,
        lastError: '',
        devices: [],          // { dev: HIDDevice, id, info, listening } for every device the page may use
        nextDeviceId: 1,
        handles: {},          // handle -> handle state
        nextHandle: 1,
        watch: null,          // GMFunction
        accessWaiting: false
    };
    GMHID_state = st;

    function setError(msg) { st.lastError = msg; }
    function fail(code, msg) { setError(msg); return code; }

    function hid() { return (typeof navigator !== 'undefined' && navigator.hid) ? navigator.hid : null; }
    function supported() { return !!hid() && (typeof window === 'undefined' || window.isSecureContext !== false); }

    function entryFor(dev) {
        for (var i = 0; i < st.devices.length; i++) if (st.devices[i].dev === dev) return st.devices[i];
        return null;
    }
    function entryByPath(path) {
        for (var i = 0; i < st.devices.length; i++) if (st.devices[i].info.path === path) return st.devices[i];
        return null;
    }

    function makeInfo(dev, id) {
        var c = (dev.collections && dev.collections.length) ? dev.collections[0] : null;
        return {
            path: 'webhid:' + id, vendor_id: dev.vendorId | 0, product_id: dev.productId | 0, serial_number: '',
            release_number: 0, manufacturer: '', product: dev.productName || '',
            usage_page: c ? (c.usagePage | 0) : 0, usage: c ? (c.usage | 0) : 0, interface_number: -1,
            bus_type: 0, has_access: true
        };
    }

    function addDevice(dev) {
        var e = entryFor(dev);
        if (e) return e;
        e = { dev: dev, id: st.nextDeviceId++, info: null, listening: false };
        e.info = makeInfo(dev, e.id);
        st.devices.push(e);
        return e;
    }

    function handlesOf(entry) {
        var out = [];
        for (var k in st.handles) if (st.handles[k].entry === entry) out.push(st.handles[k]);
        return out;
    }

    function refresh(done) {
        var h = hid();
        if (!h) { if (done) done(); return; }
        h.getDevices().then(function (list) {
            for (var i = 0; i < list.length; i++) addDevice(list[i]);
            // forget devices the browser no longer lists (permission revoked), unless a handle still uses them
            st.devices = st.devices.filter(function (e) { return list.indexOf(e.dev) >= 0 || handlesOf(e).length > 0; });
            if (done) done();
        }, function (err) {
            setError('getDevices failed: ' + err);
            if (done) done();
        });
    }

    function init() {
        if (st.initialized) return;
        st.initialized = true;
        var h = hid();
        if (!h) return;
        h.addEventListener('connect', function (ev) {
            var e = addDevice(ev.device);
            if (st.watch) st.watch.call(CODEC_EVENT, encodeEvent, { type: EV_ADDED, handle: 0, device: e.info });
        });
        h.addEventListener('disconnect', function (ev) {
            var e = entryFor(ev.device);
            if (!e) return;
            var hs = handlesOf(e);
            for (var i = 0; i < hs.length; i++) markGone(hs[i], 'the device was disconnected');
            if (st.watch) st.watch.call(CODEC_EVENT, encodeEvent, { type: EV_REMOVED, handle: 0, device: e.info });
            if (hs.length === 0) st.devices.splice(st.devices.indexOf(e), 1);
        });
        refresh();
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Handles
    // -----------------------------------------------------------------------------------------------------------------

    function getHandle(h, fn) {
        var x = st.handles[h];
        if (!x) setError(fn + ': invalid handle ' + h);
        return x || null;
    }

    function post(x, e) { if (x.cb) x.cb.call(CODEC_EVENT, encodeEvent, e); }

    function markGone(x, why) {
        if (x.gone) return;
        x.gone = true;
        setError(why);
        post(x, { type: EV_CLOSED, handle: x.handle, error: DISCONNECTED, message: why });
    }

    function deliver(x, bytes, rid) {
        if (!x.opened || x.gone) return;
        if (x.mode === MODE_EVENTS) {
            post(x, { type: EV_INPUT, handle: x.handle, report_id: rid, size: bytes.length, data: bytes });
            return;
        }
        var cap = (x.mode === MODE_QUEUE) ? x.cap : SYNC_QUEUE;
        if (x.queue.length >= cap) { x.queue.shift(); if (x.mode === MODE_QUEUE) x.dropped++; }
        x.queue.push(bytes);
        if (x.mode === MODE_QUEUE && !x.notified) {
            x.notified = true;
            post(x, { type: EV_INPUT, handle: x.handle, size: x.queue.length });
        }
    }

    function onInputReport(entry, ev) {
        var dv = ev.data, n = dv.byteLength, bytes, i;
        var rid = ev.reportId | 0;
        // hidapi's layout: numbered reports start with their report ID
        if (rid !== 0) { bytes = new Array(n + 1); bytes[0] = rid; for (i = 0; i < n; i++) bytes[i + 1] = dv.getUint8(i); }
        else { bytes = new Array(n); for (i = 0; i < n; i++) bytes[i] = dv.getUint8(i); }
        var hs = handlesOf(entry);
        for (var k = 0; k < hs.length; k++) deliver(hs[k], bytes, rid);
    }

    function listen(entry) {
        if (entry.listening) return;
        entry.listening = true;
        entry.dev.addEventListener('inputreport', function (ev) { onInputReport(entry, ev); });
    }

    function openEntry(entry, cb) {
        var h = st.nextHandle++;
        var x = { handle: h, entry: entry, cb: cb, opened: false, gone: false, mode: -1, queue: [], cap: DEFAULT_QUEUE,
                  notified: false, dropped: 0 };
        st.handles[h] = x;
        listen(entry);
        var ready = function () {
            if (st.handles[h] !== x) return;   // closed while opening
            x.opened = true;
            post(x, { type: EV_OPENED, handle: h, device: entry.info });
        };
        // Opened always arrives as an event, also when the browser already has the device open
        var p = entry.dev.opened ? Promise.resolve() : entry.dev.open();
        p.then(ready, function (err) {
            if (st.handles[h] !== x) return;
            x.gone = true;
            var msg = 'could not open ' + entry.info.path + ': ' + err;
            setError(msg);
            var denied = /Security|NotAllowed/.test(String(err));
            post(x, { type: EV_ERROR, handle: h, error: denied ? ACCESS_DENIED : OPEN_FAILED, message: msg });
        });
        return h;
    }

    function closeHandle(x) {
        delete st.handles[x.handle];
        var entry = x.entry;
        if (handlesOf(entry).length === 0 && entry.dev.opened) entry.dev.close().catch(function () { });
        if (st.devices.indexOf(entry) < 0) { /* already forgotten */ }
        if (x.cb) x.cb.release();
        x.cb = null;
    }

    function readable(x, fn) {
        if (x.mode === MODE_EVENTS) return fail(BUSY, fn + ": hid_read_start(Events) is delivering this handle's reports");
        if (x.gone && x.queue.length === 0) return fail(DISCONNECTED, fn + ': the device was disconnected');
        if (!x.opened && !x.gone) return fail(NOT_READY, fn + ': the device is still opening (wait for the Opened event)');
        return OK;
    }

    function spanOk(b, offset, size, fn) {
        if (!b.u8 || offset < 0 || size < 0 || offset + size > b.size) {
            setError(fn + ': offset ' + offset + ' + size ' + size + ' is outside the buffer (' + b.size + ' bytes)');
            return false;
        }
        return true;
    }

    function readCommon(r, withTimeout, fn) {
        var h = r.s32();
        var b = takeBuffer();
        var offset = r.s32(), size = r.s32();
        var timeout = withTimeout ? r.s32() : 0;
        var x = getHandle(h, fn);
        if (!x) return INVALID_HANDLE;
        if (!spanOk(b, offset, size, fn)) return INVALID_ARGUMENT;
        if (size === 0) return fail(INVALID_ARGUMENT, fn + ': size must be at least 1');
        if (timeout < -1) return fail(INVALID_ARGUMENT, fn + ': timeout_ms must be -1 or more');
        var ok = readable(x, fn);
        if (ok !== OK) return ok;
        if (x.queue.length === 0) { x.notified = false; return 0; }   // a browser cannot wait: 0 = no report yet
        var rep = x.queue.shift();
        if (x.queue.length === 0) x.notified = false;
        var n = Math.min(rep.length, size);
        for (var i = 0; i < n; i++) b.u8[offset + i] = rep[i];
        return n;
    }

    function sendCommon(r, kind, fn) {
        var h = r.s32();
        var b = takeBuffer();
        var offset = r.s32(), size = r.s32();
        var x = getHandle(h, fn);
        if (!x) return INVALID_HANDLE;
        if (!spanOk(b, offset, size, fn)) return INVALID_ARGUMENT;
        if (size < 1) return fail(INVALID_ARGUMENT, fn + ': size must be at least 1 (the report ID byte)');
        if (x.gone) return fail(DISCONNECTED, fn + ': the device was disconnected');
        if (!x.opened) return fail(NOT_READY, fn + ': the device is still opening (wait for the Opened event)');
        var rid = b.u8[offset];
        var data = new Uint8Array(size - 1);
        for (var i = 1; i < size; i++) data[i - 1] = b.u8[offset + i];
        var p = (kind === 'feature') ? x.entry.dev.sendFeatureReport(rid, data) : x.entry.dev.sendReport(rid, data);
        p.catch(function (err) {
            var msg = fn + ' failed: ' + err;
            setError(msg);
            if (st.handles[h] === x) post(x, { type: EV_ERROR, handle: h, error: IO_FAILED, message: msg });
        });
        return size;   // queued: the browser sends it asynchronously
    }

    function shutdown() {
        for (var k in st.handles) closeHandle(st.handles[k]);
        st.handles = {};
        if (st.watch) { st.watch.release(); st.watch = null; }
        bufferQueue = [];
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Exports (window.__EXT_NATIVE__*: the external names in GMHID.yy)
    // -----------------------------------------------------------------------------------------------------------------

    window.__EXT_NATIVE__GMHID_invocation_handler = function (ab, len) { init(); return invocationHandler(ab, len); };

    window.__EXT_NATIVE__GMHID_queue_buffer = function (ab, size) {
        var u8 = bytesOf(ab);
        bufferQueue.push({ u8: u8, size: Math.min(size | 0, u8 ? u8.length : 0) });
        return 0;
    };

    window.__EXT_NATIVE__hid_get_version = function () { init(); return VERSION; };
    window.__EXT_NATIVE__hid_last_error = function () { return st.lastError; };
    window.__EXT_NATIVE__hid_is_supported = function () { init(); return supported() ? 1 : 0; };
    window.__EXT_NATIVE__hid_shutdown = function () { shutdown(); return 0; };
    window.__EXT_NATIVE__hid_get_open_count = function () { return Object.keys(st.handles).length; };

    window.__EXT_NATIVE__hid_enumerate = function (vid, pid, rab, rlen) {
        init();
        vid = vid | 0; pid = pid | 0;
        var s = new ByteSink();
        if (vid < 0 || vid > 0xFFFF || pid < 0 || pid > 0xFFFF) {
            setError('hid_enumerate: vendor_id / product_id must be 0-65535');
            s.u32(0);
            return writeOut(s, rab);
        }
        refresh();   // picks up devices allowed since the last call (the result shows next time)
        var list = st.devices.filter(function (e) {
            return (vid === 0 || e.info.vendor_id === vid) && (pid === 0 || e.info.product_id === pid);
        });
        s.u32(list.length);
        for (var i = 0; i < list.length; i++) encodeInfo(s, list[i].info);
        return writeOut(s, rab);
    };

    window.__EXT_NATIVE__hid_watch = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var cb = new GMFunction(r.u64());
        var interval = r.s32();
        if (interval === 0) interval = 1000;
        if (interval < 100 || interval > 10000) {
            cb.release();
            return fail(INVALID_ARGUMENT, 'hid_watch: interval_ms must be 100-10000 (0 = 1000)');
        }
        if (!supported()) { cb.release(); return fail(UNSUPPORTED, 'hid_watch: this browser has no WebHID'); }
        if (st.watch) st.watch.release();
        st.watch = cb;   // the browser's connect / disconnect events: the interval is not used
        return OK;
    };

    window.__EXT_NATIVE__hid_unwatch = function () {
        if (st.watch) { st.watch.release(); st.watch = null; }
        return OK;
    };

    window.__EXT_NATIVE__hid_request_access = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var vid = r.s32(), pid = r.s32(), page = r.s32(), usage = r.s32();
        var cb = new GMFunction(r.u64());
        var answer = function (success, error, message) {
            if (!success) setError(message);
            var devs = st.devices.map(function (e) { return e.info; });
            cb.call(CODEC_ACCESS, encodeAccess, { success: success, error: error, message: message, devices: devs });
            cb.release();
        };
        if (!supported()) {
            answer(false, UNSUPPORTED, 'this browser has no WebHID (use Chrome, Edge or Opera on desktop, over https)');
            return UNSUPPORTED;
        }
        if (vid < 0 || vid > 0xFFFF || pid < 0 || pid > 0xFFFF || page < 0 || page > 0xFFFF || usage < 0 || usage > 0xFFFF) {
            answer(false, INVALID_ARGUMENT, 'hid_request_access: every filter must be 0-65535');
            return INVALID_ARGUMENT;
        }
        if (st.accessWaiting) { answer(false, BUSY, 'hid_request_access: the chooser is already open'); return BUSY; }
        var filter = {};
        if (vid) filter.vendorId = vid;
        if (pid) filter.productId = pid;
        if (page) filter.usagePage = page;
        if (usage) filter.usage = usage;
        var filters = Object.keys(filter).length ? [filter] : [];
        var p;
        try { p = hid().requestDevice({ filters: filters }); }
        catch (err) { p = Promise.reject(err); }
        st.accessWaiting = true;
        p.then(function (picked) {
            for (var i = 0; i < picked.length; i++) addDevice(picked[i]);
            refresh(function () {
                st.accessWaiting = false;
                if (picked.length > 0) answer(true, OK, '');
                else answer(false, ACCESS_DENIED, 'the player closed the chooser without picking a device');
            });
        }, function (err) {
            st.accessWaiting = false;
            answer(false, ACCESS_DENIED, 'the browser refused to show its chooser: ' + err
                + ' (call hid_request_access from a click, tap or key press)');
        });
        return OK;
    };

    window.__EXT_NATIVE__hid_has_access = function (path) {
        init();
        return entryByPath(String(path)) ? 1 : 0;
    };

    window.__EXT_NATIVE__hid_open = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var vid = r.s32(), pid = r.s32(), serial = r.str();
        var cb = new GMFunction(r.u64());
        if (vid <= 0 || vid > 0xFFFF || pid < 0 || pid > 0xFFFF) {
            cb.release();
            return fail(INVALID_ARGUMENT, 'hid_open: vendor_id must be 1-65535 and product_id 0-65535');
        }
        if (!supported()) { cb.release(); return fail(UNSUPPORTED, 'hid_open: this browser has no WebHID'); }
        var entry = null;
        if (serial === '') {
            for (var i = 0; i < st.devices.length && !entry; i++) {
                var e = st.devices[i];
                if (e.info.vendor_id === vid && (pid === 0 || e.info.product_id === pid)) entry = e;
            }
        }
        if (!entry) {
            cb.release();
            return fail(NOT_FOUND, 'hid_open: no allowed device ' + vid.toString(16) + ':' + pid.toString(16)
                + (serial !== '' ? ' (WebHID gives no serial numbers)' : ' (has the player picked it with hid_request_access?)'));
        }
        return openEntry(entry, cb);
    };

    window.__EXT_NATIVE__hid_open_path = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var path = r.str();
        var cb = new GMFunction(r.u64());
        if (path === '') { cb.release(); return fail(INVALID_ARGUMENT, 'hid_open_path: empty path'); }
        if (!supported()) { cb.release(); return fail(UNSUPPORTED, 'hid_open_path: this browser has no WebHID'); }
        var entry = entryByPath(path);
        if (!entry) { cb.release(); return fail(NOT_FOUND, "hid_open_path: no allowed device '" + path + "'"); }
        return openEntry(entry, cb);
    };

    window.__EXT_NATIVE__hid_close = function (h) {
        var x = getHandle(h, 'hid_close');
        if (!x) return INVALID_HANDLE;
        closeHandle(x);
        return OK;
    };

    window.__EXT_NATIVE__hid_is_open = function (h) {
        var x = st.handles[h];
        return (x && x.opened && !x.gone) ? 1 : 0;
    };

    window.__EXT_NATIVE__hid_get_device_info = function (h, rab, rlen) {
        var x = getHandle(h, 'hid_get_device_info');
        var s = new ByteSink();
        if (x) { s.bool(true); encodeInfo(s, x.entry.info); } else s.bool(false);
        return writeOut(s, rab);
    };

    window.__EXT_NATIVE__hid_set_nonblocking = function (h, nb) {
        var x = getHandle(h, 'hid_set_nonblocking');
        if (!x) return INVALID_HANDLE;
        return OK;   // reads never wait in a browser
    };

    window.__EXT_NATIVE__hid_read = function (ab, len) { return readCommon(new Reader(ab, len), false, 'hid_read'); };
    window.__EXT_NATIVE__hid_read_timeout = function (ab, len) { return readCommon(new Reader(ab, len), true, 'hid_read_timeout'); };

    window.__EXT_NATIVE__hid_read_start = function (ab, len) {
        var r = new Reader(ab, len);
        var h = r.s32(), mode = r.s32(), cap = r.s32();
        var x = getHandle(h, 'hid_read_start');
        if (!x) return INVALID_HANDLE;
        if (mode !== MODE_EVENTS && mode !== MODE_QUEUE) return fail(INVALID_ARGUMENT, 'hid_read_start: mode must be HidReadMode.Events or HidReadMode.Queue');
        if (cap === 0) cap = DEFAULT_QUEUE;
        if (cap < 1 || cap > MAX_QUEUE) return fail(INVALID_ARGUMENT, 'hid_read_start: queue_size must be 1-4096 (0 = 256)');
        if (x.gone) return fail(DISCONNECTED, 'hid_read_start: the device was disconnected');
        if (!x.cb) return fail(INVALID_ARGUMENT, 'hid_read_start: the handle has no callback');
        x.cap = cap;
        while (x.queue.length > cap) { x.queue.shift(); x.dropped++; }
        x.mode = mode;
        x.notified = false;
        if (mode === MODE_EVENTS) {
            var left = x.queue; x.queue = [];
            for (var i = 0; i < left.length; i++) post(x, { type: EV_INPUT, handle: h, size: left[i].length, data: left[i] });
        }
        else if (x.queue.length > 0) {
            x.notified = true;
            post(x, { type: EV_INPUT, handle: h, size: x.queue.length });
        }
        return OK;
    };

    window.__EXT_NATIVE__hid_read_stop = function (h) {
        var x = getHandle(h, 'hid_read_stop');
        if (!x) return INVALID_HANDLE;
        x.mode = -1; x.queue = []; x.notified = false;
        return OK;
    };

    window.__EXT_NATIVE__hid_get_dropped_count = function (h) {
        var x = getHandle(h, 'hid_get_dropped_count');
        return x ? x.dropped : INVALID_HANDLE;
    };

    window.__EXT_NATIVE__hid_set_input_buffers = function (h, count) {
        var x = getHandle(h, 'hid_set_input_buffers');
        if (!x) return INVALID_HANDLE;
        if (count < 1 || count > 1024) return fail(INVALID_ARGUMENT, 'hid_set_input_buffers: count must be 1-1024');
        return OK;   // the browser keeps its own buffer
    };

    window.__EXT_NATIVE__hid_write = function (ab, len) { return sendCommon(new Reader(ab, len), 'output', 'hid_write'); };
    window.__EXT_NATIVE__hid_send_output_report = function (ab, len) { return sendCommon(new Reader(ab, len), 'output', 'hid_send_output_report'); };
    window.__EXT_NATIVE__hid_send_feature_report = function (ab, len) { return sendCommon(new Reader(ab, len), 'feature', 'hid_send_feature_report'); };

    function noSyncReport(ab, len, fn) {
        var r = new Reader(ab, len);
        var h = r.s32(), rid = r.s32();
        var b = takeBuffer();
        var offset = r.s32(), size = r.s32();
        var x = getHandle(h, fn);
        if (!x) return INVALID_HANDLE;
        if (!spanOk(b, offset, size, fn)) return INVALID_ARGUMENT;
        if (rid < 0 || rid > 255) return fail(INVALID_ARGUMENT, fn + ': report_id must be 0-255');
        return fail(UNSUPPORTED, fn + ': WebHID has no synchronous report reads (use hid_request_feature_report)');
    }
    window.__EXT_NATIVE__hid_get_feature_report = function (ab, len) { return noSyncReport(ab, len, 'hid_get_feature_report'); };
    window.__EXT_NATIVE__hid_get_input_report = function (ab, len) { return noSyncReport(ab, len, 'hid_get_input_report'); };

    window.__EXT_NATIVE__hid_request_feature_report = function (h, rid, max) {
        var x = getHandle(h, 'hid_request_feature_report');
        if (!x) return INVALID_HANDLE;
        rid = rid | 0; max = max | 0;
        if (rid < 0 || rid > 255) return fail(INVALID_ARGUMENT, 'hid_request_feature_report: report_id must be 0-255');
        if (max === 0) max = 4096;
        if (max < 1 || max > 65536) return fail(INVALID_ARGUMENT, 'hid_request_feature_report: max_size must be 1-65536 (0 = 4096)');
        if (!x.cb) return fail(INVALID_ARGUMENT, 'hid_request_feature_report: the handle has no callback');
        if (x.gone) return fail(DISCONNECTED, 'hid_request_feature_report: the device was disconnected');
        if (!x.opened) return fail(NOT_READY, 'hid_request_feature_report: the device is still opening (wait for the Opened event)');
        x.entry.dev.receiveFeatureReport(rid).then(function (dv) {
            if (st.handles[h] !== x) return;
            var bytes = [], i;
            // hidapi's layout: the report ID first (Chromium already puts it there for numbered reports)
            if (!(rid !== 0 && dv.byteLength > 0 && dv.getUint8(0) === rid)) bytes.push(rid);
            for (i = 0; i < dv.byteLength; i++) bytes.push(dv.getUint8(i));
            if (bytes.length > max) bytes.length = max;
            post(x, { type: EV_FEATURE, handle: h, report_id: rid, size: bytes.length, data: bytes });
        }, function (err) {
            if (st.handles[h] !== x) return;
            var msg = 'hid_request_feature_report failed: ' + err;
            setError(msg);
            post(x, { type: EV_FEATURE, handle: h, report_id: rid, error: IO_FAILED, message: msg });
        });
        return OK;
    };

    window.__EXT_NATIVE__hid_get_report_descriptor = function (ab, len) {
        var r = new Reader(ab, len);
        var h = r.s32();
        var b = takeBuffer();
        var offset = r.s32(), size = r.s32();
        var x = getHandle(h, 'hid_get_report_descriptor');
        if (!x) return INVALID_HANDLE;
        if (!spanOk(b, offset, size, 'hid_get_report_descriptor')) return INVALID_ARGUMENT;
        return fail(UNSUPPORTED, 'hid_get_report_descriptor: WebHID gives no raw report descriptor (HIDDevice.collections only)');
    };

    window.__EXT_NATIVE__hid_get_indexed_string = function (h, index) {
        var x = getHandle(h, 'hid_get_indexed_string');
        if (x) setError('hid_get_indexed_string: WebHID has no string descriptors');
        return '';
    };

    init();
})();
