// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};

import java.nio.ByteBuffer;
import java.util.*;
import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.records.*;
import ${YYAndroidPackageName}.codecs.*;
import ${YYAndroidPackageName}.enums.*;

public abstract class GMHIDInternal extends RunnerSocial implements GMHIDInterface {

    private final GMExtWire.DispatchQueue __dispatch_queue = new GMExtWire.DispatchQueue();
    public double __EXT_NATIVE__GMHID_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __dispatch_queue.fetch(__ret_buffer);
    }

    private final Deque<ByteBuffer> __buffer_queue = new ArrayDeque<>();
    public double __EXT_NATIVE__GMHID_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        __buffer_queue.offer(__arg_buffer);
        return 0;
    }

    public String __EXT_NATIVE__hid_get_version()
    {
        String __result = hid_get_version();
        return __result;
    }

    public String __EXT_NATIVE__hid_last_error()
    {
        String __result = hid_last_error();
        return __result;
    }

    public double __EXT_NATIVE__hid_is_supported()
    {
        boolean __result = hid_is_supported();
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__hid_shutdown()
    {
        hid_shutdown();
        return 0;
    }

    public double __EXT_NATIVE__hid_get_open_count()
    {
        int __result = hid_get_open_count();
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_enumerate(double vendor_id, double product_id, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        java.util.List<HidDeviceInfo> __result = hid_enumerate((int)vendor_id, (int)product_id);

        GMExtWire.order(__ret_buffer);
        GMExtWire.IByteWriter __ret_buffer_writer = new GMExtWire.GMBufferWriter(__ret_buffer);
        // return: __result, type: struct HidDeviceInfo[]
        GMExtWire.writeList(__ret_buffer_writer, __result, (bb, x) -> HidDeviceInfoCodec.write(bb, x));

        return 0;
    }

    public double __EXT_NATIVE__hid_watch(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        // field: interval_ms, type: Int32
        int interval_ms = GMExtWire.readI32(__arg_buffer);

        int __result = hid_watch(callback, interval_ms);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_unwatch()
    {
        int __result = hid_unwatch();
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_request_access(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: vendor_id, type: Int32
        int vendor_id = GMExtWire.readI32(__arg_buffer);

        // field: product_id, type: Int32
        int product_id = GMExtWire.readI32(__arg_buffer);

        // field: usage_page, type: Int32
        int usage_page = GMExtWire.readI32(__arg_buffer);

        // field: usage, type: Int32
        int usage = GMExtWire.readI32(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = hid_request_access(vendor_id, product_id, usage_page, usage, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_has_access(String path)
    {
        boolean __result = hid_has_access(path);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__hid_open(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: vendor_id, type: Int32
        int vendor_id = GMExtWire.readI32(__arg_buffer);

        // field: product_id, type: Int32
        int product_id = GMExtWire.readI32(__arg_buffer);

        // field: serial_number, type: String
        String serial_number = GMExtWire.readString(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = hid_open(vendor_id, product_id, serial_number, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_open_path(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: path, type: String
        String path = GMExtWire.readString(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = hid_open_path(path, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_close(double handle)
    {
        int __result = hid_close((int)handle);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_is_open(double handle)
    {
        boolean __result = hid_is_open((int)handle);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__hid_get_device_info(double handle, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        java.util.Optional<HidDeviceInfo> __result = hid_get_device_info((int)handle);

        GMExtWire.order(__ret_buffer);
        GMExtWire.IByteWriter __ret_buffer_writer = new GMExtWire.GMBufferWriter(__ret_buffer);
        // return: __result, type: optional<struct HidDeviceInfo>
        GMExtWire.writeBool(__ret_buffer_writer, __result != null && __result.isPresent());
        if (__result != null && __result.isPresent())
        {
            HidDeviceInfoCodec.write(__ret_buffer_writer, __result.get());
        }

        return 0;
    }

    public double __EXT_NATIVE__hid_set_nonblocking(double handle, double nonblocking)
    {
        int __result = hid_set_nonblocking((int)handle, nonblocking != 0);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_read(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: size, type: Int32
        int size = GMExtWire.readI32(__arg_buffer);

        int __result = hid_read(handle, buffer, offset, size);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_read_timeout(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: size, type: Int32
        int size = GMExtWire.readI32(__arg_buffer);

        // field: timeout_ms, type: Int32
        int timeout_ms = GMExtWire.readI32(__arg_buffer);

        int __result = hid_read_timeout(handle, buffer, offset, size, timeout_ms);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_read_start(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: mode, type: enum HidReadMode
        HidReadMode mode = HidReadMode.from(GMExtWire.readI32(__arg_buffer));

        // field: queue_size, type: Int32
        int queue_size = GMExtWire.readI32(__arg_buffer);

        int __result = hid_read_start(handle, mode, queue_size);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_read_stop(double handle)
    {
        int __result = hid_read_stop((int)handle);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_get_dropped_count(double handle)
    {
        int __result = hid_get_dropped_count((int)handle);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_set_input_buffers(double handle, double count)
    {
        int __result = hid_set_input_buffers((int)handle, (int)count);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_write(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: size, type: Int32
        int size = GMExtWire.readI32(__arg_buffer);

        int __result = hid_write(handle, buffer, offset, size);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_send_output_report(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: size, type: Int32
        int size = GMExtWire.readI32(__arg_buffer);

        int __result = hid_send_output_report(handle, buffer, offset, size);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_send_feature_report(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: size, type: Int32
        int size = GMExtWire.readI32(__arg_buffer);

        int __result = hid_send_feature_report(handle, buffer, offset, size);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_get_feature_report(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: report_id, type: Int32
        int report_id = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: size, type: Int32
        int size = GMExtWire.readI32(__arg_buffer);

        int __result = hid_get_feature_report(handle, report_id, buffer, offset, size);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_request_feature_report(double handle, double report_id, double max_size)
    {
        int __result = hid_request_feature_report((int)handle, (int)report_id, (int)max_size);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_get_input_report(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: report_id, type: Int32
        int report_id = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: size, type: Int32
        int size = GMExtWire.readI32(__arg_buffer);

        int __result = hid_get_input_report(handle, report_id, buffer, offset, size);
        return (double)__result;
    }

    public double __EXT_NATIVE__hid_get_report_descriptor(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: handle, type: Int32
        int handle = GMExtWire.readI32(__arg_buffer);

        // field: buffer, type: Buffer
        java.nio.ByteBuffer buffer = __buffer_queue.poll();

        // field: offset, type: Int32
        int offset = GMExtWire.readI32(__arg_buffer);

        // field: size, type: Int32
        int size = GMExtWire.readI32(__arg_buffer);

        int __result = hid_get_report_descriptor(handle, buffer, offset, size);
        return (double)__result;
    }

    public String __EXT_NATIVE__hid_get_indexed_string(double handle, double index)
    {
        String __result = hid_get_indexed_string((int)handle, (int)index);
        return __result;
    }

}