// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMHIDInternal_native.h"
#include "GMHIDInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMHID_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMHID_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT char* __EXT_NATIVE__hid_get_version()
{
    static std::string __result;
    __result = hid_get_version();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__hid_last_error()
{
    static std::string __result;
    __result = hid_last_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__hid_is_supported()
{
    auto&& __result = hid_is_supported();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_shutdown()
{
    hid_shutdown();
    return 0;
}

GMEXPORT double __EXT_NATIVE__hid_get_open_count()
{
    auto&& __result = hid_get_open_count();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_enumerate(double vendor_id, double product_id, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = hid_enumerate(static_cast<std::int32_t>(vendor_id), static_cast<std::int32_t>(product_id));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct HidDeviceInfo[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__hid_watch(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    // field: interval_ms, type: Int32
    std::int32_t interval_ms = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_watch(callback, interval_ms);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_unwatch()
{
    auto&& __result = hid_unwatch();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_request_access(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: vendor_id, type: Int32
    std::int32_t vendor_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: product_id, type: Int32
    std::int32_t product_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: usage_page, type: Int32
    std::int32_t usage_page = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: usage, type: Int32
    std::int32_t usage = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = hid_request_access(vendor_id, product_id, usage_page, usage, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_has_access(char* path)
{
    auto&& __result = hid_has_access(path);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_open(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: vendor_id, type: Int32
    std::int32_t vendor_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: product_id, type: Int32
    std::int32_t product_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: serial_number, type: String
    std::string_view serial_number = gm::wire::codec::readValue<std::string_view>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = hid_open(vendor_id, product_id, serial_number, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_open_path(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: path, type: String
    std::string_view path = gm::wire::codec::readValue<std::string_view>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = hid_open_path(path, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_close(double handle)
{
    auto&& __result = hid_close(static_cast<std::int32_t>(handle));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_is_open(double handle)
{
    auto&& __result = hid_is_open(static_cast<std::int32_t>(handle));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_get_device_info(double handle, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = hid_get_device_info(static_cast<std::int32_t>(handle));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: optional<struct HidDeviceInfo>
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__hid_set_nonblocking(double handle, double nonblocking)
{
    auto&& __result = hid_set_nonblocking(static_cast<std::int32_t>(handle), static_cast<bool>(nonblocking));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_read(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_read(handle, buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_read_timeout(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: timeout_ms, type: Int32
    std::int32_t timeout_ms = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_read_timeout(handle, buffer, offset, size, timeout_ms);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_read_start(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: mode, type: enum HidReadMode
    gm_enums::HidReadMode mode = gm::wire::codec::readValue<gm_enums::HidReadMode>(__br);

    // field: queue_size, type: Int32
    std::int32_t queue_size = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_read_start(handle, mode, queue_size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_read_stop(double handle)
{
    auto&& __result = hid_read_stop(static_cast<std::int32_t>(handle));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_get_dropped_count(double handle)
{
    auto&& __result = hid_get_dropped_count(static_cast<std::int32_t>(handle));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_set_input_buffers(double handle, double count)
{
    auto&& __result = hid_set_input_buffers(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(count));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_write(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_write(handle, buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_send_output_report(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_send_output_report(handle, buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_send_feature_report(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_send_feature_report(handle, buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_get_feature_report(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: report_id, type: Int32
    std::int32_t report_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_get_feature_report(handle, report_id, buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_request_feature_report(double handle, double report_id, double max_size)
{
    auto&& __result = hid_request_feature_report(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(report_id), static_cast<std::int32_t>(max_size));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_get_input_report(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: report_id, type: Int32
    std::int32_t report_id = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_get_input_report(handle, report_id, buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__hid_get_report_descriptor(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: handle, type: Int32
    std::int32_t handle = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = hid_get_report_descriptor(handle, buffer, offset, size);
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__hid_get_indexed_string(double handle, double index)
{
    static std::string __result;
    __result = hid_get_indexed_string(static_cast<std::int32_t>(handle), static_cast<std::int32_t>(index));
    return (char*)__result.c_str();
}

