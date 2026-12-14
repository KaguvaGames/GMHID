// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class HidError : std::int32_t
    {
        Ok = 0,
        InvalidHandle = -1,
        InvalidArgument = -2,
        NotFound = -3,
        AccessDenied = -4,
        OpenFailed = -5,
        IoFailed = -6,
        Disconnected = -7,
        Unsupported = -8,
        Busy = -9,
        BufferTooSmall = -10,
        NotReady = -11,
        NoActivity = -100
    };

    enum class HidBusType : std::int32_t
    {
        Unknown = 0,
        Usb = 1,
        Bluetooth = 2,
        I2c = 3,
        Spi = 4,
        Virtual = 5
    };

    enum class HidEventType : std::int32_t
    {
        Opened = 0,
        Input = 1,
        Closed = 2,
        Error = 3,
        FeatureReport = 4,
        DeviceAdded = 5,
        DeviceRemoved = 6
    };

    enum class HidReadMode : std::int32_t
    {
        Events = 0,
        Queue = 1
    };

}


namespace gm_structs
{
    struct HidDeviceInfo;
    struct HidEvent;
    struct HidAccessResult;

    struct HidDeviceInfo
    {
        std::string path;
        std::int32_t vendor_id;
        std::int32_t product_id;
        std::string serial_number;
        std::int32_t release_number;
        std::string manufacturer;
        std::string product;
        std::int32_t usage_page;
        std::int32_t usage;
        std::int32_t interface_number;
        gm_enums::HidBusType bus_type;
        bool has_access;
    };

    struct HidEvent
    {
        gm_enums::HidEventType type;
        std::int32_t handle;
        std::int32_t error;
        std::string message;
        std::int32_t report_id;
        std::int32_t size;
        std::vector<double> data;
        std::optional<gm_structs::HidDeviceInfo> device;
    };

    struct HidAccessResult
    {
        bool success;
        std::int32_t error;
        std::string message;
        std::vector<gm_structs::HidDeviceInfo> devices;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::HidDeviceInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::HidDeviceInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.path);
        gm::wire::codec::writeValue(_buf, obj.vendor_id);
        gm::wire::codec::writeValue(_buf, obj.product_id);
        gm::wire::codec::writeValue(_buf, obj.serial_number);
        gm::wire::codec::writeValue(_buf, obj.release_number);
        gm::wire::codec::writeValue(_buf, obj.manufacturer);
        gm::wire::codec::writeValue(_buf, obj.product);
        gm::wire::codec::writeValue(_buf, obj.usage_page);
        gm::wire::codec::writeValue(_buf, obj.usage);
        gm::wire::codec::writeValue(_buf, obj.interface_number);
        gm::wire::codec::writeValue(_buf, obj.bus_type);
        gm::wire::codec::writeValue(_buf, obj.has_access);
    }

    template<>
    inline gm_structs::HidDeviceInfo readValue<gm_structs::HidDeviceInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::HidDeviceInfo obj;
        obj.path = gm::wire::codec::readValue<std::string>(_buf);
        obj.vendor_id = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.product_id = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.serial_number = gm::wire::codec::readValue<std::string>(_buf);
        obj.release_number = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.manufacturer = gm::wire::codec::readValue<std::string>(_buf);
        obj.product = gm::wire::codec::readValue<std::string>(_buf);
        obj.usage_page = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.usage = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.interface_number = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.bus_type = gm::wire::codec::readValue<gm_enums::HidBusType>(_buf);
        obj.has_access = gm::wire::codec::readValue<bool>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::HidEvent>(gm::byteio::IByteWriter& _buf, const gm_structs::HidEvent& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.type);
        gm::wire::codec::writeValue(_buf, obj.handle);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.report_id);
        gm::wire::codec::writeValue(_buf, obj.size);
        gm::wire::codec::writeValue(_buf, obj.data);
        gm::wire::codec::writeValue(_buf, obj.device);
    }

    template<>
    inline gm_structs::HidEvent readValue<gm_structs::HidEvent>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::HidEvent obj;
        obj.type = gm::wire::codec::readValue<gm_enums::HidEventType>(_buf);
        obj.handle = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.report_id = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.size = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.data = gm::wire::codec::readVector<double>(_buf);
        obj.device = gm::wire::codec::readOptional<gm_structs::HidDeviceInfo>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::HidAccessResult>(gm::byteio::IByteWriter& _buf, const gm_structs::HidAccessResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.success);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
        gm::wire::codec::writeValue(_buf, obj.devices);
    }

    template<>
    inline gm_structs::HidAccessResult readValue<gm_structs::HidAccessResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::HidAccessResult obj;
        obj.success = gm::wire::codec::readValue<bool>(_buf);
        obj.error = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        obj.devices = gm::wire::codec::readVector<gm_structs::HidDeviceInfo>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::HidDeviceInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

    template<>
    struct gm_struct_traits<gm_structs::HidEvent>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 1;
    };

    template<>
    struct gm_struct_traits<gm_structs::HidAccessResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 2;
    };

}

std::string hid_get_version();
std::string hid_last_error();
bool hid_is_supported();
void hid_shutdown();
std::int32_t hid_get_open_count();
std::vector<gm_structs::HidDeviceInfo> hid_enumerate(std::int32_t vendor_id, std::int32_t product_id);
std::int32_t hid_watch(const gm::wire::GMFunction& callback, std::int32_t interval_ms);
std::int32_t hid_unwatch();
std::int32_t hid_request_access(std::int32_t vendor_id, std::int32_t product_id, std::int32_t usage_page, std::int32_t usage, const gm::wire::GMFunction& callback);
bool hid_has_access(std::string_view path);
std::int32_t hid_open(std::int32_t vendor_id, std::int32_t product_id, std::string_view serial_number, const gm::wire::GMFunction& callback);
std::int32_t hid_open_path(std::string_view path, const gm::wire::GMFunction& callback);
std::int32_t hid_close(std::int32_t handle);
bool hid_is_open(std::int32_t handle);
std::optional<gm_structs::HidDeviceInfo> hid_get_device_info(std::int32_t handle);
std::int32_t hid_set_nonblocking(std::int32_t handle, bool nonblocking);
std::int32_t hid_read(std::int32_t handle, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size);
std::int32_t hid_read_timeout(std::int32_t handle, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size, std::int32_t timeout_ms);
std::int32_t hid_read_start(std::int32_t handle, gm_enums::HidReadMode mode, std::int32_t queue_size);
std::int32_t hid_read_stop(std::int32_t handle);
std::int32_t hid_get_dropped_count(std::int32_t handle);
std::int32_t hid_set_input_buffers(std::int32_t handle, std::int32_t count);
std::int32_t hid_write(std::int32_t handle, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size);
std::int32_t hid_send_output_report(std::int32_t handle, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size);
std::int32_t hid_send_feature_report(std::int32_t handle, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size);
std::int32_t hid_get_feature_report(std::int32_t handle, std::int32_t report_id, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size);
std::int32_t hid_request_feature_report(std::int32_t handle, std::int32_t report_id, std::int32_t max_size);
std::int32_t hid_get_input_report(std::int32_t handle, std::int32_t report_id, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size);
std::int32_t hid_get_report_descriptor(std::int32_t handle, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size);
std::string hid_get_indexed_string(std::int32_t handle, std::int32_t index);
