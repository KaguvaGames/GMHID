/// Monitor page: the open device's info, report descriptor and its input reports, live
desc_len = -1;
desc_bytes = [];
poll = false;   // true: this page calls hid_read every step instead of hid_read_start
var _s = global.hid_session;
if (is_struct(_s))
{
    var _b = buffer_create(4096, buffer_fixed, 1);
    desc_len = hid_get_report_descriptor(_s.handle, _b, 0, 4096) ?? -1;
    if (desc_len > 0) desc_bytes = hid_demo_buffer_bytes(_b, 0, desc_len);
    buffer_delete(_b);
    if (_s.mode < 0)
    {
        _s.mode = HidReadMode.Events;
        var _r = hid_read_start(_s.handle, _s.mode, 0);
        if (_r != HidError.Ok) { _s.mode = -1; global.hid_message = "hid_read_start: " + hid_demo_error_name(_r) + " " + hid_last_error(); }
    }
}
