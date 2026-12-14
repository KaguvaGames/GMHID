// GMHID demo: a small immediate-mode UI (Draw GUI only) and the demo's shared helpers / state.

#macro HID_COL_BG       make_colour_rgb(22, 24, 30)
#macro HID_COL_PANEL    make_colour_rgb(34, 38, 48)
#macro HID_COL_ROW      make_colour_rgb(40, 45, 58)
#macro HID_COL_BTN      make_colour_rgb(52, 58, 74)
#macro HID_COL_BTN_HOT  make_colour_rgb(72, 82, 104)
#macro HID_COL_BTN_ON   make_colour_rgb(46, 120, 100)
#macro HID_COL_ACCENT   make_colour_rgb(90, 200, 160)
#macro HID_COL_TEXT     make_colour_rgb(230, 232, 238)
#macro HID_COL_DIM      make_colour_rgb(140, 146, 160)
#macro HID_COL_OK       make_colour_rgb(110, 220, 120)
#macro HID_COL_WARN     make_colour_rgb(250, 200, 90)
#macro HID_COL_BAD      make_colour_rgb(255, 100, 90)

// The Autotest configuration (Igor --config=Autotest) runs the checks at start-up
#macro GMHID_AUTOTEST false
#macro Autotest:GMHID_AUTOTEST true

/// Sizes the GUI layer to the window so the short side is at most 720 units. Call once per step.
function hid_demo_fit_gui()
{
    var _w = window_get_width(), _h = window_get_height();
    if (os_browser != browser_not_a_browser) { _w = browser_width; _h = browser_height; }
    if (_w <= 0 || _h <= 0) return;
    var _k = max(1, min(_w, _h) / 720);
    var _gw = round(_w / _k), _gh = round(_h / _k);
    if (display_get_gui_width() != _gw || display_get_gui_height() != _gh) display_set_gui_size(_gw, _gh);
    if (os_browser != browser_not_a_browser && (window_get_width() != _w || window_get_height() != _h))
    {
        window_set_size(_w, _h);
        surface_resize(application_surface, _w, _h);
    }
}

function hid_demo_mx() { return device_mouse_x_to_gui(0); }
function hid_demo_my() { return device_mouse_y_to_gui(0); }

/// A button; returns true on the frame it is released over it
function hid_demo_button(_x, _y, _w, _h, _label, _on = false, _enabled = true)
{
    var _hot = _enabled && point_in_rectangle(hid_demo_mx(), hid_demo_my(), _x, _y, _x + _w, _y + _h);
    var _col = _on ? HID_COL_BTN_ON : (_hot && device_mouse_check_button(0, mb_left) ? HID_COL_BTN_HOT : HID_COL_BTN);
    draw_set_alpha(_enabled ? 1 : 0.4);
    draw_set_colour(_col);
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 10, 10, false);
    draw_set_colour(HID_COL_TEXT);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    draw_text(_x + _w / 2, _y + _h / 2, _label);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
    draw_set_alpha(1);
    return _hot && device_mouse_check_button_released(0, mb_left);
}

/// The top bar: title on the left, a Back button on the right. Returns true when Back is used.
function hid_demo_header(_title, _back = true)
{
    var _gw = display_get_gui_width();
    draw_set_colour(HID_COL_PANEL);
    draw_rectangle(0, 0, _gw, 56, false);
    draw_set_colour(HID_COL_ACCENT);
    draw_set_valign(fa_middle);
    draw_text_transformed(20, 28, _title, 1.4, 1.4, 0);
    draw_set_valign(fa_top);
    if (!_back) return false;
    var _pressed = hid_demo_button(_gw - 130, 8, 120, 40, "Back");
    return _pressed || keyboard_check_released(vk_escape);
}

/// The footer line (last message)
function hid_demo_footer()
{
    draw_set_colour(HID_COL_DIM);
    draw_text(20, display_get_gui_height() - 30, global.hid_message);
}

function hid_demo_platform()
{
    if (os_browser != browser_not_a_browser) return "HTML5";
    switch (os_type)
    {
        case os_android: return "Android";
        case os_ios: return "iOS";
        case os_windows: return "Windows";
        case os_macosx: return "macOS";
        case os_linux: return "Linux";
    }
    return "other";
}

function hid_demo_error_name(_e)
{
    switch (_e)
    {
        case HidError.Ok: return "Ok";
        case HidError.InvalidHandle: return "InvalidHandle";
        case HidError.InvalidArgument: return "InvalidArgument";
        case HidError.NotFound: return "NotFound";
        case HidError.AccessDenied: return "AccessDenied";
        case HidError.OpenFailed: return "OpenFailed";
        case HidError.IoFailed: return "IoFailed";
        case HidError.Disconnected: return "Disconnected";
        case HidError.Unsupported: return "Unsupported";
        case HidError.Busy: return "Busy";
        case HidError.BufferTooSmall: return "BufferTooSmall";
        case HidError.NotReady: return "NotReady";
        case HidError.NoActivity: return "NoActivity";
    }
    return (_e >= 0) ? string(_e) : "error " + string(_e);
}

function hid_demo_bus_name(_b)
{
    switch (_b)
    {
        case HidBusType.Usb: return "USB";
        case HidBusType.Bluetooth: return "Bluetooth";
        case HidBusType.I2c: return "I2C";
        case HidBusType.Spi: return "SPI";
        case HidBusType.Virtual: return "virtual";
    }
    return "?";
}

/// A readable name for a top-level usage
function hid_demo_usage_name(_page, _usage)
{
    if (_page == 0x01)
    {
        switch (_usage)
        {
            case 0x01: return "pointer";
            case 0x02: return "mouse";
            case 0x04: return "joystick";
            case 0x05: return "gamepad";
            case 0x06: return "keyboard";
            case 0x07: return "keypad";
            case 0x08: return "multi-axis";
            case 0x80: return "system control";
        }
        return "generic desktop " + hid_demo_hex(_usage, 2);
    }
    if (_page == 0x0C) return "consumer control";
    if (_page == 0x0D) return "digitizer";
    if (_page == 0x0B) return "telephony";
    if (_page == 0x08) return "LEDs";
    if (_page == 0x20) return "sensor";
    if (_page >= 0xFF00) return "vendor " + hid_demo_hex(_page, 4);
    if (_page == 0 && _usage == 0) return "-";
    return hid_demo_hex(_page, 4) + ":" + hid_demo_hex(_usage, 2);
}

/// n as hexadecimal with at least _digits digits ("0x" not included)
function hid_demo_hex(_n, _digits = 2)
{
    static _hex = "0123456789ABCDEF";
    _n = floor(max(0, _n));
    var _s = "";
    do
    {
        _s = string_char_at(_hex, (_n & 15) + 1) + _s;
        _n = _n >> 4;
    }
    until (_n == 0 || string_length(_s) >= 8);
    while (string_length(_s) < _digits) _s = "0" + _s;
    return _s;
}

/// The bytes of an array (or of a buffer range) as "01 02 FF ...", at most _max bytes
function hid_demo_hex_bytes(_bytes, _max = 32)
{
    var _n = array_length(_bytes), _s = "";
    for (var _i = 0; _i < min(_n, _max); _i++) _s += hid_demo_hex(_bytes[_i], 2) + " ";
    if (_n > _max) _s += "... (" + string(_n) + " bytes)";
    return _s;
}

function hid_demo_buffer_bytes(_buf, _offset, _count)
{
    var _a = array_create(max(0, _count), 0);
    for (var _i = 0; _i < _count; _i++) _a[_i] = buffer_peek(_buf, _offset + _i, buffer_u8);
    return _a;
}

/// Parses "01 02 ff" / "0102FF" / "1,2,255" into bytes; undefined when the text is not hex bytes
function hid_demo_parse_hex(_text)
{
    var _clean = string_upper(string_replace_all(string_replace_all(string_replace_all(_text, ",", " "), "0x", ""), "0X", ""));
    var _out = [];
    var _parts = string_split(_clean, " ", true);
    for (var _p = 0; _p < array_length(_parts); _p++)
    {
        var _tok = _parts[_p];
        if (string_length(_tok) mod 2 == 1) _tok = "0" + _tok;
        for (var _i = 1; _i <= string_length(_tok); _i += 2)
        {
            var _v = 0;
            for (var _k = 0; _k < 2; _k++)
            {
                var _c = string_pos(string_char_at(_tok, _i + _k), "0123456789ABCDEF");
                if (_c == 0) return undefined;
                _v = _v * 16 + (_c - 1);
            }
            array_push(_out, _v);
        }
    }
    return _out;
}

/// One device line for lists
function hid_demo_device_label(_d)
{
    var _name = (_d.product != "") ? _d.product : "(no name)";
    return hid_demo_hex(_d.vendor_id, 4) + ":" + hid_demo_hex(_d.product_id, 4) + "  " + _name
        + "  [" + hid_demo_usage_name(_d.usage_page, _d.usage) + ", " + hid_demo_bus_name(_d.bus_type)
        + (_d.interface_number >= 0 ? ", if " + string(_d.interface_number) : "") + "]";
}

/// Adds a line to the demo's event log (newest last, at most 200)
function hid_demo_log(_s)
{
    array_push(global.hid_events, _s);
    if (array_length(global.hid_events) > 200) array_delete(global.hid_events, 0, 1);
    show_debug_message("GMHID demo: " + _s);
}

/// The open device's callback: every HidEvent of the demo's handle comes here
function hid_demo_on_event(_e)
{
    var _s = global.hid_session;
    switch (_e.type)
    {
        case HidEventType.Opened:
            _s.opened = true;
            hid_demo_log("Opened handle " + string(_e.handle));
            break;
        case HidEventType.Input:
            _s.reports++;
            if (_s.mode == HidReadMode.Events)
            {
                array_push(_s.recent, { t: current_time, id: _e.report_id, bytes: _e.data });
                if (array_length(_s.recent) > 18) array_delete(_s.recent, 0, 1);
            }
            else
            {
                // Queue mode: read everything that is waiting into the demo's buffer
                var _limit = 1024;
                while (_limit-- > 0)
                {
                    var _n = hid_read(_e.handle, _s.buf, 0, buffer_get_size(_s.buf));
                    if (_n <= 0) break;
                    array_push(_s.recent, { t: current_time, id: 0, bytes: hid_demo_buffer_bytes(_s.buf, 0, _n) });
                    if (array_length(_s.recent) > 18) array_delete(_s.recent, 0, 1);
                }
            }
            break;
        case HidEventType.Closed:
            _s.gone = true;
            hid_demo_log("Closed: " + hid_demo_error_name(_e.error) + " " + _e.message);
            global.hid_message = "the device went away: " + _e.message;
            break;
        case HidEventType.Error:
            hid_demo_log("Error " + hid_demo_error_name(_e.error) + ": " + _e.message);
            global.hid_message = _e.message;
            break;
        case HidEventType.FeatureReport:
            if (_e.error == HidError.Ok)
            {
                _s.feature = _e.data;
                hid_demo_log("FeatureReport " + string(_e.report_id) + ": " + hid_demo_hex_bytes(_e.data, 24));
            }
            else hid_demo_log("FeatureReport " + string(_e.report_id) + " failed: " + _e.message);
            break;
    }
}

/// Opens a device for the demo pages (closes the previous one)
function hid_demo_open(_info)
{
    hid_demo_close();
    var _h = hid_open_path(_info.path, hid_demo_on_event);
    if (!is_numeric(_h) || _h <= 0)
    {
        global.hid_message = "open failed: " + hid_demo_error_name(_h ?? 0) + " " + (hid_last_error() ?? "");
        return false;
    }
    global.hid_session = {
        handle: _h, info: _info, opened: false, gone: false, reports: 0, recent: [], feature: [],
        mode: -1, buf: buffer_create(4096, buffer_fixed, 1), rate: 0, rate_count: 0, rate_t: current_time
    };
    global.hid_message = "opened " + hid_demo_device_label(_info);
    return true;
}

function hid_demo_close()
{
    var _s = global.hid_session;
    if (is_struct(_s))
    {
        hid_close(_s.handle);
        if (buffer_exists(_s.buf)) buffer_delete(_s.buf);
    }
    global.hid_session = undefined;
}
