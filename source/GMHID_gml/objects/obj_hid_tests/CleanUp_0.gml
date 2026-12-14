if (handle > 0) hid_close(handle);
hid_unwatch();
if (buffer_exists(buf)) buffer_delete(buf);
if (buffer_exists(small)) buffer_delete(small);
