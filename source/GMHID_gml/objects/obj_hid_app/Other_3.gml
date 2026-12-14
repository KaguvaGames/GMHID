/// Game End: GMHID closes everything by itself (hid_shutdown is its finish function); calling it again is harmless
hid_demo_close();
hid_shutdown();
