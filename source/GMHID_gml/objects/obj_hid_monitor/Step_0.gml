var _s = global.hid_session;
if (!is_struct(_s)) exit;
// Poll mode: the plain hid_read loop (non-blocking by default)
if (poll && _s.mode < 0)
{
    var _limit = 256;
    while (_limit-- > 0)
    {
        var _n = hid_read(_s.handle, _s.buf, 0, buffer_get_size(_s.buf));
        if (!is_numeric(_n) || _n <= 0)
        {
            if (is_numeric(_n) && _n < 0) global.hid_message = "hid_read: " + hid_demo_error_name(_n) + " " + hid_last_error();
            break;
        }
        _s.reports++;
        array_push(_s.recent, { t: current_time, id: 0, bytes: hid_demo_buffer_bytes(_s.buf, 0, _n) });
        if (array_length(_s.recent) > 18) array_delete(_s.recent, 0, 1);
    }
}
// reports per second
if (current_time - _s.rate_t >= 1000)
{
    _s.rate = (_s.reports - _s.rate_count) * 1000 / (current_time - _s.rate_t);
    _s.rate_count = _s.reports;
    _s.rate_t = current_time;
}
