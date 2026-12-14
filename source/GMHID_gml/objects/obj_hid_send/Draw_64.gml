var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(HID_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
if (hid_demo_header("Send reports")) { room_goto(rm_hid_menu); exit; }
var _s = global.hid_session;
if (!is_struct(_s)) { draw_set_colour(HID_COL_WARN); draw_text(20, 70, "No device open: pick one on the devices page"); exit; }
draw_set_colour(HID_COL_TEXT);
draw_text(20, 66, hid_demo_device_label(_s.info) + "   handle " + string(_s.handle));

// The bytes
draw_set_colour(HID_COL_DIM);
draw_text(20, 100, "Report bytes in hex (first byte = report ID, 00 when the device has none). Click the box to type, Enter to finish.");
draw_set_colour(editing ? HID_COL_BTN_HOT : HID_COL_PANEL);
draw_rectangle(20, 126, _gw - 20, 166, false);
draw_set_colour(HID_COL_TEXT);
draw_text(28, 136, text + (editing && (current_time div 500) mod 2 == 0 ? "|" : ""));
if (device_mouse_check_button_released(0, mb_left) && point_in_rectangle(hid_demo_mx(), hid_demo_my(), 20, 126, _gw - 20, 166))
{
    editing = true;
    keyboard_string = text;
}
var _bytes = hid_demo_parse_hex(text);
draw_set_colour(is_undefined(_bytes) ? HID_COL_BAD : HID_COL_DIM);
draw_text(20, 172, is_undefined(_bytes) ? "not hex bytes" : string(array_length(_bytes)) + " bytes");

var _send = function(_kind, _bytes)
{
    var _s = global.hid_session;
    var _n = array_length(_bytes);
    if (_n == 0) return "type at least the report ID byte";
    var _b = buffer_create(_n, buffer_fixed, 1);
    for (var _i = 0; _i < _n; _i++) buffer_poke(_b, _i, buffer_u8, _bytes[_i]);
    var _r;
    switch (_kind)
    {
        case 0: _r = hid_write(_s.handle, _b, 0, _n); break;
        case 1: _r = hid_send_output_report(_s.handle, _b, 0, _n); break;
        default: _r = hid_send_feature_report(_s.handle, _b, 0, _n); break;
    }
    buffer_delete(_b);
    return (_r >= 0) ? "sent " + string(_r) + " bytes" : hid_demo_error_name(_r) + ": " + hid_last_error();
};

var _y = 210, _ok = !is_undefined(_bytes);
if (hid_demo_button(20, _y, 250, 44, "Write output (hid_write)", false, _ok)) result = _send(0, _bytes);
if (hid_demo_button(280, _y, 250, 44, "Output via control", false, _ok)) result = _send(1, _bytes);
if (hid_demo_button(540, _y, 250, 44, "Send feature report", false, _ok)) result = _send(2, _bytes);

// Getting reports
_y += 70;
draw_set_colour(HID_COL_TEXT);
draw_text(20, _y + 10, "report ID " + string(report_id));
if (hid_demo_button(160, _y, 44, 40, "-")) report_id = max(0, report_id - 1);
if (hid_demo_button(210, _y, 44, 40, "+")) report_id = min(255, report_id + 1);
if (hid_demo_button(280, _y, 250, 44, "Get feature report"))
{
    var _b = buffer_create(4096, buffer_fixed, 1);
    var _r = hid_get_feature_report(_s.handle, report_id, _b, 0, 4096);
    if (_r >= 0) { got = hid_demo_buffer_bytes(_b, 0, _r); result = "feature report: " + string(_r) + " bytes"; }
    else result = hid_demo_error_name(_r) + ": " + hid_last_error();
    buffer_delete(_b);
}
if (hid_demo_button(540, _y, 250, 44, "Request feature (async)"))
{
    var _r = hid_request_feature_report(_s.handle, report_id, 0);
    result = (_r == HidError.Ok) ? "asked: the FeatureReport event shows it below" : hid_demo_error_name(_r) + ": " + hid_last_error();
}
if (hid_demo_button(800, _y, 250, 44, "Get input report"))
{
    var _b = buffer_create(4096, buffer_fixed, 1);
    var _r = hid_get_input_report(_s.handle, report_id, _b, 0, 4096);
    if (_r >= 0) { got = hid_demo_buffer_bytes(_b, 0, _r); result = "input report: " + string(_r) + " bytes"; }
    else result = hid_demo_error_name(_r) + ": " + hid_last_error();
    buffer_delete(_b);
}

draw_set_colour(HID_COL_ACCENT);
draw_text(20, _y + 64, result);
draw_set_colour(HID_COL_TEXT);
draw_text(20, _y + 92, "got: " + hid_demo_hex_bytes(got, 48));
draw_text(20, _y + 120, "async feature: " + hid_demo_hex_bytes(_s.feature, 48));

// Event log
draw_set_colour(HID_COL_DIM);
var _ev = global.hid_events, _ne = array_length(_ev);
for (var _k = max(0, _ne - 6); _k < _ne; _k++) draw_text_transformed(20, _gh - 190 + (_k - max(0, _ne - 6)) * 24, _ev[_k], 0.85, 0.85, 0);
hid_demo_footer();
