// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

import java.util.Optional;
import java.util.List;

public interface GMHIDInterface {
    public String hid_get_version();
    public String hid_last_error();
    public boolean hid_is_supported();
    public void hid_shutdown();
    public int hid_get_open_count();
    public java.util.List<HidDeviceInfo> hid_enumerate(int vendor_id, int product_id);
    public int hid_watch(GMFunction callback, int interval_ms);
    public int hid_unwatch();
    public int hid_request_access(int vendor_id, int product_id, int usage_page, int usage, GMFunction callback);
    public boolean hid_has_access(String path);
    public int hid_open(int vendor_id, int product_id, String serial_number, GMFunction callback);
    public int hid_open_path(String path, GMFunction callback);
    public int hid_close(int handle);
    public boolean hid_is_open(int handle);
    public java.util.Optional<HidDeviceInfo> hid_get_device_info(int handle);
    public int hid_set_nonblocking(int handle, boolean nonblocking);
    public int hid_read(int handle, java.nio.ByteBuffer buffer, int offset, int size);
    public int hid_read_timeout(int handle, java.nio.ByteBuffer buffer, int offset, int size, int timeout_ms);
    public int hid_read_start(int handle, HidReadMode mode, int queue_size);
    public int hid_read_stop(int handle);
    public int hid_get_dropped_count(int handle);
    public int hid_set_input_buffers(int handle, int count);
    public int hid_write(int handle, java.nio.ByteBuffer buffer, int offset, int size);
    public int hid_send_output_report(int handle, java.nio.ByteBuffer buffer, int offset, int size);
    public int hid_send_feature_report(int handle, java.nio.ByteBuffer buffer, int offset, int size);
    public int hid_get_feature_report(int handle, int report_id, java.nio.ByteBuffer buffer, int offset, int size);
    public int hid_request_feature_report(int handle, int report_id, int max_size);
    public int hid_get_input_report(int handle, int report_id, java.nio.ByteBuffer buffer, int offset, int size);
    public int hid_get_report_descriptor(int handle, java.nio.ByteBuffer buffer, int offset, int size);
    public String hid_get_indexed_string(int handle, int index);
}