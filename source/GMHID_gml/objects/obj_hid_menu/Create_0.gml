/// Devices page: every HID interface, hot-plug events, access requests, open
refresh = 0;
scroll = 0;
selected = -1;
watching = false;
filter_vendor = 0;   // 0 = all devices

// Hot-plug: the list refreshes itself and the log shows what came and went
var _r = hid_watch(function(_e)
{
    var _d = _e.device;
    if (_e.type == HidEventType.DeviceAdded) hid_demo_log("+ " + hid_demo_device_label(_d));
    else if (_e.type == HidEventType.DeviceRemoved) hid_demo_log("- " + hid_demo_device_label(_d));
    global.hid_refresh = true;
}, 500);
watching = (_r == HidError.Ok);
