// GMHID desktop backend over hidapi. See hid_backend.h.
#include "hid_backend.h"

#if defined(GMHID_HAS_HIDAPI)

#include "gmhid_hidapi_rename.h"
#include "hidapi.h"
#if defined(__APPLE__)
#include "../../third_party/hidapi/mac/hidapi_darwin.h"
#endif
#if defined(__linux__)
#include <sys/stat.h>
#include <unistd.h>
#endif

#include <cwchar>
#include <mutex>

namespace hb
{
    struct Dev
    {
        hid_device* h = nullptr;
    };

    namespace
    {
        std::mutex g_init_m;
        bool g_inited = false;

        std::string dev_error(hid_device* h)
        {
            const wchar_t* w = gmhidapi_error(h);
            std::string s = utf8(w);
            return s.empty() ? std::string("unknown hidapi error") : s;
        }

        std::string read_error(hid_device* h)
        {
            const wchar_t* w = gmhidapi_read_error(h);
            std::string s = utf8(w);
            return s.empty() ? dev_error(h) : s;
        }

        void to_info(const hid_device_info* i, DevInfo& o)
        {
            o.path = i->path ? i->path : "";
            o.vendor_id = i->vendor_id;
            o.product_id = i->product_id;
            o.serial_number = utf8(i->serial_number);
            o.release_number = i->release_number;
            o.manufacturer = utf8(i->manufacturer_string);
            o.product = utf8(i->product_string);
            o.usage_page = i->usage_page;
            o.usage = i->usage;
            o.interface_number = i->interface_number;
            o.bus_type = static_cast<int>(i->bus_type);
#if defined(__linux__)
            o.has_access = can_access(o.path);
            struct stat s{};
            o.ready = ::stat(o.path.c_str(), &s) == 0;
            if (o.ready) o.node = static_cast<unsigned long long>(s.st_ino);
#endif
        }
    }

    bool can_access(const std::string& path)
    {
#if defined(__linux__)
        return ::access(path.c_str(), R_OK | W_OK) == 0;   // hidapi opens it read / write
#else
        (void)path;
        return true;
#endif
    }

    std::string utf8(const wchar_t* w)
    {
        std::string out;
        if (!w) return out;
        for (; *w; ++w)
        {
            std::uint32_t c = static_cast<std::uint32_t>(*w);
#if WCHAR_MAX <= 0xFFFF
            // UTF-16 (Windows): join surrogate pairs
            if (c >= 0xD800 && c <= 0xDBFF && w[1] >= 0xDC00 && w[1] <= 0xDFFF)
            {
                c = 0x10000 + ((c - 0xD800) << 10) + (static_cast<std::uint32_t>(w[1]) - 0xDC00);
                ++w;
            }
#endif
            if (c < 0x80) out += static_cast<char>(c);
            else if (c < 0x800)
            {
                out += static_cast<char>(0xC0 | (c >> 6));
                out += static_cast<char>(0x80 | (c & 0x3F));
            }
            else if (c < 0x10000)
            {
                out += static_cast<char>(0xE0 | (c >> 12));
                out += static_cast<char>(0x80 | ((c >> 6) & 0x3F));
                out += static_cast<char>(0x80 | (c & 0x3F));
            }
            else
            {
                out += static_cast<char>(0xF0 | (c >> 18));
                out += static_cast<char>(0x80 | ((c >> 12) & 0x3F));
                out += static_cast<char>(0x80 | ((c >> 6) & 0x3F));
                out += static_cast<char>(0x80 | (c & 0x3F));
            }
        }
        return out;
    }

    static std::wstring wide(const std::string& s)
    {
        std::wstring out;
        std::size_t i = 0;
        while (i < s.size())
        {
            std::uint32_t c = static_cast<unsigned char>(s[i]);
            int extra = 0;
            if (c >= 0xF0) { c &= 0x07; extra = 3; }
            else if (c >= 0xE0) { c &= 0x0F; extra = 2; }
            else if (c >= 0xC0) { c &= 0x1F; extra = 1; }
            ++i;
            for (int k = 0; k < extra && i < s.size(); ++k, ++i) c = (c << 6) | (static_cast<unsigned char>(s[i]) & 0x3F);
#if WCHAR_MAX <= 0xFFFF
            if (c >= 0x10000)
            {
                c -= 0x10000;
                out += static_cast<wchar_t>(0xD800 + (c >> 10));
                out += static_cast<wchar_t>(0xDC00 + (c & 0x3FF));
                continue;
            }
#endif
            out += static_cast<wchar_t>(c);
        }
        return out;
    }

    bool init(std::string& err)
    {
        std::lock_guard<std::mutex> lk(g_init_m);
        if (g_inited) return true;
        if (gmhidapi_init() != 0)
        {
            err = "hid_init failed: " + dev_error(nullptr);
            return false;
        }
#if defined(__APPLE__)
        // Shared access: a game must not take a gamepad / keyboard away from the rest of the system
        gmhidapi_darwin_set_open_exclusive(0);
#endif
        g_inited = true;
        return true;
    }

    void exit()
    {
        std::lock_guard<std::mutex> lk(g_init_m);
        if (!g_inited) return;
        gmhidapi_exit();
        g_inited = false;
    }

    std::string version() { return gmhidapi_version_str(); }

    const char* backend_name()
    {
#if defined(_WIN32)
        return "windows";
#elif defined(__APPLE__)
        return "macos";
#else
        return "linux hidraw";
#endif
    }

    std::vector<DevInfo> enumerate(int vendor_id, int product_id, bool& ok, std::string& err)
    {
        std::vector<DevInfo> out;
        ok = true;
        hid_device_info* list = gmhidapi_enumerate(static_cast<unsigned short>(vendor_id), static_cast<unsigned short>(product_id));
        if (!list)
        {
            // NULL means "none" or a failure: hidapi sets the global error only for failures
            std::string e = utf8(gmhidapi_error(nullptr));
            if (!e.empty() && e != "Success" && e.find("No HID devices") == std::string::npos)
            {
                ok = false;
                err = e;
            }
            return out;
        }
        for (hid_device_info* i = list; i; i = i->next)
        {
            DevInfo d;
            to_info(i, d);
            out.push_back(std::move(d));
        }
        gmhidapi_free_enumeration(list);
        return out;
    }

    Dev* open(int vendor_id, int product_id, const std::string& serial, std::string& err)
    {
        std::wstring ws = wide(serial);
        hid_device* h = gmhidapi_open(static_cast<unsigned short>(vendor_id), static_cast<unsigned short>(product_id),
                                      serial.empty() ? nullptr : ws.c_str());
        if (!h)
        {
            err = dev_error(nullptr);
            return nullptr;
        }
        return new Dev{h};
    }

    Dev* open_path(const std::string& path, std::string& err)
    {
        hid_device* h = gmhidapi_open_path(path.c_str());
        if (!h)
        {
            err = dev_error(nullptr);
            return nullptr;
        }
        return new Dev{h};
    }

    void close(Dev* d)
    {
        if (!d) return;
        if (d->h) gmhidapi_close(d->h);
        delete d;
    }

    int read_timeout(Dev* d, std::uint8_t* data, std::size_t size, int timeout_ms, std::string& err)
    {
        int r = gmhidapi_read_timeout(d->h, data, size, timeout_ms);
        if (r < 0) err = read_error(d->h);
        return r;
    }

    int read(Dev* d, std::uint8_t* data, std::size_t size, std::string& err)
    {
        int r = gmhidapi_read(d->h, data, size);
        if (r < 0) err = read_error(d->h);
        return r;
    }

    int set_nonblocking(Dev* d, bool nonblocking, std::string& err)
    {
        int r = gmhidapi_set_nonblocking(d->h, nonblocking ? 1 : 0);
        if (r < 0) err = dev_error(d->h);
        return r;
    }

    int set_input_buffers(Dev* d, int count, std::string& err)
    {
        int r = gmhidapi_set_num_input_buffers(d->h, count);
        if (r < 0) err = dev_error(d->h);
        return r;
    }

    void read_interrupt(Dev* d) { gmhidapi_read_interrupt(d->h); }
    void read_clear_interrupt(Dev* d) { gmhidapi_read_clear_interrupt(d->h); }

    int write(Dev* d, const std::uint8_t* data, std::size_t size, std::string& err)
    {
        int r = gmhidapi_write(d->h, data, size);
        if (r < 0) err = dev_error(d->h);
        return r;
    }

    int send_output_report(Dev* d, const std::uint8_t* data, std::size_t size, std::string& err)
    {
        int r = gmhidapi_send_output_report(d->h, data, size);
        if (r < 0) err = dev_error(d->h);
        return r;
    }

    int send_feature_report(Dev* d, const std::uint8_t* data, std::size_t size, std::string& err)
    {
        int r = gmhidapi_send_feature_report(d->h, data, size);
        if (r < 0) err = dev_error(d->h);
        return r;
    }

    int get_feature_report(Dev* d, std::uint8_t* data, std::size_t size, std::string& err)
    {
        int r = gmhidapi_get_feature_report(d->h, data, size);
        if (r < 0) err = dev_error(d->h);
        return r;
    }

    int get_input_report(Dev* d, std::uint8_t* data, std::size_t size, std::string& err)
    {
        int r = gmhidapi_get_input_report(d->h, data, size);
        if (r < 0) err = dev_error(d->h);
        return r;
    }

    int get_report_descriptor(Dev* d, std::uint8_t* data, std::size_t size, std::string& err)
    {
        int r = gmhidapi_get_report_descriptor(d->h, data, size);
        if (r < 0) err = dev_error(d->h);
        return r;
    }

    bool get_indexed_string(Dev* d, int index, std::string& out, std::string& err)
    {
        wchar_t buf[256];
        buf[0] = 0;
        if (gmhidapi_get_indexed_string(d->h, index, buf, 255) < 0)
        {
            err = dev_error(d->h);
            return false;
        }
        buf[255] = 0;
        out = utf8(buf);
        return true;
    }

    bool get_info(Dev* d, DevInfo& out, std::string& err)
    {
        hid_device_info* i = gmhidapi_get_device_info(d->h);
        if (!i)
        {
            err = dev_error(d->h);
            return false;
        }
        to_info(i, out);
        return true;
    }
}

#else // no hidapi on this target (never compiled into a shipped library)

namespace hb
{
    struct Dev {};
    static const char* kNo = "hidapi is not built for this target";
    bool init(std::string& err) { err = kNo; return false; }
    void exit() {}
    std::string version() { return "none"; }
    const char* backend_name() { return "none"; }
    std::vector<DevInfo> enumerate(int, int, bool& ok, std::string& err) { ok = false; err = kNo; return {}; }
    Dev* open(int, int, const std::string&, std::string& err) { err = kNo; return nullptr; }
    Dev* open_path(const std::string&, std::string& err) { err = kNo; return nullptr; }
    void close(Dev*) {}
    int read_timeout(Dev*, std::uint8_t*, std::size_t, int, std::string& err) { err = kNo; return -1; }
    int read(Dev*, std::uint8_t*, std::size_t, std::string& err) { err = kNo; return -1; }
    int set_nonblocking(Dev*, bool, std::string& err) { err = kNo; return -1; }
    int set_input_buffers(Dev*, int, std::string& err) { err = kNo; return -1; }
    bool can_access(const std::string&) { return false; }
    void read_interrupt(Dev*) {}
    void read_clear_interrupt(Dev*) {}
    int write(Dev*, const std::uint8_t*, std::size_t, std::string& err) { err = kNo; return -1; }
    int send_output_report(Dev*, const std::uint8_t*, std::size_t, std::string& err) { err = kNo; return -1; }
    int send_feature_report(Dev*, const std::uint8_t*, std::size_t, std::string& err) { err = kNo; return -1; }
    int get_feature_report(Dev*, std::uint8_t*, std::size_t, std::string& err) { err = kNo; return -1; }
    int get_input_report(Dev*, std::uint8_t*, std::size_t, std::string& err) { err = kNo; return -1; }
    int get_report_descriptor(Dev*, std::uint8_t*, std::size_t, std::string& err) { err = kNo; return -1; }
    bool get_indexed_string(Dev*, int, std::string&, std::string& err) { err = kNo; return false; }
    bool get_info(Dev*, DevInfo&, std::string& err) { err = kNo; return false; }
    std::string utf8(const wchar_t*) { return {}; }
}

#endif
