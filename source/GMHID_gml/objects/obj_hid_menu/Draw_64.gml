var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(HID_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
hid_demo_header("GMHID devices", false);

draw_set_colour(HID_COL_DIM);
draw_text(20, 66, (hid_get_version() ?? "extension not loaded") + "   |   " + hid_demo_platform()
    + "   |   supported: " + string(hid_is_supported() ?? false) + "   |   hot-plug: " + (watching ? "on" : "off"));

// Device list
var _list = global.hid_devices;
var _n = array_length(_list);
var _top = 96, _row = 30, _rows = max(1, floor((_gh - _top - 330) / _row));
scroll = clamp(scroll, 0, max(0, _n - _rows));
if (_n == 0)
{
    draw_set_colour(HID_COL_WARN);
    draw_text(20, _top, (hid_demo_platform() == "HTML5" || hid_demo_platform() == "Android")
        ? "No device allowed yet: press Request access" : "No HID device found");
}
for (var _i = scroll; _i < min(_n, scroll + _rows); _i++)
{
    var _d = _list[_i];
    var _y = _top + (_i - scroll) * _row;
    var _hot = point_in_rectangle(hid_demo_mx(), hid_demo_my(), 16, _y, _gw - 16, _y + _row - 4);
    if (_hot && device_mouse_check_button_released(0, mb_left)) selected = _i;
    draw_set_colour(_i == selected ? HID_COL_BTN_ON : (_hot ? HID_COL_BTN : HID_COL_ROW));
    draw_rectangle(16, _y, _gw - 16, _y + _row - 4, false);
    draw_set_colour(_d.has_access ? HID_COL_TEXT : HID_COL_WARN);
    draw_text(24, _y + 4, hid_demo_device_label(_d) + (_d.has_access ? "" : "  (needs access)"));
}

// Selected device details
var _dy = _gh - 320;
draw_set_colour(HID_COL_PANEL);
draw_rectangle(16, _dy, _gw - 16, _dy + 120, false);
if (selected >= 0 && selected < _n)
{
    var _s = _list[selected];
    draw_set_colour(HID_COL_TEXT);
    draw_text(24, _dy + 6, "manufacturer: " + _s.manufacturer + "   product: " + _s.product + "   serial: " + _s.serial_number);
    draw_text(24, _dy + 30, "vendor 0x" + hid_demo_hex(_s.vendor_id, 4) + "  product 0x" + hid_demo_hex(_s.product_id, 4)
        + "  release 0x" + hid_demo_hex(_s.release_number, 4) + "  usage page 0x" + hid_demo_hex(_s.usage_page, 4)
        + "  usage 0x" + hid_demo_hex(_s.usage, 2) + "  interface " + string(_s.interface_number));
    draw_set_colour(HID_COL_DIM);
    var _p = _s.path;
    if (string_length(_p) > 140) _p = string_copy(_p, 1, 137) + "...";
    draw_text(24, _dy + 54, "path: " + _p);
    if (hid_demo_button(24, _dy + 80, 200, 34, "Open: monitor", false, _s.has_access))
    {
        if (hid_demo_open(_s)) room_goto(rm_hid_monitor);
    }
    if (hid_demo_button(234, _dy + 80, 200, 34, "Open: send", false, _s.has_access))
    {
        if (hid_demo_open(_s)) room_goto(rm_hid_send);
    }
}
else
{
    draw_set_colour(HID_COL_DIM);
    draw_text(24, _dy + 6, "Click a device to see it. Gamepads open everywhere; keyboards and mice are kept by Windows / macOS.");
}

// Buttons
var _by = _gh - 190;
if (hid_demo_button(20, _by, 220, 50, "Request access"))
{
    var _r = hid_request_access(0, 0, 0, 0, function(_res)
    {
        global.hid_message = "access: " + (_res.success ? "granted" : "not granted") + ", "
            + string(array_length(_res.devices)) + " device(s) usable"
            + (_res.error != HidError.Ok ? " (" + hid_demo_error_name(_res.error) + " " + _res.message + ")" : "");
        global.hid_refresh = true;
    });
    if (_r != HidError.Ok) global.hid_message = "hid_request_access: " + hid_demo_error_name(_r) + " " + (hid_last_error() ?? "");
}
var _sess = global.hid_session;
if (hid_demo_button(260, _by, 180, 50, "Monitor", false, is_struct(_sess))) room_goto(rm_hid_monitor);
if (hid_demo_button(460, _by, 180, 50, "Send", false, is_struct(_sess))) room_goto(rm_hid_send);
if (hid_demo_button(660, _by, 180, 50, "Run tests")) room_goto(rm_hid_tests);
if (hid_demo_button(860, _by, 180, 50, "Close device", false, is_struct(_sess))) { hid_demo_close(); global.hid_message = "closed"; }

// Hot-plug log
draw_set_colour(HID_COL_DIM);
var _ev = global.hid_events, _ne = array_length(_ev);
for (var _k = max(0, _ne - 4); _k < _ne; _k++) draw_text_transformed(20, _gh - 130 + (_k - max(0, _ne - 4)) * 22, _ev[_k], 0.85, 0.85, 0);
hid_demo_footer();
