// GMHID desktop backend: a thin C++ layer over hidapi (Windows, macOS, Linux).
// Only hid_backend.cpp includes hidapi.h (with its symbols renamed): the generated glue declares GML-facing functions
// called hid_open, hid_read... which would clash with hidapi's C functions of the same names.
#pragma once

#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

namespace hb
{
    struct DevInfo
    {
        std::string path;
        int vendor_id = 0;
        int product_id = 0;
        std::string serial_number;
        int release_number = 0;
        std::string manufacturer;
        std::string product;
        int usage_page = 0;
        int usage = 0;
        int interface_number = -1;
        int bus_type = 0;
        bool has_access = true;           // Linux: the player may open the node (udev rule); elsewhere always true
        bool ready = true;                // Linux: false while the device is listed but its node is not there (yet)
        unsigned long long node = 0;      // Linux: tells two devices that got the same /dev/hidrawN apart
    };

    // Linux: may this process open the node? Elsewhere always true (only opening tells)
    bool can_access(const std::string& path);

    struct Dev;   // an open hidapi device

    // hid_init once; false + err when it fails
    bool init(std::string& err);
    void exit();

    std::string version();          // "0.16.0"
    const char* backend_name();     // "windows", "macos", "linux"

    // Every interface matching the ids (0 = any). ok = false + err on failure.
    std::vector<DevInfo> enumerate(int vendor_id, int product_id, bool& ok, std::string& err);

    Dev* open(int vendor_id, int product_id, const std::string& serial, std::string& err);
    Dev* open_path(const std::string& path, std::string& err);
    void close(Dev* d);

    // hidapi semantics: >= 0 bytes, -1 error (err set)
    int read_timeout(Dev* d, std::uint8_t* data, std::size_t size, int timeout_ms, std::string& err);
    int read(Dev* d, std::uint8_t* data, std::size_t size, std::string& err);
    int set_nonblocking(Dev* d, bool nonblocking, std::string& err);
    int set_input_buffers(Dev* d, int count, std::string& err);
    void read_interrupt(Dev* d);
    void read_clear_interrupt(Dev* d);

    int write(Dev* d, const std::uint8_t* data, std::size_t size, std::string& err);
    int send_output_report(Dev* d, const std::uint8_t* data, std::size_t size, std::string& err);
    int send_feature_report(Dev* d, const std::uint8_t* data, std::size_t size, std::string& err);
    // data[0] = report id on input
    int get_feature_report(Dev* d, std::uint8_t* data, std::size_t size, std::string& err);
    int get_input_report(Dev* d, std::uint8_t* data, std::size_t size, std::string& err);
    int get_report_descriptor(Dev* d, std::uint8_t* data, std::size_t size, std::string& err);
    bool get_indexed_string(Dev* d, int index, std::string& out, std::string& err);
    bool get_info(Dev* d, DevInfo& out, std::string& err);

    std::string utf8(const wchar_t* w);
}
