// hid_enumerate builds structs: refresh twice a second, not every step
if (--refresh <= 0 || global.hid_refresh)
{
    refresh = 30;
    global.hid_refresh = false;
    global.hid_devices = hid_enumerate(0, 0) ?? [];
    if (selected >= array_length(global.hid_devices)) selected = -1;
}
if (mouse_wheel_down()) scroll++;
if (mouse_wheel_up()) scroll = max(0, scroll - 1);
