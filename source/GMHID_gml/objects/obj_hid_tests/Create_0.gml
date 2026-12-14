/// Autotest: checks GMHID without special hardware: version, enumeration, hot-plug watcher, access requests and every
/// error path (bad arguments, bad handles, devices that are not there). When some HID interface on the machine can be
/// opened (a gamepad, a vendor collection...) it also checks open / info / descriptor / reads / background reading /
/// close on it, without writing anything to it. Results go to the screen, to the debug output ("GMHID: ..." lines)
/// and to gmhid_autotest_log.txt in the save folder. The Autotest configuration runs it at start-up, then ends the
/// game on desktop.
#macro HID_LOG_FILE "gmhid_autotest_log.txt"

passed = 0; failed = 0; skipped = 0;
lines = [];
done = false;
step_index = 0;
step_frames = 0;
step_state = {};
started_at = current_time;
platform = hid_demo_platform();
desktop = (platform == "Windows" || platform == "macOS" || platform == "Linux");
buf = buffer_create(4096, buffer_fixed, 1);
small = buffer_create(8, buffer_fixed, 1);

if (file_exists(HID_LOG_FILE)) file_delete(HID_LOG_FILE);

log = function(_s)
{
    show_debug_message("GMHID: " + _s);
    array_push(lines, _s);
    if (array_length(lines) > 400) array_delete(lines, 0, 1);
    var _f = file_text_open_append(HID_LOG_FILE);
    if (_f >= 0) { file_text_write_string(_f, _s); file_text_writeln(_f); file_text_close(_f); }
};
check = function(_ok, _what)
{
    if (_ok) passed++; else failed++;
    log((_ok ? "PASS " : "FAIL ") + _what + (_ok ? "" : "   [last error: " + string(hid_last_error()) + "]"));
    return _ok;
};
expect = function(_got, _want, _what)
{
    return check(_got == _want, _what + " -> " + hid_demo_error_name(_got) + (_got == _want ? "" : " (expected " + hid_demo_error_name(_want) + ")"));
};
skip = function(_what) { skipped++; log("SKIP " + _what); };

// What the callbacks got
cb = { access: [], watch: [], events: [], extra: [] };
on_access = method({ cb: cb }, function(_r) { array_push(cb.access, _r); });
on_watch = method({ cb: cb }, function(_e) { array_push(cb.watch, _e); });
on_event = method({ cb: cb }, function(_e) { array_push(cb.events, _e); });
on_extra = method({ cb: cb }, function(_e) { array_push(cb.extra, _e); });

device = undefined;   // an interface that opened (hardware checks)
readable = true;      // false: only an interface the system keeps for itself opened (reads give AccessDenied)
handle = -1;
devices = [];

steps = [];

// 1. library
array_push(steps, function()
{
    log("platform " + platform + ", os_type " + string(os_type) + ", browser " + string(os_browser));
    var _v = hid_get_version();
    if (!check(is_string(_v), "hid_get_version returns a string")) { log("the extension is not loaded here: stopping"); steps = []; return true; }
    log("version: " + _v);
    check(string_pos("GMHID 1.0.0", _v) == 1, "version starts with GMHID 1.0.0");
    var _sup = hid_is_supported();
    check(is_bool(_sup) || is_numeric(_sup), "hid_is_supported returns a bool");
    if (desktop) check(_sup == true, "hid_is_supported is true on desktop");
    log("supported: " + string(_sup));
    check(is_string(hid_last_error()), "hid_last_error returns a string");
    check(hid_get_open_count() == 0, "no handle open at start");
    return true;
});

// 2. enumeration
array_push(steps, function()
{
    devices = hid_enumerate(0, 0);
    if (!check(is_array(devices), "hid_enumerate(0, 0) returns an array")) { devices = []; return true; }
    log("devices: " + string(array_length(devices)));
    var _ok = true;
    for (var _i = 0; _i < array_length(devices); _i++)
    {
        var _d = devices[_i];
        log("  " + hid_demo_device_label(_d) + "  path=" + _d.path);
        if (!is_string(_d.path) || !is_numeric(_d.vendor_id) || !is_numeric(_d.product_id) || !is_string(_d.product)
            || !is_string(_d.manufacturer) || !is_string(_d.serial_number) || !is_numeric(_d.usage_page)
            || !is_numeric(_d.usage) || !is_numeric(_d.interface_number) || !is_numeric(_d.release_number)
            || !is_numeric(_d.bus_type) || !(is_bool(_d.has_access) || is_numeric(_d.has_access)))
            _ok = false;
        if (_d.vendor_id < 0 || _d.vendor_id > 0xFFFF || _d.product_id < 0 || _d.product_id > 0xFFFF) _ok = false;
        if (desktop && (_d.path == "" || (platform != "Linux" && !_d.has_access))) _ok = false;
    }
    check(_ok, "every HidDeviceInfo has every field with the right type and range");
    if (desktop && array_length(devices) == 0) skip("this machine shows no HID device (enumeration fields not checked)");

    // filters
    var _none = hid_enumerate(0x0001, 0x0001);
    check(is_array(_none) && array_length(_none) == 0, "hid_enumerate(0x0001, 0x0001) is empty");
    var _vid = 0;
    for (var _j = 0; _j < array_length(devices) && _vid == 0; _j++) _vid = devices[_j].vendor_id;   // 0 would mean "any"
    if (_vid != 0)
    {
        var _f = hid_enumerate(_vid, 0);
        var _all = is_array(_f) && array_length(_f) > 0;
        for (var _k = 0; _all && _k < array_length(_f); _k++) if (_f[_k].vendor_id != _vid) _all = false;
        check(_all, "hid_enumerate(vendor 0x" + hid_demo_hex(_vid, 4) + ", 0) only lists that vendor");
    }
    var _bad = hid_enumerate(-1, 70000);
    check(is_array(_bad) && array_length(_bad) == 0, "hid_enumerate(-1, 70000) is empty");
    check(string_length(hid_last_error()) > 0, "... and sets hid_last_error");
    return true;
});

// 3. error paths: opening
array_push(steps, function()
{
    expect(hid_open(0, 0x1234, "", on_extra), HidError.InvalidArgument, "hid_open(vendor 0)");
    expect(hid_open(70000, 1, "", on_extra), HidError.InvalidArgument, "hid_open(vendor 70000)");
    expect(hid_open(0x0001, 0x0001, "", on_extra), HidError.NotFound, "hid_open(0x0001, 0x0001) (no such device)");
    expect(hid_open(0x0001, 0x0001, "SERIAL", on_extra), HidError.NotFound, "hid_open(0x0001, 0x0001, serial)");
    expect(hid_open_path("", on_extra), HidError.InvalidArgument, "hid_open_path(\"\")");
    var _r = hid_open_path("gmhid-no-such-device-path", on_extra);
    check(_r == HidError.NotFound || _r == HidError.OpenFailed, "hid_open_path(no such path) -> " + hid_demo_error_name(_r));
    check(hid_get_open_count() == 0, "failed opens leave no handle");
    return true;
});

// 4. error paths: bad handles
array_push(steps, function()
{
    var _h = 987654;
    expect(hid_close(_h), HidError.InvalidHandle, "hid_close(bad handle)");
    check(hid_is_open(_h) == false, "hid_is_open(bad handle) is false");
    check(is_undefined(hid_get_device_info(_h)), "hid_get_device_info(bad handle) is undefined");
    expect(hid_set_nonblocking(_h, true), HidError.InvalidHandle, "hid_set_nonblocking(bad handle)");
    expect(hid_read(_h, buf, 0, 64), HidError.InvalidHandle, "hid_read(bad handle)");
    expect(hid_read_timeout(_h, buf, 0, 64, 10), HidError.InvalidHandle, "hid_read_timeout(bad handle)");
    expect(hid_read_start(_h, HidReadMode.Events, 0), HidError.InvalidHandle, "hid_read_start(bad handle)");
    expect(hid_read_stop(_h), HidError.InvalidHandle, "hid_read_stop(bad handle)");
    expect(hid_get_dropped_count(_h), HidError.InvalidHandle, "hid_get_dropped_count(bad handle)");
    expect(hid_set_input_buffers(_h, 64), HidError.InvalidHandle, "hid_set_input_buffers(bad handle)");
    buffer_poke(buf, 0, buffer_u8, 0);
    expect(hid_write(_h, buf, 0, 8), HidError.InvalidHandle, "hid_write(bad handle)");
    expect(hid_send_output_report(_h, buf, 0, 8), HidError.InvalidHandle, "hid_send_output_report(bad handle)");
    expect(hid_send_feature_report(_h, buf, 0, 8), HidError.InvalidHandle, "hid_send_feature_report(bad handle)");
    expect(hid_get_feature_report(_h, 1, buf, 0, 64), HidError.InvalidHandle, "hid_get_feature_report(bad handle)");
    expect(hid_get_input_report(_h, 1, buf, 0, 64), HidError.InvalidHandle, "hid_get_input_report(bad handle)");
    expect(hid_request_feature_report(_h, 1, 64), HidError.InvalidHandle, "hid_request_feature_report(bad handle)");
    expect(hid_get_report_descriptor(_h, buf, 0, 4096), HidError.InvalidHandle, "hid_get_report_descriptor(bad handle)");
    check(hid_get_indexed_string(_h, 1) == "", "hid_get_indexed_string(bad handle) is \"\"");
    check(string_pos("invalid handle", hid_last_error()) > 0 || string_pos("handle", hid_last_error()) > 0, "hid_last_error names the bad handle");
    expect(hid_close(0), HidError.InvalidHandle, "hid_close(0)");
    expect(hid_close(-5), HidError.InvalidHandle, "hid_close(-5)");
    return true;
});

// 5. hot-plug watcher
array_push(steps, function()
{
    expect(hid_watch(on_watch, 50), HidError.InvalidArgument, "hid_watch(interval 50)");
    expect(hid_watch(on_watch, 20000), HidError.InvalidArgument, "hid_watch(interval 20000)");
    expect(hid_watch(on_watch, 0), HidError.Ok, "hid_watch(interval 0 = 1000)");
    expect(hid_watch(on_watch, 200), HidError.Ok, "hid_watch again (replaces callback and interval)");
    return true;
});
array_push(steps, function()
{
    // the devices already there are not reported: nothing should arrive while nothing is plugged in
    if (step_frames < 45) return false;
    check(array_length(cb.watch) == 0, "hid_watch reports no event when nothing changes (" + string(array_length(cb.watch)) + " came)");
    for (var _i = 0; _i < array_length(cb.watch); _i++) log("  watch event " + string(cb.watch[_i].type) + " " + hid_demo_device_label(cb.watch[_i].device));
    expect(hid_unwatch(), HidError.Ok, "hid_unwatch");
    expect(hid_unwatch(), HidError.Ok, "hid_unwatch twice");
    return true;
});

// 6. access requests (each call gets exactly one callback, whatever it returns)
array_push(steps, function()
{
    if (step_frames == 0)
    {
        if (platform == "HTML5")
        {
            // no click: the browser refuses to show its chooser, and the callback must still come once
            var _r = hid_request_access(0x0001, 0x0001, 0, 0, on_access);
            check(_r == HidError.Ok || _r < 0, "hid_request_access without a click returns " + hid_demo_error_name(_r));
        }
        else
        {
            var _r1 = hid_request_access(0x0001, 0x0001, 0, 0, on_access);
            var _r2 = hid_request_access(0, 0, 0, 0, on_access);
            if (desktop)
            {
                expect(_r1, HidError.Ok, "hid_request_access(0x0001, 0x0001)");
                expect(_r2, HidError.Ok, "hid_request_access(any) right after");
            }
            else
            {
                // Android: the second call is Busy while the first still waits for the player
                check(_r1 == HidError.Ok, "hid_request_access(0x0001, 0x0001) -> " + hid_demo_error_name(_r1));
                check(_r2 == HidError.Ok || _r2 == HidError.Busy, "hid_request_access(any) right after -> " + hid_demo_error_name(_r2));
            }
        }
        return false;
    }
    if (step_frames < 30) return false;
    var _want = (platform == "HTML5") ? 1 : 2;   // every call gets its callback, also a Busy one
    check(array_length(cb.access) == _want, "access callbacks: " + string(array_length(cb.access)) + " (expected " + string(_want) + ")");
    if (array_length(cb.access) > 0)
    {
        var _a = cb.access[0];
        check(is_array(_a.devices) && is_string(_a.message) && is_numeric(_a.error), "HidAccessResult has its fields");
        if (desktop) check(_a.success == false && _a.error == HidError.NotFound, "no device 0x0001:0x0001 -> success false, NotFound");
        if (platform == "HTML5") check(_a.success == false && _a.error != HidError.Ok, "browser without a click: success false (" + hid_demo_error_name(_a.error) + ": " + _a.message + ")");
        log("  access[0]: success " + string(_a.success) + ", " + hid_demo_error_name(_a.error) + " " + _a.message);
    }
    if (desktop && array_length(cb.access) > 1)
    {
        var _b = cb.access[1];
        var _usable = false;   // Linux: the list can hold devices the player may not open (no udev rule)
        for (var _u = 0; _u < array_length(devices); _u++) if (devices[_u].has_access) _usable = true;
        check((_b.success == _usable) && array_length(_b.devices) == array_length(devices),
              "hid_request_access(any) lists every device (" + string(array_length(_b.devices)) + ")");
    }
    if (desktop && platform != "Linux") check(hid_has_access("anything") == true, "hid_has_access is true on Windows and macOS");
    else check(hid_has_access("gmhid-no-such-device-path") == false, "hid_has_access(unknown path) is false");
    return true;
});

// 7. hardware checks on the first interface that opens (read only: nothing is written to it)
array_push(steps, function()
{
    // prefer an interface that can be read: Windows opens keyboards, mice, touchpads and pens without read access
    var _fallback = undefined;
    for (var _i = 0; _i < array_length(devices); _i++)
    {
        var _d = devices[_i];
        if (!_d.has_access) continue;
        var _h = hid_open_path(_d.path, on_extra);   // a probe: the checked handle is opened again below
        if (!is_numeric(_h) || _h <= 0)
        {
            log("  could not open " + hid_demo_device_label(_d) + ": " + hid_demo_error_name(_h) + " (" + hid_last_error() + ")");
            check(_h == HidError.AccessDenied || _h == HidError.OpenFailed || _h == HidError.NotFound,
                  "an open failure gives a clear error: " + hid_demo_error_name(_h));
            continue;
        }
        var _r = hid_read(_h, buf, 0, 64);
        hid_close(_h);
        if (_r >= 0) { device = _d; break; }
        log("  " + hid_demo_device_label(_d) + " opens but can't be read: " + hid_demo_error_name(_r));
        if (is_undefined(_fallback)) _fallback = _d;
    }
    if (is_undefined(device) && !is_undefined(_fallback)) { device = _fallback; readable = false; }
    if (!is_undefined(device)) handle = hid_open_path(device.path, on_event);
    if (handle <= 0) { skip("no HID interface on this machine could be opened: hardware checks skipped"); return true; }
    log("opened " + hid_demo_device_label(device) + " as handle " + string(handle));
    check(hid_get_open_count() == 1, "hid_get_open_count is 1");
    check(hid_is_open(handle), "hid_is_open");
    var _info = hid_get_device_info(handle);
    check(is_struct(_info) && _info.vendor_id == device.vendor_id && _info.product_id == device.product_id,
          "hid_get_device_info matches the enumerated ids");
    expect(hid_set_nonblocking(handle, true), HidError.Ok, "hid_set_nonblocking(true)");
    var _n = hid_read(handle, buf, 0, 64);
    if (readable) check(is_numeric(_n) && _n >= 0, "hid_read (non-blocking) -> " + string(_n));
    else expect(_n, HidError.AccessDenied, "hid_read on an interface the system keeps");
    var _t0 = current_time;
    _n = hid_read_timeout(handle, buf, 0, 64, 50);
    if (readable) check(is_numeric(_n) && _n >= 0 && current_time - _t0 < 1500, "hid_read_timeout(50 ms) -> " + string(_n) + " in " + string(current_time - _t0) + " ms");
    else expect(_n, HidError.AccessDenied, "hid_read_timeout on an interface the system keeps");
    // span checks
    expect(hid_read(handle, small, 4, 8), HidError.InvalidArgument, "hid_read past the end of the buffer");
    expect(hid_read(handle, small, -1, 4), HidError.InvalidArgument, "hid_read(offset -1)");
    expect(hid_read(handle, small, 0, 0), HidError.InvalidArgument, "hid_read(size 0)");
    expect(hid_read_timeout(handle, buf, 0, 64, -2), HidError.InvalidArgument, "hid_read_timeout(-2)");
    expect(hid_write(handle, small, 0, 0), HidError.InvalidArgument, "hid_write(size 0)");
    expect(hid_write(handle, small, 6, 4), HidError.InvalidArgument, "hid_write past the end of the buffer");
    expect(hid_get_feature_report(handle, 300, buf, 0, 64), HidError.InvalidArgument, "hid_get_feature_report(report 300)");
    expect(hid_request_feature_report(handle, -1, 64), HidError.InvalidArgument, "hid_request_feature_report(report -1)");
    expect(hid_set_input_buffers(handle, 0), HidError.InvalidArgument, "hid_set_input_buffers(0)");
    expect(hid_read_start(handle, 7, 0), HidError.InvalidArgument, "hid_read_start(mode 7)");
    expect(hid_read_start(handle, HidReadMode.Queue, 5000), HidError.InvalidArgument, "hid_read_start(queue 5000)");
    // descriptor
    var _dl = hid_get_report_descriptor(handle, buf, 0, 4096);
    if (_dl > 0) { check(true, "hid_get_report_descriptor -> " + string(_dl) + " bytes"); log("  descriptor: " + hid_demo_hex_bytes(hid_demo_buffer_bytes(buf, 0, _dl), 24)); }
    else if (platform == "HTML5") check(_dl == HidError.Unsupported, "hid_get_report_descriptor on HTML5 -> Unsupported");
    else check(false, "hid_get_report_descriptor -> " + hid_demo_error_name(_dl));
    if (_dl > 1) expect(hid_get_report_descriptor(handle, small, 0, 1), HidError.BufferTooSmall, "hid_get_report_descriptor into 1 byte");
    var _s = hid_get_indexed_string(handle, 1);
    check(is_string(_s), "hid_get_indexed_string(1) -> \"" + string(_s) + "\"");
    return true;
});
array_push(steps, function()
{
    if (handle <= 0) return true;
    if (step_frames == 0)
    {
        expect(hid_read_start(handle, HidReadMode.Events, 0), HidError.Ok, "hid_read_start(Events)");
        expect(hid_read(handle, buf, 0, 64), HidError.Busy, "hid_read while Events mode runs");
        return false;
    }
    if (step_frames == 20)
    {
        expect(hid_read_start(handle, HidReadMode.Queue, 16), HidError.Ok, "hid_read_start(Queue) switches mode");
        var _n = hid_read(handle, buf, 0, 64);
        check(is_numeric(_n) && _n >= 0, "hid_read in Queue mode -> " + string(_n));
        return false;
    }
    if (step_frames < 40) return false;
    check(hid_get_dropped_count(handle) >= 0, "hid_get_dropped_count -> " + string(hid_get_dropped_count(handle)));
    expect(hid_read_stop(handle), HidError.Ok, "hid_read_stop");
    expect(hid_read_stop(handle), HidError.Ok, "hid_read_stop twice");
    var _n2 = hid_read(handle, buf, 0, 64);
    if (readable) check(is_numeric(_n2) && _n2 >= 0, "hid_read after hid_read_stop -> " + string(_n2));
    else expect(_n2, HidError.AccessDenied, "hid_read after hid_read_stop");
    var _denied = 0, _closed = 0;
    for (var _k = 0; _k < array_length(cb.events); _k++)
    {
        if (cb.events[_k].type == HidEventType.Error && cb.events[_k].error == HidError.AccessDenied) _denied++;
        if (cb.events[_k].type == HidEventType.Closed) _closed++;
    }
    if (!readable) check(_denied >= 1 && _denied <= 2 && _closed == 0, "background reading of an unreadable interface: one AccessDenied Error per start, no Closed (" + string(_denied) + ", " + string(_closed) + ")");
    else check(_closed == 0, "no Closed event while the device stays plugged in");
    var _inputs = 0;
    for (var _i = 0; _i < array_length(cb.events); _i++) if (cb.events[_i].type == HidEventType.Input) _inputs++;
    log("  input events while reading: " + string(_inputs) + " (0 is fine when nobody touches the device)");
    return true;
});
array_push(steps, function()
{
    if (handle <= 0) return true;
    // the Opened event came, with the device; nothing came for other handles
    var _opened = 0, _other = 0;
    for (var _i = 0; _i < array_length(cb.events); _i++)
    {
        var _e = cb.events[_i];
        if (_e.handle != handle) _other++;
        if (_e.type == HidEventType.Opened) { _opened++; check(is_struct(_e.device) && _e.device.vendor_id == device.vendor_id, "Opened event carries the device"); }
    }
    check(_opened == 1, "exactly one Opened event (" + string(_opened) + ")");
    check(_other == 0, "every event names this handle");
    expect(hid_close(handle), HidError.Ok, "hid_close");
    expect(hid_close(handle), HidError.InvalidHandle, "hid_close twice");
    expect(hid_read(handle, buf, 0, 64), HidError.InvalidHandle, "hid_read after close");
    check(hid_get_open_count() == 0, "no handle open after close");
    // open / close a few times: no leak, handles never reused
    var _last = handle, _ok = true;
    for (var _k = 0; _k < 5; _k++)
    {
        var _h = hid_open_path(device.path, on_extra);
        if (!is_numeric(_h) || _h <= _last) { _ok = false; break; }
        _last = _h;
        if (hid_close(_h) != HidError.Ok) _ok = false;
    }
    check(_ok && hid_get_open_count() == 0, "open / close 5 times: new handles each time, none left open");
    return true;
});

// 7b. the virtual device of tools/linux/virtual_hid.py, when it is there: exact reports, writes, feature reports, unplugging
vd = { list: [], h: -1, ev: [], watch: [], reopened: undefined, sent: false, t: 0, last: 0 };
vd_on_event = method(vd, function(_e) { array_push(ev, _e); });
vd_on_watch = method({ vd: vd, on_event: vd_on_event }, function(_e)
{
    if (!is_struct(_e.device) || _e.device.vendor_id != 0xF055) return;
    array_push(vd.watch, { added: _e.type == HidEventType.DeviceAdded, has_access: _e.device.has_access });
    // a game opens the device the moment it is told about it
    if (_e.type == HidEventType.DeviceAdded) vd.reopened = hid_open_path(_e.device.path, on_event);
});
vd_count = function(_type, _error)
{
    var _n = 0;
    for (var _i = 0; _i < array_length(vd.ev); _i++) if (vd.ev[_i].type == _type && vd.ev[_i].error == _error) _n++;
    return _n;
};
vd_input = function(_id)   // the first Input event with this report id, or undefined
{
    for (var _i = 0; _i < array_length(vd.ev); _i++)
        if (vd.ev[_i].type == HidEventType.Input && vd.ev[_i].report_id == _id) return vd.ev[_i];
    return undefined;
};
vd_fill = function(_bytes)   // writes a 9-byte report into buf
{
    buffer_fill(buf, 0, buffer_u8, 0, 9);
    for (var _i = 0; _i < array_length(_bytes); _i++) buffer_poke(buf, _i, buffer_u8, _bytes[_i]);
};
vd_watch_is = function(_removed, _added)
{
    var _r = 0, _a = 0;
    for (var _i = 0; _i < array_length(vd.watch); _i++) if (vd.watch[_i].added) _a++; else _r++;
    return _r == _removed && _a == _added;
};

array_push(steps, function()   // identity, open by serial, plain reads
{
    vd.list = hid_enumerate(0xF055, 0x4831);
    if (array_length(vd.list) == 0) { log("no virtual device (tools/linux/virtual_hid.py): its checks are left out"); return true; }
    var _d = vd.list[0];
    log("virtual device: bus " + string(_d.bus_type) + ", access " + string(_d.has_access));
    check(array_length(vd.list) == 2 && vd.list[1].usage == 2 && vd.list[1].path == _d.path, "virtual: two top-level collections, one path");
    check(_d.product == "GMHID Virtual Device" && _d.serial_number == "GMHID-0001"
          && _d.usage_page == 0xFF00 && _d.usage == 1, "virtual: name, serial and usage");
    expect(hid_open(0xF055, 0x4831, "WRONG", vd_on_event), HidError.NotFound, "virtual: hid_open with another serial");
    vd.h = hid_open(0xF055, 0x4831, "GMHID-0001", vd_on_event);
    if (!_d.has_access)
    {
        expect(vd.h, HidError.AccessDenied, "virtual: has_access false, and hid_open");
        check(hid_has_access(_d.path) == false, "virtual: hid_has_access is false");
        vd.list = [];
        return true;
    }
    if (!check(vd.h > 0, "virtual: hid_open by serial -> " + string(vd.h))) { vd.list = []; return true; }
    check(hid_has_access(_d.path) == true, "virtual: hid_has_access is true");
    hid_set_nonblocking(vd.h, false);
    var _n = hid_read(vd.h, buf, 0, 64);
    check(_n == 9 && buffer_peek(buf, 0, buffer_u8) == 1 && buffer_peek(buf, 2, buffer_u8) == 0xA5 && buffer_peek(buf, 3, buffer_u8) == 0x5A,
          "virtual: a blocking hid_read gives the exact report (" + string(_n) + " bytes)");
    hid_set_nonblocking(vd.h, true);
    buffer_poke(buf, 104, buffer_u8, 77);
    _n = hid_read_timeout(vd.h, buf, 100, 4, 500);
    check(_n == 4 && buffer_peek(buf, 102, buffer_u8) == 0xA5 && buffer_peek(buf, 104, buffer_u8) == 77, "virtual: a report is cut to size at the offset");
    hid_watch(vd_on_watch, 100);
    return true;
});
array_push(steps, function()   // Events mode: every report, in order; then Queue mode with a burst
{
    if (array_length(vd.list) == 0) return true;
    if (step_frames == 0)
    {
        for (var _k = 0; _k < 100 && hid_read(vd.h, buf, 0, 64) > 0; _k++) { }
        vd.ev = [];
        vd.t = current_time;
        hid_read_start(vd.h, HidReadMode.Events, 0);
        return false;
    }
    if (!vd.sent)
    {
        if (current_time - vd.t < 1000) return false;
        var _n = 0, _order = true, _last = -1;
        for (var _i = 0; _i < array_length(vd.ev); _i++)
        {
            var _e = vd.ev[_i];
            if (_e.type != HidEventType.Input) continue;
            if (_e.report_id != 1 || _e.size != 9 || array_length(_e.data) != 9 || (_last >= 0 && _e.data[1] != ((_last + 1) & 255))) _order = false;
            _last = _e.data[1];
            _n++;
        }
        check(_n > 30 && _order, "virtual: Events mode gives every report in order (" + string(_n) + " in 1 s)");
        hid_read_start(vd.h, HidReadMode.Queue, 16);
        vd_fill([2, 3, 4]);
        expect(hid_write(vd.h, buf, 0, 9), 9, "virtual: hid_write");
        vd.ev = [];
        vd.sent = true;
        vd.t = current_time;
        return false;
    }
    if (current_time - vd.t < 400) return false;
    var _got = 0;
    for (var _j = 0; _j < 40 && hid_read(vd.h, buf, 0, 64) == 9; _j++) _got++;
    check(_got >= 16 && _got <= 18 && hid_get_dropped_count(vd.h) >= 48, "virtual: a queue of 16 keeps the newest (" + string(_got) + " read, "
          + string(hid_get_dropped_count(vd.h)) + " dropped)");
    vd.sent = false;
    return true;
});
array_push(steps, function()   // output and feature reports
{
    if (array_length(vd.list) == 0) return true;
    if (step_frames == 0)
    {
        hid_read_start(vd.h, HidReadMode.Events, 0);
        vd.ev = [];
        vd_fill([2, 1, 11, 22, 33, 44, 55, 66, 77]);
        expect(hid_write(vd.h, buf, 0, 9), 9, "virtual: hid_write (echo)");
        vd.t = current_time;
        return false;
    }
    var _e = vd_input(3);
    if (is_undefined(_e) && current_time - vd.t < 2000) return false;
    if (!vd.sent)
    {
        check(is_struct(_e) && _e.data[1] == 1 && _e.data[3] == 11 && _e.data[8] == 66, "virtual: the device got hid_write's bytes on the interrupt pipe");
        vd.ev = [];
        vd_fill([2, 1, 99]);
        expect(hid_send_output_report(vd.h, buf, 0, 9), 9, "virtual: hid_send_output_report");
        vd.sent = true;
        vd.t = current_time;
        return false;
    }
    // the kernel sends it on the interrupt pipe when the device has one, else as SET_REPORT
    check(is_struct(_e) && _e.data[3] == 99, "virtual: the device got hid_send_output_report's bytes");
    vd_fill([4, 1, 2, 3, 4, 5, 6, 7, 250]);
    expect(hid_send_feature_report(vd.h, buf, 0, 9), 9, "virtual: hid_send_feature_report");
    var _n = hid_get_feature_report(vd.h, 4, buf, 32, 64);
    check(_n == 9 && buffer_peek(buf, 32, buffer_u8) == 4 && buffer_peek(buf, 33, buffer_u8) == 1 && buffer_peek(buf, 40, buffer_u8) == 250,
          "virtual: hid_get_feature_report reads it back (" + string(_n) + ")");
    expect(hid_get_feature_report(vd.h, 9, buf, 0, 64), HidError.IoFailed, "virtual: a feature report the device refuses");
    check(hid_is_open(vd.h), "virtual: ... and the handle stays open");
    _n = hid_get_input_report(vd.h, 1, buf, 0, 64);
    check(_n == 9 && buffer_peek(buf, 1, buffer_u8) == 0xEE, "virtual: hid_get_input_report (" + string(_n) + ")");
    vd.ev = [];
    expect(hid_request_feature_report(vd.h, 4, 64), HidError.Ok, "virtual: hid_request_feature_report");
    vd.sent = false;
    return true;
});
array_push(steps, function()   // unplugged for half a second, with Events mode running
{
    if (array_length(vd.list) == 0) return true;
    if (step_frames < 5) return false;
    if (step_frames == 5)
    {
        var _f = undefined;
        for (var _i = 0; _i < array_length(vd.ev); _i++) if (vd.ev[_i].type == HidEventType.FeatureReport) _f = vd.ev[_i];
        check(is_struct(_f) && _f.size == 9 && _f.report_id == 4 && _f.data[8] == 250, "virtual: the FeatureReport event has the report");
        vd.ev = []; vd.watch = []; vd.reopened = undefined;
        vd_fill([2, 2, 50]);
        hid_write(vd.h, buf, 0, 9);
        vd.t = current_time;
        return false;
    }
    if (current_time - vd.t < 2000) return false;
    check(vd_count(HidEventType.Closed, HidError.Disconnected) == 1 && vd_count(HidEventType.Closed, HidError.IoFailed) == 0
          && vd_count(HidEventType.Error, HidError.IoFailed) == 0, "virtual: unplugged while reading: one Closed event (Disconnected), no Error");
    check(!hid_is_open(vd.h), "virtual: hid_is_open is false");
    expect(hid_write(vd.h, buf, 0, 9), HidError.Disconnected, "virtual: hid_write afterwards");
    check(vd_watch_is(1, 1), "virtual: one DeviceRemoved and one DeviceAdded");
    check(is_numeric(vd.reopened) && vd.reopened > 0, "virtual: hid_open_path inside DeviceAdded -> " + string(vd.reopened));
    expect(hid_close(vd.h), HidError.Ok, "virtual: hid_close of the unplugged handle");
    vd.h = vd.reopened ?? -1;
    return true;
});
array_push(steps, function()   // gone and back at once (Linux gives it the same /dev/hidrawN), with plain hid_read
{
    if (array_length(vd.list) == 0 || vd.h <= 0) return true;
    if (step_frames == 0)
    {
        vd.ev = []; vd.watch = []; vd.reopened = undefined;
        vd_fill([2, 2, 0]);
        hid_write(vd.h, buf, 0, 9);
        vd.t = current_time;
        vd.last = 0;
    }
    if (vd.last >= 0) vd.last = hid_read(vd.h, buf, 0, 64);
    if (current_time - vd.t < 1500) return false;
    expect(vd.last, HidError.Disconnected, "virtual: quick replug: hid_read on the old handle");
    check(vd_count(HidEventType.Closed, HidError.Disconnected) == 1, "virtual: quick replug: one Closed event (Disconnected)");
    check(vd_watch_is(1, 1), "virtual: quick replug: one DeviceRemoved and one DeviceAdded (" + string(array_length(vd.watch)) + " events)");
    check(is_numeric(vd.reopened) && vd.reopened > 0, "virtual: quick replug: reopened -> " + string(vd.reopened));
    hid_close(vd.h);
    vd.h = vd.reopened ?? -1;
    return true;
});
array_push(steps, function()   // the same with Events mode running: Disconnected, not IoFailed
{
    if (array_length(vd.list) == 0 || vd.h <= 0) return true;
    if (step_frames == 0)
    {
        hid_unwatch();
        vd.ev = [];
        hid_read_start(vd.h, HidReadMode.Events, 0);
        vd_fill([2, 2, 0]);
        hid_write(vd.h, buf, 0, 9);
        vd.t = current_time;
        return false;
    }
    if (current_time - vd.t < 1800) return false;
    check(vd_count(HidEventType.Closed, HidError.Disconnected) == 1 && vd_count(HidEventType.Closed, HidError.IoFailed) == 0
          && vd_count(HidEventType.Error, HidError.IoFailed) == 0, "virtual: quick replug while reading: one Closed event (Disconnected), no Error");
    hid_close(vd.h);
    check(hid_get_open_count() == 0, "virtual: every handle closed");
    return true;
});
// Gone and back between two looks of the watcher, nothing open. Twice: the second time Linux reuses the /dev/hidrawN
vd_replug = function()
{
    if (array_length(vd.list) == 0) return true;
    if (step_frames == 0)
    {
        vd.list = hid_enumerate(0xF055, 0x4831);
        if (!check(array_length(vd.list) > 0, "virtual: the device is back")) return true;
        vd.watch = []; vd.reopened = undefined;
        vd.h = hid_open_path(vd.list[0].path, vd_on_event);
        hid_watch(vd_on_watch, 1000);
        vd_fill([2, 2, 0, 20]);   // in 200 ms, once the handle is closed
        hid_write(vd.h, buf, 0, 9);
        hid_close(vd.h);
        vd.t = current_time;
        return false;
    }
    if (current_time - vd.t < 3000) return false;
    var _now = hid_enumerate(0xF055, 0x4831);
    log("  path before " + vd.list[0].path + ", after " + (array_length(_now) > 0 ? _now[0].path : "(none)"));
    check(vd_watch_is(1, 1), "virtual: a replug the watcher slept through: one DeviceRemoved and one DeviceAdded (" + string(array_length(vd.watch)) + " events)");
    check(is_numeric(vd.reopened) && vd.reopened > 0, "virtual: ... reopened -> " + string(vd.reopened));
    if (is_numeric(vd.reopened) && vd.reopened > 0) hid_close(vd.reopened);
    hid_unwatch();
    check(hid_get_open_count() == 0, "virtual: every handle closed again");
    return true;
};
array_push(steps, vd_replug);
array_push(steps, vd_replug);

// 8. shutdown and life after it
array_push(steps, function()
{
    if (step_frames == 0)
    {
        hid_watch(on_watch, 0);
        var _h = (is_struct(device)) ? hid_open_path(device.path, on_extra) : -1;
        hid_shutdown();
        check(hid_get_open_count() == 0, "hid_shutdown closes every handle");
        if (is_numeric(_h) && _h > 0) expect(hid_close(_h), HidError.InvalidHandle, "a handle from before hid_shutdown is gone");
        var _again = hid_enumerate(0, 0);
        check(is_array(_again) && (platform != "Windows" && platform != "macOS" && platform != "Linux" || array_length(_again) == array_length(devices)),
              "hid_enumerate works again after hid_shutdown (" + string(array_length(_again ?? [])) + " devices)");
        return false;
    }
    return step_frames > 10;
});
