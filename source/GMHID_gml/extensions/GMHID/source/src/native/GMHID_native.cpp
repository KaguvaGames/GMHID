// GMHID for Windows, macOS and Linux (hidapi). Android is AndroidSource/Java/GMHID.java, HTML5 is GMHID.js.
//
// Threads:
//  - the game thread runs every hid_* call;
//  - each handle in hid_read_start has a reader thread that blocks in hidapi's read and posts reports;
//  - hid_watch has one watcher thread that re-lists devices every interval and posts the differences.
// Callbacks go through extgen's GMFunction::call (thread-safe; delivered on the game thread next frame).
// hidapi calls that touch its global device list (enumerate, open, close) are serialized by g_api_m; per-device
// calls from the game thread by Device::io. A reader thread never takes either lock while the game thread waits for
// it (hid_close / hid_read_stop stop and join the reader before locking).
#include "GMHID_native.h"
#include "hid_backend.h"

#include <algorithm>
#include <atomic>
#include <cctype>
#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <cstring>
#include <deque>
#include <map>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

using namespace gm::wire;
using namespace gm_structs;
using namespace gm_enums;

namespace
{
    constexpr const char* kVersion = "1.0.0";
    constexpr std::size_t kMaxReport = 4096;      // largest report a read takes (HID reports are <= 4 KiB in practice)
    constexpr int kReaderPollMs = 100;            // the reader thread re-checks its stop flag at least this often
    constexpr int kDefaultQueue = 256;
    constexpr int kMaxQueue = 4096;

    // -----------------------------------------------------------------------------------------------------------------
    // Errors
    // -----------------------------------------------------------------------------------------------------------------

    std::mutex g_err_m;
    std::string g_last_error;

    void set_error(const std::string& msg)
    {
        std::lock_guard<std::mutex> lk(g_err_m);
        g_last_error = msg;
    }

    std::int32_t fail(HidError e, const std::string& msg)
    {
        set_error(msg);
        return static_cast<std::int32_t>(e);
    }

    constexpr std::int32_t E(HidError e) { return static_cast<std::int32_t>(e); }

    std::string lower(std::string s)
    {
        std::transform(s.begin(), s.end(), s.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
        return s;
    }

    bool looks_like_access_denied(const std::string& err)
    {
        std::string e = lower(err);
        return e.find("denied") != std::string::npos || e.find("permission") != std::string::npos ||
               e.find("not permitted") != std::string::npos || e.find("0xe00002e2") != std::string::npos ||
               e.find("exclusive") != std::string::npos;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Init
    // -----------------------------------------------------------------------------------------------------------------

    std::mutex g_api_m;   // hidapi's global list: enumerate / open / close / exit

    bool ensure_init(std::string* why = nullptr)
    {
        std::string err;
        if (hb::init(err)) return true;
        set_error(err);
        if (why) *why = err;
        return false;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Structs
    // -----------------------------------------------------------------------------------------------------------------

    HidDeviceInfo to_gm(const hb::DevInfo& d)
    {
        HidDeviceInfo o{};
        o.path = d.path;
        o.vendor_id = d.vendor_id;
        o.product_id = d.product_id;
        o.serial_number = d.serial_number;
        o.release_number = d.release_number;
        o.manufacturer = d.manufacturer;
        o.product = d.product;
        o.usage_page = d.usage_page;
        o.usage = d.usage;
        o.interface_number = d.interface_number;
        o.bus_type = static_cast<HidBusType>((d.bus_type >= 0 && d.bus_type <= 5) ? d.bus_type : 0);
        o.has_access = d.has_access;
        return o;
    }

    HidEvent make_event(HidEventType type, std::int32_t handle)
    {
        HidEvent e{};
        e.type = type;
        e.handle = handle;
        e.error = 0;
        e.report_id = 0;
        e.size = 0;
        return e;
    }

    // What a report descriptor says: whether reports are numbered, and its first top-level usage
    struct DescriptorSummary
    {
        bool numbered = false;
        int usage_page = 0;
        int usage = 0;
    };

    DescriptorSummary summarize_descriptor(const std::uint8_t* p, std::size_t n)
    {
        DescriptorSummary s;
        std::size_t i = 0;
        int page = 0;
        bool got_usage = false;
        int depth = 0;
        while (i < n)
        {
            std::uint8_t prefix = p[i];
            if (prefix == 0xFE)   // long item: 0xFE, size, tag, data
            {
                if (i + 1 >= n) break;
                i += 3 + static_cast<std::size_t>(p[i + 1]);
                continue;
            }
            std::size_t size = prefix & 0x03u;
            if (size == 3) size = 4;
            if (i + 1 + size > n) break;
            std::uint32_t v = 0;
            for (std::size_t k = 0; k < size; ++k) v |= static_cast<std::uint32_t>(p[i + 1 + k]) << (8 * k);
            std::uint8_t tag = prefix & 0xFCu;
            switch (tag)
            {
                case 0x84: s.numbered = true; break;                       // Report ID
                case 0x04: page = static_cast<int>(v & 0xFFFF); break;     // Usage Page
                case 0x08:                                                 // Usage
                    if (depth == 0 && !got_usage)
                    {
                        if (size == 4) { s.usage_page = static_cast<int>(v >> 16); s.usage = static_cast<int>(v & 0xFFFF); }
                        else { s.usage_page = page; s.usage = static_cast<int>(v); }
                        got_usage = true;
                    }
                    break;
                case 0xA0: ++depth; break;                                 // Collection
                case 0xC0: if (depth > 0) --depth; break;                  // End Collection
                default: break;
            }
            i += 1 + size;
        }
        return s;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Devices
    // -----------------------------------------------------------------------------------------------------------------

    struct Device
    {
        std::int32_t handle = 0;
        hb::Dev* dev = nullptr;
        std::mutex io;                  // the game thread's calls on this device
        GMFunction callback;            // guarded by cb_m
        std::mutex cb_m;
        HidDeviceInfo info{};
        bool numbered = false;
        bool nonblocking = true;
        std::atomic<bool> disconnected{false};

        // hid_read_start
        std::thread reader;
        std::atomic<bool> stop{false};
        std::atomic<bool> reader_alive{false};   // false once the reader thread ended by itself (unplug, no access)
        std::atomic<int> mode{-1};      // -1: not reading in the background; else HidReadMode
        std::mutex qm;
        std::condition_variable qcv;
        std::deque<std::vector<std::uint8_t>> queue;
        std::size_t queue_cap = kDefaultQueue;
        bool notified = false;          // an Input event for a non-empty queue is on its way
        std::atomic<std::int64_t> dropped{0};

        GMFunction get_callback()
        {
            std::lock_guard<std::mutex> lk(cb_m);
            return callback;
        }

        void post(const HidEvent& e)
        {
            GMFunction cb = get_callback();
            if (cb) cb.call(e);
        }
    };

    std::mutex g_m;
    std::map<std::int32_t, std::shared_ptr<Device>> g_devices;
    std::int32_t g_next_handle = 1;

    std::shared_ptr<Device> get(std::int32_t handle, const char* fn)
    {
        {
            std::lock_guard<std::mutex> lk(g_m);
            auto it = g_devices.find(handle);
            if (it != g_devices.end()) return it->second;
        }
        set_error(std::string(fn) + ": invalid handle " + std::to_string(handle));
        return nullptr;
    }

    bool device_present(const std::string& path)
    {
        std::lock_guard<std::mutex> lk(g_api_m);
        bool ok = true;
        std::string err;
        auto list = hb::enumerate(0, 0, ok, err);
        if (!ok) return true;   // can't tell: assume it is still there
        for (const auto& d : list)
            if (d.path == path) return true;
        return false;
    }

    void mark_disconnected(Device& d, const std::string& why)
    {
        if (d.disconnected.exchange(true)) return;
        HidEvent e = make_event(HidEventType::Closed, d.handle);
        e.error = E(HidError::Disconnected);
        e.message = why.empty() ? std::string("the device was disconnected") : why;
        set_error(e.message);
        d.post(e);
        d.qcv.notify_all();
    }

    // A failed transfer on the game thread: unplugged, or an I/O error?
    std::int32_t io_failure(Device& d, const char* fn, const std::string& err)
    {
        if (d.disconnected.load() || !device_present(d.info.path))
        {
            mark_disconnected(d, "the device was disconnected (" + err + ")");
            return fail(HidError::Disconnected, std::string(fn) + ": the device was disconnected: " + err);
        }
        if (looks_like_access_denied(err))
            return fail(HidError::AccessDenied, std::string(fn) + ": " + err +
                                                    " (the system keeps this interface: Windows opens keyboards, mice, "
                                                    "touchpads and pens for feature reports only)");
        return fail(HidError::IoFailed, std::string(fn) + ": " + err);
    }

    bool check_span(const GMBuffer& buffer, std::int32_t offset, std::int32_t size, const char* fn, std::int32_t& rc)
    {
        if (!buffer.data() || offset < 0 || size < 0 ||
            static_cast<std::uint64_t>(offset) + static_cast<std::uint64_t>(size) > buffer.length())
        {
            rc = fail(HidError::InvalidArgument, std::string(fn) + ": offset " + std::to_string(offset) + " + size " +
                                                     std::to_string(size) + " is outside the buffer (" +
                                                     std::to_string(buffer.length()) + " bytes)");
            return false;
        }
        rc = 0;
        return true;
    }

    std::uint8_t* span(GMBuffer& buffer, std::int32_t offset)
    {
        return static_cast<std::uint8_t*>(buffer.data()) + offset;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Background reading
    // -----------------------------------------------------------------------------------------------------------------

    void deliver_report(Device& d, const std::uint8_t* data, int n)
    {
        if (d.mode.load() == static_cast<int>(HidReadMode::Events))
        {
            HidEvent e = make_event(HidEventType::Input, d.handle);
            e.size = n;
            e.report_id = (d.numbered && n > 0) ? data[0] : 0;
            e.data.assign(data, data + n);
            d.post(e);
            return;
        }
        // Queue mode
        bool send = false;
        std::size_t waiting = 0;
        {
            std::lock_guard<std::mutex> lk(d.qm);
            if (d.queue.size() >= d.queue_cap)
            {
                d.queue.pop_front();
                d.dropped.fetch_add(1);
            }
            d.queue.emplace_back(data, data + n);
            waiting = d.queue.size();
            if (!d.notified)
            {
                d.notified = true;
                send = true;
            }
        }
        d.qcv.notify_all();
        if (send)
        {
            HidEvent e = make_event(HidEventType::Input, d.handle);
            e.size = static_cast<std::int32_t>(waiting);
            d.post(e);
        }
    }

    void reader_loop(Device& d);

    void reader_main(std::shared_ptr<Device> dp)
    {
        reader_loop(*dp);
        dp->reader_alive.store(false);
    }

    void reader_loop(Device& d)
    {
        std::vector<std::uint8_t> buf(kMaxReport);
        int failures = 0;
        while (!d.stop.load())
        {
            std::string err;
            int r = hb::read_timeout(d.dev, buf.data(), buf.size(), kReaderPollMs, err);
            if (d.stop.load()) break;
            if (r < 0)
            {
                if (!device_present(d.info.path))
                {
                    mark_disconnected(d, "the device was disconnected (" + err + ")");
                    break;
                }
                if (looks_like_access_denied(err))
                {
                    // the OS lets us open this interface but not read it (Windows: keyboards, mice, pens): say it
                    // once and stop; hid_read_stop / hid_close still work
                    HidEvent e = make_event(HidEventType::Error, d.handle);
                    e.error = E(HidError::AccessDenied);
                    e.message = "this interface cannot be read (the system keeps it): " + err;
                    set_error(e.message);
                    d.post(e);
                    break;
                }
                if (++failures >= 5)
                {
                    HidEvent e = make_event(HidEventType::Closed, d.handle);
                    e.error = E(HidError::IoFailed);
                    e.message = "reading stopped after repeated errors: " + err;
                    set_error(e.message);
                    d.disconnected.store(true);
                    d.post(e);
                    d.qcv.notify_all();
                    break;
                }
                HidEvent e = make_event(HidEventType::Error, d.handle);
                e.error = E(HidError::IoFailed);
                e.message = "read failed: " + err;
                set_error(e.message);
                d.post(e);
                std::this_thread::sleep_for(std::chrono::milliseconds(200));
                continue;
            }
            failures = 0;
            if (r > 0) deliver_report(d, buf.data(), r);
        }
    }

    void stop_reader(Device& d)
    {
        if (d.reader.joinable())
        {
            d.stop.store(true);
            hb::read_interrupt(d.dev);
            d.qcv.notify_all();
            d.reader.join();
            hb::read_clear_interrupt(d.dev);
            d.stop.store(false);
        }
        d.mode.store(-1);
        std::lock_guard<std::mutex> lk(d.qm);
        d.queue.clear();
        d.notified = false;
        d.qcv.notify_all();
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Opening / closing
    // -----------------------------------------------------------------------------------------------------------------

    std::int32_t finish_open(hb::Dev* dev, const GMFunction& callback)
    {
        auto d = std::make_shared<Device>();
        d->dev = dev;
        d->callback = callback;

        std::string err;
        hb::DevInfo info;
        if (hb::get_info(dev, info, err)) d->info = to_gm(info);
        hb::set_nonblocking(dev, true, err);

        std::vector<std::uint8_t> desc(kMaxReport);
        int n = hb::get_report_descriptor(dev, desc.data(), desc.size(), err);
        if (n > 0)
        {
            DescriptorSummary s = summarize_descriptor(desc.data(), static_cast<std::size_t>(n));
            d->numbered = s.numbered;
            if (d->info.usage_page == 0 && d->info.usage == 0)
            {
                d->info.usage_page = s.usage_page;
                d->info.usage = s.usage;
            }
        }

        {
            std::lock_guard<std::mutex> lk(g_m);
            if (g_next_handle <= 0) g_next_handle = 1;
            d->handle = g_next_handle++;
            g_devices[d->handle] = d;
        }

        HidEvent e = make_event(HidEventType::Opened, d->handle);
        e.device = d->info;
        d->post(e);
        return d->handle;
    }

    std::int32_t open_failure(const char* fn, const std::string& what, const std::string& err, bool present)
    {
        if (!present) return fail(HidError::NotFound, std::string(fn) + ": no device " + what);
        if (looks_like_access_denied(err))
            return fail(HidError::AccessDenied, std::string(fn) + ": access denied to " + what + ": " + err +
                                                    " (Linux: add a udev rule, see the docs; Windows / macOS keep "
                                                    "keyboards and mice for themselves)");
        return fail(HidError::OpenFailed, std::string(fn) + ": could not open " + what + ": " + err);
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Hot-plug watcher
    // -----------------------------------------------------------------------------------------------------------------

    struct Watcher
    {
        std::mutex m;
        std::condition_variable cv;
        std::thread thread;
        bool stop = false;
        GMFunction callback;
        int interval_ms = 1000;
    };
    Watcher g_watch;
    std::mutex g_watch_life_m;   // hid_watch / hid_unwatch / shutdown

    struct Known
    {
        HidDeviceInfo info;
        unsigned long long node;
    };
    using KnownMap = std::map<std::string, Known>;   // by path

    void watcher_main(KnownMap known)
    {
        for (;;)
        {
            GMFunction cb;
            {
                std::unique_lock<std::mutex> lk(g_watch.m);
                g_watch.cv.wait_for(lk, std::chrono::milliseconds(g_watch.interval_ms), [] { return g_watch.stop; });
                if (g_watch.stop) return;
                cb = g_watch.callback;
            }
            bool ok = true;
            std::string err;
            std::vector<hb::DevInfo> list;
            {
                std::lock_guard<std::mutex> lk(g_api_m);
                list = hb::enumerate(0, 0, ok, err);
            }
            if (!ok) continue;
            KnownMap now;
            for (const auto& d : list)
                if (d.ready) now.emplace(d.path, Known{to_gm(d), d.node});
            // Same path but another node: Linux gave a new device the /dev/hidrawN of one that left since the last look
            auto same = [](const KnownMap& map, const KnownMap::value_type& kv) {
                auto it = map.find(kv.first);
                return it != map.end() && it->second.node == kv.second.node;
            };
            for (const auto& kv : known)
            {
                if (same(now, kv)) continue;
                HidEvent e = make_event(HidEventType::DeviceRemoved, 0);
                e.device = kv.second.info;
                if (cb) cb.call(e);
            }
            for (auto& kv : now)
            {
                if (same(known, kv)) continue;
                // Linux: udev gives the player access a moment after the node appears. Wait for it (briefly: there may
                // be no rule), so a game can open the device as soon as it hears about it
                for (int i = 0; i < 10 && !kv.second.info.has_access; ++i)
                {
                    std::unique_lock<std::mutex> lk(g_watch.m);
                    if (g_watch.cv.wait_for(lk, std::chrono::milliseconds(50), [] { return g_watch.stop; })) return;
                    kv.second.info.has_access = hb::can_access(kv.first);
                }
                HidEvent e = make_event(HidEventType::DeviceAdded, 0);
                e.device = kv.second.info;
                if (cb) cb.call(e);
            }
            known.swap(now);
        }
    }

    void stop_watcher()
    {
        std::thread t;
        {
            std::lock_guard<std::mutex> lk(g_watch.m);
            g_watch.stop = true;
            t = std::move(g_watch.thread);
        }
        g_watch.cv.notify_all();
        if (t.joinable()) t.join();
        std::lock_guard<std::mutex> lk(g_watch.m);
        g_watch.callback = nullptr;
        g_watch.stop = false;
    }

    bool matches(const hb::DevInfo& d, int vid, int pid, int usage_page, int usage)
    {
        return (vid == 0 || d.vendor_id == vid) && (pid == 0 || d.product_id == pid) &&
               (usage_page == 0 || d.usage_page == usage_page) && (usage == 0 || d.usage == usage);
    }

    std::int32_t read_common(std::int32_t handle, GMBuffer& buffer, std::int32_t offset, std::int32_t size,
                             std::int32_t timeout_ms, bool follow_mode, const char* fn)
    {
        auto d = get(handle, fn);
        if (!d) return E(HidError::InvalidHandle);
        std::int32_t rc;
        if (!check_span(buffer, offset, size, fn, rc)) return rc;
        if (timeout_ms < -1) return fail(HidError::InvalidArgument, std::string(fn) + ": timeout_ms must be -1 or more");
        if (size == 0) return fail(HidError::InvalidArgument, std::string(fn) + ": size must be at least 1");
        std::uint8_t* out = span(buffer, offset);
        // hid_read follows the handle's blocking mode; hid_read_timeout its own timeout
        int wait_ms = follow_mode ? (d->nonblocking ? 0 : -1) : timeout_ms;

        int mode = d->mode.load();
        if (mode == static_cast<int>(HidReadMode::Events))
            return fail(HidError::Busy, std::string(fn) + ": hid_read_start(Events) is delivering this handle's reports");
        if (mode == static_cast<int>(HidReadMode::Queue))
        {
            std::unique_lock<std::mutex> lk(d->qm);
            auto ready = [&] { return !d->queue.empty() || d->disconnected.load() || d->mode.load() < 0; };
            if (wait_ms < 0) d->qcv.wait(lk, ready);
            else if (wait_ms > 0) d->qcv.wait_for(lk, std::chrono::milliseconds(wait_ms), ready);
            if (d->queue.empty())
            {
                d->notified = false;
                if (d->disconnected.load()) return fail(HidError::Disconnected, std::string(fn) + ": the device was disconnected");
                return 0;
            }
            std::vector<std::uint8_t> rep = std::move(d->queue.front());
            d->queue.pop_front();
            if (d->queue.empty()) d->notified = false;
            std::size_t n = std::min(rep.size(), static_cast<std::size_t>(size));
            std::memcpy(out, rep.data(), n);
            return static_cast<std::int32_t>(n);
        }

        if (d->disconnected.load()) return fail(HidError::Disconnected, std::string(fn) + ": the device was disconnected");
        std::lock_guard<std::mutex> lk(d->io);
        std::string err;
        int r;
        if (static_cast<std::size_t>(size) >= kMaxReport)
            r = hb::read_timeout(d->dev, out, static_cast<std::size_t>(size), wait_ms, err);
        else
        {
            // read the whole report, then cut it to size
            std::vector<std::uint8_t> tmp(kMaxReport);
            r = hb::read_timeout(d->dev, tmp.data(), tmp.size(), wait_ms, err);
            if (r > 0)
            {
                r = std::min(r, static_cast<int>(size));
                std::memcpy(out, tmp.data(), static_cast<std::size_t>(r));
            }
        }
        if (r < 0) return io_failure(*d, fn, err);
        return r;
    }

    using SendFn = int (*)(hb::Dev*, const std::uint8_t*, std::size_t, std::string&);

    std::int32_t send_common(std::int32_t handle, GMBuffer& buffer, std::int32_t offset, std::int32_t size, SendFn fn_ptr,
                             const char* fn)
    {
        auto d = get(handle, fn);
        if (!d) return E(HidError::InvalidHandle);
        std::int32_t rc;
        if (!check_span(buffer, offset, size, fn, rc)) return rc;
        if (size < 1) return fail(HidError::InvalidArgument, std::string(fn) + ": size must be at least 1 (the report ID byte)");
        if (d->disconnected.load()) return fail(HidError::Disconnected, std::string(fn) + ": the device was disconnected");
        std::lock_guard<std::mutex> lk(d->io);
        std::string err;
        int r = fn_ptr(d->dev, span(buffer, offset), static_cast<std::size_t>(size), err);
        if (r < 0) return io_failure(*d, fn, err);
        return r;
    }

    using GetFn = int (*)(hb::Dev*, std::uint8_t*, std::size_t, std::string&);

    std::int32_t get_report_common(std::int32_t handle, std::int32_t report_id, GMBuffer& buffer, std::int32_t offset,
                                   std::int32_t size, GetFn fn_ptr, const char* fn)
    {
        auto d = get(handle, fn);
        if (!d) return E(HidError::InvalidHandle);
        std::int32_t rc;
        if (!check_span(buffer, offset, size, fn, rc)) return rc;
        if (report_id < 0 || report_id > 255) return fail(HidError::InvalidArgument, std::string(fn) + ": report_id must be 0-255");
        if (size < 1) return fail(HidError::InvalidArgument, std::string(fn) + ": size must be at least 1 (the report ID byte)");
        if (d->disconnected.load()) return fail(HidError::Disconnected, std::string(fn) + ": the device was disconnected");
        std::uint8_t* out = span(buffer, offset);
        out[0] = static_cast<std::uint8_t>(report_id);
        std::lock_guard<std::mutex> lk(d->io);
        std::string err;
        int r = fn_ptr(d->dev, out, static_cast<std::size_t>(size), err);
        if (r < 0) return io_failure(*d, fn, err);
        return r;
    }
}

// =====================================================================================================================
// General
// =====================================================================================================================

std::string hid_get_version()
{
    return std::string("GMHID ") + kVersion + " (hidapi " + hb::version() + ", " + hb::backend_name() + ")";
}

std::string hid_last_error()
{
    std::lock_guard<std::mutex> lk(g_err_m);
    return g_last_error;
}

bool hid_is_supported()
{
    return ensure_init();
}

void hid_shutdown()
{
    {
        std::lock_guard<std::mutex> lk(g_watch_life_m);
        stop_watcher();
    }
    std::map<std::int32_t, std::shared_ptr<Device>> all;
    {
        std::lock_guard<std::mutex> lk(g_m);
        all.swap(g_devices);
    }
    for (auto& kv : all)
    {
        Device& d = *kv.second;
        stop_reader(d);
        {
            std::lock_guard<std::mutex> lk(d.io);
            std::lock_guard<std::mutex> lk2(g_api_m);
            hb::close(d.dev);
            d.dev = nullptr;
        }
        std::lock_guard<std::mutex> lk(d.cb_m);
        d.callback = nullptr;
    }
    std::lock_guard<std::mutex> lk(g_api_m);
    hb::exit();
}

std::int32_t hid_get_open_count()
{
    std::lock_guard<std::mutex> lk(g_m);
    return static_cast<std::int32_t>(g_devices.size());
}

// =====================================================================================================================
// Finding devices
// =====================================================================================================================

std::vector<HidDeviceInfo> hid_enumerate(std::int32_t vendor_id, std::int32_t product_id)
{
    std::vector<HidDeviceInfo> out;
    if (vendor_id < 0 || vendor_id > 0xFFFF || product_id < 0 || product_id > 0xFFFF)
    {
        set_error("hid_enumerate: vendor_id / product_id must be 0-65535");
        return out;
    }
    if (!ensure_init()) return out;
    bool ok = true;
    std::string err;
    std::vector<hb::DevInfo> list;
    {
        std::lock_guard<std::mutex> lk(g_api_m);
        list = hb::enumerate(vendor_id, product_id, ok, err);
    }
    if (!ok) set_error("hid_enumerate: " + err);
    out.reserve(list.size());
    for (const auto& d : list) out.push_back(to_gm(d));
    return out;
}

std::int32_t hid_watch(const GMFunction& callback, std::int32_t interval_ms)
{
    if (!callback) return fail(HidError::InvalidArgument, "hid_watch: no callback");
    if (interval_ms == 0) interval_ms = 1000;
    if (interval_ms < 100 || interval_ms > 10000)
        return fail(HidError::InvalidArgument, "hid_watch: interval_ms must be 100-10000 (0 = 1000)");
    if (!ensure_init()) return E(HidError::Unsupported);

    std::lock_guard<std::mutex> life(g_watch_life_m);
    {
        std::lock_guard<std::mutex> lk(g_watch.m);
        if (g_watch.thread.joinable())
        {
            g_watch.callback = callback;   // already watching: replace the callback and the interval
            g_watch.interval_ms = interval_ms;
            return E(HidError::Ok);
        }
    }
    bool ok = true;
    std::string err;
    std::vector<hb::DevInfo> list;
    {
        std::lock_guard<std::mutex> lk(g_api_m);
        list = hb::enumerate(0, 0, ok, err);
    }
    KnownMap known;
    for (const auto& d : list)
        if (d.ready) known.emplace(d.path, Known{to_gm(d), d.node});
    std::lock_guard<std::mutex> lk(g_watch.m);
    g_watch.callback = callback;
    g_watch.interval_ms = interval_ms;
    g_watch.stop = false;
    g_watch.thread = std::thread(watcher_main, std::move(known));
    return E(HidError::Ok);
}

std::int32_t hid_unwatch()
{
    std::lock_guard<std::mutex> life(g_watch_life_m);
    stop_watcher();
    return E(HidError::Ok);
}

std::int32_t hid_request_access(std::int32_t vendor_id, std::int32_t product_id, std::int32_t usage_page, std::int32_t usage,
                                const GMFunction& callback)
{
    if (!callback) return fail(HidError::InvalidArgument, "hid_request_access: no callback");
    HidAccessResult r{};
    r.success = false;
    r.error = 0;
    if (!ensure_init(&r.message))
    {
        r.error = E(HidError::Unsupported);
        callback.call(r);
        return r.error;
    }
    // Desktop: nothing to ask. The result lists the matching devices and says whether one can be opened.
    bool ok = true;
    std::string err;
    std::vector<hb::DevInfo> list;
    {
        std::lock_guard<std::mutex> lk(g_api_m);
        list = hb::enumerate(0, 0, ok, err);
    }
    for (const auto& d : list)
        if (matches(d, vendor_id, product_id, usage_page, usage)) r.devices.push_back(to_gm(d));
    for (const auto& d : r.devices) r.success = r.success || d.has_access;
    if (r.devices.empty())
    {
        r.error = E(HidError::NotFound);
        r.message = "no HID device matches";
    }
    else if (!r.success)
    {
        r.error = E(HidError::AccessDenied);
        r.message = "the player may not open the device: Linux needs a udev rule (see the docs)";
    }
    callback.call(r);
    return E(HidError::Ok);
}

bool hid_has_access(std::string_view path)
{
    return ensure_init() && hb::can_access(std::string(path));
}

// =====================================================================================================================
// Opening and closing
// =====================================================================================================================

std::int32_t hid_open(std::int32_t vendor_id, std::int32_t product_id, std::string_view serial_number, const GMFunction& callback)
{
    if (!callback) return fail(HidError::InvalidArgument, "hid_open: no callback");
    if (vendor_id <= 0 || vendor_id > 0xFFFF || product_id < 0 || product_id > 0xFFFF)
        return fail(HidError::InvalidArgument, "hid_open: vendor_id must be 1-65535 and product_id 0-65535");
    if (!ensure_init()) return E(HidError::Unsupported);

    std::string serial(serial_number);
    char ids[32];
    std::snprintf(ids, sizeof ids, "%04X:%04X", static_cast<unsigned>(vendor_id), static_cast<unsigned>(product_id));
    std::string what = std::string(ids) + (serial.empty() ? "" : (" serial " + serial));

    std::string err;
    hb::Dev* dev = nullptr;
    bool present = false;
    {
        std::lock_guard<std::mutex> lk(g_api_m);
        // like hidapi's hid_open: the first match (by path, so a device with several interfaces opens the same one)
        bool ok = true;
        std::string e2;
        auto list = hb::enumerate(vendor_id, product_id, ok, e2);
        for (const auto& d : list)
        {
            if (!serial.empty() && d.serial_number != serial) continue;
            present = true;
            dev = hb::open_path(d.path, err);
            if (dev) break;
        }
        if (!ok && !dev)
        {
            present = true;   // the list failed: let hidapi try
            dev = hb::open(vendor_id, product_id, serial, err);
        }
    }
    if (!dev) return open_failure("hid_open", what, err, present);
    return finish_open(dev, callback);
}

std::int32_t hid_open_path(std::string_view path, const GMFunction& callback)
{
    if (!callback) return fail(HidError::InvalidArgument, "hid_open_path: no callback");
    if (path.empty()) return fail(HidError::InvalidArgument, "hid_open_path: empty path");
    if (!ensure_init()) return E(HidError::Unsupported);
    std::string p(path);
    std::string err;
    hb::Dev* dev = nullptr;
    {
        std::lock_guard<std::mutex> lk(g_api_m);
        dev = hb::open_path(p, err);
    }
    if (!dev) return open_failure("hid_open_path", "'" + p + "'", err, device_present(p));
    return finish_open(dev, callback);
}

std::int32_t hid_close(std::int32_t handle)
{
    std::shared_ptr<Device> d;
    {
        std::lock_guard<std::mutex> lk(g_m);
        auto it = g_devices.find(handle);
        if (it == g_devices.end()) return fail(HidError::InvalidHandle, "hid_close: invalid handle " + std::to_string(handle));
        d = it->second;
        g_devices.erase(it);
    }
    stop_reader(*d);
    {
        std::lock_guard<std::mutex> lk(d->io);
        std::lock_guard<std::mutex> lk2(g_api_m);
        hb::close(d->dev);
        d->dev = nullptr;
    }
    std::lock_guard<std::mutex> lk(d->cb_m);
    d->callback = nullptr;
    return E(HidError::Ok);
}

bool hid_is_open(std::int32_t handle)
{
    std::lock_guard<std::mutex> lk(g_m);
    auto it = g_devices.find(handle);
    return it != g_devices.end() && !it->second->disconnected.load();
}

std::optional<HidDeviceInfo> hid_get_device_info(std::int32_t handle)
{
    auto d = get(handle, "hid_get_device_info");
    if (!d) return std::nullopt;
    return d->info;
}

// =====================================================================================================================
// Reading
// =====================================================================================================================

std::int32_t hid_set_nonblocking(std::int32_t handle, bool nonblocking)
{
    auto d = get(handle, "hid_set_nonblocking");
    if (!d) return E(HidError::InvalidHandle);
    std::lock_guard<std::mutex> lk(d->io);
    std::string err;
    if (hb::set_nonblocking(d->dev, nonblocking, err) < 0) return fail(HidError::IoFailed, "hid_set_nonblocking: " + err);
    d->nonblocking = nonblocking;
    return E(HidError::Ok);
}

std::int32_t hid_read(std::int32_t handle, GMBuffer buffer, std::int32_t offset, std::int32_t size)
{
    return read_common(handle, buffer, offset, size, 0, true, "hid_read");
}

std::int32_t hid_read_timeout(std::int32_t handle, GMBuffer buffer, std::int32_t offset, std::int32_t size, std::int32_t timeout_ms)
{
    return read_common(handle, buffer, offset, size, timeout_ms, false, "hid_read_timeout");
}

std::int32_t hid_read_start(std::int32_t handle, HidReadMode read_mode, std::int32_t queue_size)
{
    const int mode = static_cast<int>(read_mode);
    auto d = get(handle, "hid_read_start");
    if (!d) return E(HidError::InvalidHandle);
    if (mode != static_cast<int>(HidReadMode::Events) && mode != static_cast<int>(HidReadMode::Queue))
        return fail(HidError::InvalidArgument, "hid_read_start: mode must be HidReadMode.Events or HidReadMode.Queue");
    if (queue_size == 0) queue_size = kDefaultQueue;
    if (queue_size < 1 || queue_size > kMaxQueue)
        return fail(HidError::InvalidArgument, "hid_read_start: queue_size must be 1-4096 (0 = 256)");
    if (d->disconnected.load()) return fail(HidError::Disconnected, "hid_read_start: the device was disconnected");
    if (!d->get_callback()) return fail(HidError::InvalidArgument, "hid_read_start: the handle has no callback");

    {
        std::lock_guard<std::mutex> lk(d->qm);
        d->queue_cap = static_cast<std::size_t>(queue_size);
        while (d->queue.size() > d->queue_cap)
        {
            d->queue.pop_front();
            d->dropped.fetch_add(1);
        }
    }
    int was = d->mode.exchange(mode);
    if (was == static_cast<int>(HidReadMode::Queue) && mode == static_cast<int>(HidReadMode::Events))
    {
        // reports still queued come out as events, in order
        std::deque<std::vector<std::uint8_t>> left;
        {
            std::lock_guard<std::mutex> lk(d->qm);
            left.swap(d->queue);
            d->notified = false;
        }
        for (auto& rep : left) deliver_report(*d, rep.data(), static_cast<int>(rep.size()));
    }
    if (d->reader.joinable() && !d->reader_alive.load()) d->reader.join();   // it ended by itself: start again
    if (!d->reader.joinable())
    {
        d->stop.store(false);
        d->reader_alive.store(true);
        d->reader = std::thread(reader_main, d);
    }
    return E(HidError::Ok);
}

std::int32_t hid_read_stop(std::int32_t handle)
{
    auto d = get(handle, "hid_read_stop");
    if (!d) return E(HidError::InvalidHandle);
    stop_reader(*d);
    return E(HidError::Ok);
}

std::int32_t hid_get_dropped_count(std::int32_t handle)
{
    auto d = get(handle, "hid_get_dropped_count");
    if (!d) return E(HidError::InvalidHandle);
    return static_cast<std::int32_t>(std::min<std::int64_t>(d->dropped.load(), 0x7FFFFFFF));
}

std::int32_t hid_set_input_buffers(std::int32_t handle, std::int32_t count)
{
    auto d = get(handle, "hid_set_input_buffers");
    if (!d) return E(HidError::InvalidHandle);
    if (count < 1 || count > 1024) return fail(HidError::InvalidArgument, "hid_set_input_buffers: count must be 1-1024");
    std::lock_guard<std::mutex> lk(d->io);
    std::string err;
    if (hb::set_input_buffers(d->dev, count, err) < 0) return fail(HidError::InvalidArgument, "hid_set_input_buffers: " + err);
    return E(HidError::Ok);
}

// =====================================================================================================================
// Writing and reports
// =====================================================================================================================

std::int32_t hid_write(std::int32_t handle, GMBuffer buffer, std::int32_t offset, std::int32_t size)
{
    return send_common(handle, buffer, offset, size, &hb::write, "hid_write");
}

std::int32_t hid_send_output_report(std::int32_t handle, GMBuffer buffer, std::int32_t offset, std::int32_t size)
{
    return send_common(handle, buffer, offset, size, &hb::send_output_report, "hid_send_output_report");
}

std::int32_t hid_send_feature_report(std::int32_t handle, GMBuffer buffer, std::int32_t offset, std::int32_t size)
{
    return send_common(handle, buffer, offset, size, &hb::send_feature_report, "hid_send_feature_report");
}

std::int32_t hid_get_feature_report(std::int32_t handle, std::int32_t report_id, GMBuffer buffer, std::int32_t offset, std::int32_t size)
{
    return get_report_common(handle, report_id, buffer, offset, size, &hb::get_feature_report, "hid_get_feature_report");
}

std::int32_t hid_get_input_report(std::int32_t handle, std::int32_t report_id, GMBuffer buffer, std::int32_t offset, std::int32_t size)
{
    return get_report_common(handle, report_id, buffer, offset, size, &hb::get_input_report, "hid_get_input_report");
}

std::int32_t hid_request_feature_report(std::int32_t handle, std::int32_t report_id, std::int32_t max_size)
{
    auto d = get(handle, "hid_request_feature_report");
    if (!d) return E(HidError::InvalidHandle);
    if (report_id < 0 || report_id > 255)
        return fail(HidError::InvalidArgument, "hid_request_feature_report: report_id must be 0-255");
    if (max_size == 0) max_size = static_cast<std::int32_t>(kMaxReport);
    if (max_size < 1 || max_size > 65536)
        return fail(HidError::InvalidArgument, "hid_request_feature_report: max_size must be 1-65536 (0 = 4096)");
    if (!d->get_callback()) return fail(HidError::InvalidArgument, "hid_request_feature_report: the handle has no callback");
    if (d->disconnected.load()) return fail(HidError::Disconnected, "hid_request_feature_report: the device was disconnected");

    // Desktop: the transfer is short and synchronous; the result still comes as an event, as on HTML5
    std::vector<std::uint8_t> buf(static_cast<std::size_t>(max_size));
    buf[0] = static_cast<std::uint8_t>(report_id);
    std::string err;
    int r;
    {
        std::lock_guard<std::mutex> lk(d->io);
        r = hb::get_feature_report(d->dev, buf.data(), buf.size(), err);
    }
    HidEvent e = make_event(HidEventType::FeatureReport, handle);
    e.report_id = report_id;
    if (r < 0)
    {
        e.error = io_failure(*d, "hid_request_feature_report", err);
        e.message = hid_last_error();
    }
    else
    {
        e.size = r;
        e.data.assign(buf.begin(), buf.begin() + r);
    }
    d->post(e);
    return E(HidError::Ok);
}

std::int32_t hid_get_report_descriptor(std::int32_t handle, GMBuffer buffer, std::int32_t offset, std::int32_t size)
{
    auto d = get(handle, "hid_get_report_descriptor");
    if (!d) return E(HidError::InvalidHandle);
    std::int32_t rc;
    if (!check_span(buffer, offset, size, "hid_get_report_descriptor", rc)) return rc;
    if (d->disconnected.load()) return fail(HidError::Disconnected, "hid_get_report_descriptor: the device was disconnected");
    std::vector<std::uint8_t> tmp(kMaxReport);
    std::string err;
    int r;
    {
        std::lock_guard<std::mutex> lk(d->io);
        r = hb::get_report_descriptor(d->dev, tmp.data(), tmp.size(), err);
    }
    if (r < 0) return io_failure(*d, "hid_get_report_descriptor", err);
    if (r > size)
        return fail(HidError::BufferTooSmall, "hid_get_report_descriptor: the descriptor is " + std::to_string(r) +
                                                  " bytes, size is " + std::to_string(size));
    std::memcpy(span(buffer, offset), tmp.data(), static_cast<std::size_t>(r));
    return r;
}

std::string hid_get_indexed_string(std::int32_t handle, std::int32_t index)
{
    auto d = get(handle, "hid_get_indexed_string");
    if (!d) return {};
    if (index < 0 || index > 255)
    {
        set_error("hid_get_indexed_string: index must be 0-255");
        return {};
    }
    std::lock_guard<std::mutex> lk(d->io);
    std::string out, err;
    if (!hb::get_indexed_string(d->dev, index, out, err))
    {
        set_error("hid_get_indexed_string: " + err);
        return {};
    }
    return out;
}
