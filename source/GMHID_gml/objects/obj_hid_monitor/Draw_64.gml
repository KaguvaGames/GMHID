var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(HID_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
if (hid_demo_header("Report monitor")) { room_goto(rm_hid_menu); exit; }
var _s = global.hid_session;
if (!is_struct(_s)) { draw_set_colour(HID_COL_WARN); draw_text(20, 70, "No device open: pick one on the devices page"); exit; }

var _i = _s.info;
draw_set_colour(HID_COL_TEXT);
draw_text(20, 66, hid_demo_device_label(_i));
draw_set_colour(_s.gone ? HID_COL_BAD : (hid_is_open(_s.handle) ? HID_COL_OK : HID_COL_WARN));
draw_text(20, 90, "handle " + string(_s.handle) + (_s.gone ? "  UNPLUGGED" : (_s.opened ? "  open" : "  opening..."))
    + "   reports: " + string(_s.reports) + "   " + string_format(_s.rate, 1, 1) + " /s"
    + "   dropped (queue): " + string(hid_get_dropped_count(_s.handle) ?? 0));

// Report descriptor
draw_set_colour(HID_COL_DIM);
draw_text(20, 118, "report descriptor: " + (desc_len >= 0 ? string(desc_len) + " bytes  " + hid_demo_hex_bytes(desc_bytes, 40)
    : hid_demo_error_name(desc_len) + " (" + (hid_demo_platform() == "HTML5" ? "WebHID gives no raw descriptor" : hid_last_error()) + ")"));

// Mode buttons
var _y = 148;
if (hid_demo_button(20, _y, 170, 40, "Events", _s.mode == HidReadMode.Events))
{
    poll = false; _s.mode = HidReadMode.Events; hid_read_start(_s.handle, HidReadMode.Events, 0);
}
if (hid_demo_button(200, _y, 170, 40, "Queue", _s.mode == HidReadMode.Queue))
{
    poll = false; _s.mode = HidReadMode.Queue; hid_read_start(_s.handle, HidReadMode.Queue, 64);
}
if (hid_demo_button(380, _y, 170, 40, "hid_read poll", poll))
{
    hid_read_stop(_s.handle); _s.mode = -1; poll = true;
}
if (hid_demo_button(560, _y, 170, 40, "Stop", !poll && _s.mode < 0))
{
    hid_read_stop(_s.handle); _s.mode = -1; poll = false;
}
if (hid_demo_button(740, _y, 170, 40, "Clear")) { _s.recent = []; _s.reports = 0; _s.rate_count = 0; }
if (hid_demo_button(920, _y, 170, 40, "Send page")) { room_goto(rm_hid_send); exit; }

// Recent reports (newest at the bottom)
var _rows = _s.recent, _n = array_length(_rows);
var _top = 204;
draw_set_colour(HID_COL_PANEL);
draw_rectangle(16, _top - 4, _gw - 16, _top + 18 * 24 + 4, false);
for (var _k = 0; _k < _n; _k++)
{
    var _r = _rows[_k];
    draw_set_colour(_k == _n - 1 ? HID_COL_ACCENT : HID_COL_TEXT);
    draw_text_transformed(24, _top + _k * 24, string(array_length(_r.bytes)) + " B  " + hid_demo_hex_bytes(_r.bytes, 48), 0.85, 0.85, 0);
}
if (_n == 0)
{
    draw_set_colour(HID_COL_DIM);
    draw_text(24, _top, "Waiting for input reports: move a stick, press a button...");
}
hid_demo_footer();
