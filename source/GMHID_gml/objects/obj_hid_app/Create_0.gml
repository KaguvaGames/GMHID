/// The demo's persistent controller (first instance of the first room)
global.hid_message = hid_get_version() ?? "GMHID is not loaded on this platform";
global.hid_events = [];
global.hid_session = undefined;   // the device the Monitor / Send pages use (hid_demo_open)
global.hid_devices = [];
global.hid_refresh = true;
display_set_gui_size(1280, 720);
started = false;
