# GMHID

Generic HID devices for GameMaker: gamepads, joysticks, wheels, keyboards, custom USB boards (Arduino / Teensy / RP2040
HID), lab equipment and anything else that speaks HID over USB or Bluetooth. List them, watch them come and go, open
them, read their input reports (blocking, with a timeout, or in the background through callbacks), write output reports,
get and set feature reports and read the report descriptor.

Built on [hidapi](https://github.com/libusb/hidapi) 0.16.0 on desktop; the USB host API on Android; WebHID in the
browser. The function names follow hidapi's (`hid_open`, `hid_read_timeout`, `hid_send_feature_report`...), and every
platform uses hidapi's report layout: **the first byte of a report is its report ID** (0 for devices that use no
report IDs).

| Platform | Source | Built | Autotest (no special hardware) |
|---|---|---|---|
| Windows | hidapi `windows/hid.c` (HID class driver, no extra driver) | `GMHID.dll` (x64, MSVC) | **94 passed**, 0 failed (also opened, read and closed a real interface) |
| macOS | hidapi `mac/hid.c` (IOHIDManager), non-exclusive opens | `libGMHID.dylib` (universal x86_64 + arm64) | **100 passed**, 0 failed (also opened, read and closed a real interface) |
| Linux | hidapi `linux/hid.c` (hidraw + libudev) | `libGMHID.so` (x64, built on Ubuntu 22.04) | **135 passed**, 0 failed with a virtual HID device (Ubuntu 24.04): reads, writes, feature reports, unplugging; 55 passed, 2 skipped with no device |
| Android | USB host API (Java, `AndroidSource/Java/GMHID.java`) | Autotest APK builds (arm64-v8a + x86_64, runtime 2024.14.4.268) | not run (needs a phone with USB OTG and a device) |
| HTML5 | WebHID (`GMHID.js`): Chrome, Edge, Opera on desktop, https or localhost | yes | **52 passed**, 0 failed, 1 skipped in headless Edge (no device can be granted there) |
| iOS | not supported (iOS gives apps no generic HID access) | - | - |

## When to use it

**A good choice for:**

- Wheels, button boxes and home-made USB boards that GameMaker's gamepad functions don't know.
- Sending messages back to a device, such as lights, small screens or settings.
- Browser games in Chrome, Edge or Opera on a computer that talk to a special device.

**Better with something else:**

- Normal controllers: GameMaker's gamepad functions already read buttons and sticks, also over Bluetooth on Android.
- Gyro, touchpads and trigger effects of known controllers: GMSDLGamepad does that without raw messages.
- iPhones, or Linux players who can't change a system rule: iOS has no access, and Linux needs a rule file for each device.

## Quick start

```gml
// Create: find a device and open it
pad_state = { last_report: [] };                          // the callback writes here
var _list = hid_enumerate(0x054C, 0);                      // every Sony HID interface; (0, 0) lists everything
if (array_length(_list) > 0)
{
    pad = hid_open_path(_list[0].path, method(pad_state, function(_e)
    {
        switch (_e.type)
        {
            case HidEventType.Input:  last_report = _e.data; break;   // array of bytes (0-255)
            case HidEventType.Closed: show_debug_message("gone: " + _e.message); break;
            case HidEventType.Error:  show_debug_message("error: " + _e.message); break;
        }
    }));
    if (pad > 0) hid_read_start(pad, HidReadMode.Events, 0);   // every report arrives as an Input event
}

// Clean Up
if (pad > 0) hid_close(pad);
```

`pad_state` is a struct: bind callbacks to a **struct** (`method(struct, fn)`), not to an instance. An event queued
just before `hid_close` can still arrive on the next frame, and a destroyed instance would make it fail.

Polling instead of callbacks (the handle starts non-blocking, so this never waits):

```gml
var _n = hid_read(pad, buf, 0, 64);           // bytes read, 0 = no report waiting, < 0 = HidError
if (_n > 0) { var _buttons = buffer_peek(buf, 1, buffer_u8); /* ... */ }
```

Writing an output report (here report ID 0: the device uses no report IDs):

```gml
buffer_poke(out, 0, buffer_u8, 0);            // report ID
buffer_poke(out, 1, buffer_u8, 0xFF);         // payload...
var _r = hid_write(pad, out, 0, 9);           // bytes written (counting the ID byte), or a HidError
```

## API

Every function returning a number returns `HidError.Ok` (0) or a positive value on success and a negative `HidError`
on failure; `hid_last_error()` then says why in words. Handles are positive and never reused.

### General

| Function | Returns |
|---|---|
| `hid_get_version()` | `"GMHID 1.0.0 (hidapi 0.16.0, windows)"` and similar: the backend is named |
| `hid_last_error()` | the last error's message (per process, not per handle) |
| `hid_is_supported()` | true where HID works: desktop; Android with USB host; a browser with WebHID in a secure context |
| `hid_get_open_count()` | handles open now |
| `hid_shutdown()` | closes every handle, stops the watcher. Called for you when the game ends; GMHID works again afterwards |

### Finding devices

| Function | Notes |
|---|---|
| `hid_enumerate(vendor_id, product_id)` | array of `HidDeviceInfo`, one per HID **interface** (a device with a keyboard and a media-key interface shows twice). 0 = any. Out-of-range ids give `[]` and set the error |
| `hid_watch(callback, interval_ms)` | hot-plug: `DeviceAdded` / `DeviceRemoved` events with `device` set. Devices already plugged in are not reported. Desktop re-enumerates every `interval_ms` (100-10000, 0 = 1000); Android and HTML5 use the system's events. Calling it again replaces the callback |
| `hid_unwatch()` | stops it |
| `hid_request_access(vendor_id, product_id, usage_page, usage, callback)` | asks the player for access where the platform needs it (Android: one system dialog per device; HTML5: the browser's chooser, **only from a click, tap or key press**). The callback gets one `HidAccessResult` `{success, error, message, devices}`, **exactly once per call** whatever the return value (also `Busy`, `NotFound`...). On desktop it answers at once with the matching devices (Linux: `AccessDenied` when none of them has a udev rule) |
| `hid_has_access(path)` | true when the device can be opened without asking. On Linux it says whether the udev rule is there; always true on Windows and macOS (opening may still fail, see *Platform notes*) |

`HidDeviceInfo`: `path`, `vendor_id`, `product_id`, `serial_number`, `release_number` (BCD, `0x0110` = 1.10),
`manufacturer`, `product`, `usage_page`, `usage` (the top-level collection: page 1 usage 5 = gamepad, 4 = joystick,
6 = keyboard, 2 = mouse), `interface_number` (-1 when unknown), `bus_type` (`HidBusType.Usb`, `Bluetooth`, `I2c`,
`Spi`, `Virtual`, `Unknown`), `has_access`.

### Opening

| Function | Notes |
|---|---|
| `hid_open(vendor_id, product_id, serial_number, callback)` | the first matching interface; `serial_number` `""` = any. Returns the handle or a `HidError` |
| `hid_open_path(path, callback)` | one exact interface (the `path` from `hid_enumerate`). Paths are only valid while the device stays plugged in |
| `hid_close(handle)` | stops reading, closes, releases the callback |
| `hid_is_open(handle)` | false once the device was unplugged (the handle stays valid until `hid_close`) |
| `hid_get_device_info(handle)` | its `HidDeviceInfo`, or `undefined` |

The callback receives `HidEvent` structs: `type` (`HidEventType`), `handle`, `error`, `message`, `report_id`, `size`,
`data` (array of bytes), `device`:

| Event | When |
|---|---|
| `Opened` | right after a successful open (`device` set). In the browser the device opens asynchronously: wait for it |
| `Input` | a report (`HidReadMode.Events`: `data` is the report, `report_id` its ID) or, in `Queue` mode, "reports are waiting" (`size` = how many; read them with `hid_read`) |
| `Closed` | the device went away (`error` = `Disconnected`) or reading failed for good (`IoFailed`) |
| `Error` | a background read or a browser write failed (`AccessDenied` when the system keeps the device for itself) |
| `FeatureReport` | the answer to `hid_request_feature_report` (`data`, or `error` set) |
| `DeviceAdded` / `DeviceRemoved` | from `hid_watch` |

### Reading

| Function | Notes |
|---|---|
| `hid_read(handle, buffer, offset, size)` | one report into the buffer: its size, 0 if none is waiting (non-blocking, the default), or a `HidError`. After `hid_set_nonblocking(handle, false)` it waits for a report (it blocks the game: use the timeout version) |
| `hid_read_timeout(handle, buffer, offset, size, timeout_ms)` | waits up to `timeout_ms` (-1 = forever, 0 = don't wait) |
| `hid_set_nonblocking(handle, nonblocking)` | what `hid_read` does when nothing is waiting |
| `hid_read_start(handle, mode, queue_size)` | background reading. `HidReadMode.Events`: one `Input` event per report (simplest; `hid_read` then returns `Busy`). `HidReadMode.Queue`: reports go into a queue of `queue_size` (1-4096, 0 = 256, the oldest is dropped when full) and one `Input` event says they are there; drain it with `hid_read`. Calling it again switches mode |
| `hid_read_stop(handle)` | back to plain `hid_read` |
| `hid_get_dropped_count(handle)` | reports dropped by a full queue |
| `hid_set_input_buffers(handle, count)` | how many reports the system keeps between your reads (1-1024; Windows' default is 64) |

### Reports

All of these take a buffer span whose **first byte is the report ID** (0 if the device uses none) and return the
number of bytes (with the ID byte) or a `HidError`.

| Function | Notes |
|---|---|
| `hid_write(handle, buffer, offset, size)` | an output report on the interrupt OUT pipe (or the control pipe when there is none) |
| `hid_send_output_report(...)` | an output report on the control pipe (SET_REPORT) |
| `hid_send_feature_report(...)` | a feature report |
| `hid_get_feature_report(handle, report_id, buffer, offset, size)` | reads a feature report (waits for the device) |
| `hid_get_input_report(handle, report_id, buffer, offset, size)` | reads an input report over the control pipe |
| `hid_request_feature_report(handle, report_id, max_size)` | the same as an event (`FeatureReport`); the only way in the browser |
| `hid_get_report_descriptor(handle, buffer, offset, size)` | the raw report descriptor (`BufferTooSmall` if the span is too short; 4096 is always enough) |
| `hid_get_indexed_string(handle, index)` | a USB string descriptor, `""` on failure |

### Errors

`HidError`: `Ok` 0, `InvalidHandle` -1, `InvalidArgument` -2, `NotFound` -3, `AccessDenied` -4, `OpenFailed` -5,
`IoFailed` -6, `Disconnected` -7, `Unsupported` -8, `Busy` -9, `BufferTooSmall` -10, `NotReady` -11 (the browser is
still opening the device), `NoActivity` -100 (Android: no activity yet).

## Platform notes

- **Windows** keeps keyboards, mice, touchpads, pens and system controls for itself: they open, but reading gives
  `AccessDenied` (and a background reader sends one `Error` event with `AccessDenied` and stops). Gamepads, joysticks
  and vendor-defined interfaces read normally. No driver is needed.
- **macOS**: devices are opened non-exclusively, so the system keeps using them. Reading a keyboard needs the
  **Input Monitoring** permission (System Settings › Privacy & Security); without it macOS returns no reports or
  refuses the open (`AccessDenied`). Gamepads and vendor interfaces need nothing.
- **Linux**: hidraw. The `/dev/hidraw*` nodes belong to root, so **players need a udev rule** for your device. Ship a
  file such as `70-mygame-hid.rules` with the game, one line per device, and have the installer (or the player) copy it
  to `/etc/udev/rules.d/`:

  ```
  # vendor 054C, product 0CE6: hexadecimal, CAPITAL letters, four digits. Works over USB and Bluetooth
  KERNEL=="hidraw*", KERNELS=="*:054C:0CE6.*", TAG+="uaccess"
  ```

  then `sudo udevadm control --reload && sudo udevadm trigger`, or plug the device in again.
  - The file's number must be **below 73**: later files come too late for `uaccess`, which gives the player sitting at
    the computer access (not someone connected over SSH).
  - Many examples use `ATTRS{idVendor}=="054c"` (small letters) instead. That only matches USB, never Bluetooth.
  - Steam's `steam-devices` package already has rules for common gamepads, so those often work without yours.
  - Without a rule, `hid_enumerate` still lists the device with `has_access` **false**, `hid_request_access` answers
    `AccessDenied` (a game can't ask for this access), and opening gives `AccessDenied`. Show the player how to add it.
  - `hid_watch` waits up to half a second for udev to give access before it sends `DeviceAdded`, so the game can open
    the device in the callback.
  - A device with several top-level collections is one `/dev/hidrawN`: it is listed once per collection, with the same
    `path`.
  - `release_number` is 0 for devices that are not USB. `hid_send_output_report` goes over the interrupt pipe when the
    device has one: the kernel decides.
  - The library needs `libudev.so.1` (part of every desktop distribution) and glibc 2.34 (Ubuntu 22.04 or later).
- **Android**: USB devices only, through USB OTG; **Bluetooth HID is not accessible to apps** (the system owns paired
  gamepads and keyboards: use GameMaker's gamepad functions for those). `hid_request_access` shows one system dialog
  per device. Opening claims the interface with *force*, which detaches the system's driver: a USB keyboard or mouse
  stops working for the system while the game has it open. `serial_number` is empty until access was allowed.
  Paths look like `/dev/bus/usb/001/002:0` (device + interface number). `usage_page` / `usage` come from the boot
  protocol (keyboard / mouse) until the device was opened once, then from its report descriptor.
- **HTML5 (WebHID)**: Chrome, Edge and Opera on desktop, served over https (or localhost); not Firefox or Safari,
  where `hid_is_supported()` is false. The page only sees devices the player picked in the browser's chooser, which
  only opens from `hid_request_access` called **inside a click, tap or key press**; picked devices are remembered by
  the browser for the next visit. Differences: opening is asynchronous (`Opened` event; before it reads give
  `NotReady`), writes are asynchronous (they return the size at once; failures come as `Error` events), and there is
  no serial number, manufacturer, interface number, string descriptor, synchronous feature or input report read, or
  raw report descriptor (`Unsupported`; use `hid_request_feature_report`). Paths look like `webhid:1`. Browsers block
  keyboards, mice, FIDO keys and some other protected usages.

### HTML5 and extgen (why `GMHID_web` and a patch exist)

The same two workarounds as GMSensors: the script `GMHID_web` (part of the extension) wraps the dispatcher's
invocation handler in a GML function and clears the return buffers, and `tools/patch_extcore_web.pl` patches
`ExtensionCore_api.gml` so that callbacks are told apart in the browser. **Run the patch again after every extgen run.**

## Demo

`source/GMHID_gml/GMHID.yyp`:

- **Devices:** every HID interface (ids, names, usage, bus, path), refreshed live with `hid_watch`; details of the
  selected one; *Request access* (Android / browser); open it in the monitor or the send page.
- **Monitor:** the report descriptor, background reading in Events or Queue mode or by polling `hid_read`, the report
  rate, and the last reports in hex.
- **Send:** type a report in hex and send it as an output report (interrupt or control pipe) or a feature report; get
  a feature or input report, or request one as an event.

### Autotest

The `Autotest` configuration (`GMHID_AUTOTEST`) runs `rm_hid_tests`: library, enumeration and its filters, every
error path (bad arguments, bad handles, devices that are not there), the hot-plug watcher, access requests, then, on
the first interface that opens, open / info / descriptor / reads / background reading in both modes / close / five
open-close cycles, without writing anything to it, and finally `hid_shutdown`. It logs `GMHID: PASS|FAIL|SKIP ...`
and `gmhid_autotest_log.txt` in the save folder, ending with `RESULT n passed, m failed, k skipped`.

- Windows: `tools/windows/hid_task.ps1` (builds nothing: run `hid_build.ps1` first; it runs `hid_run.ps1` as a
  scheduled task in the desktop session).
- macOS: `bash tools/mac/hid_run_mac.sh` (builds the dylib, Igor, runs the app).
- Linux: build the library and the game, then start the game in the desktop session. With no HID device
  around, `bash tools/linux/run_virtual.sh <name> [virtual|bluetooth|usb] [norule]` runs it with a virtual one
  (`tools/linux/virtual_hid.py`, through `/dev/uhid`; needs sudo). The autotest then also checks exact report bytes,
  both reading modes, writes, feature reports and unplugging. Nothing stays on the system afterwards.
- HTML5: `bash tools/web/run_web.sh [work]` builds, serves and runs it in headless Edge.
- Android: `tools/android/build_android.ps1 -Config Autotest` builds the APK.

Checks that need a person and a device are in [docs/HARDWARE_CHECKLIST.md](docs/HARDWARE_CHECKLIST.md).

## Building

Generated with [extgen](https://github.com/YoYoGames/GM-ExtensionGenerator) from
`source/GMHID_gml/extensions/GMHID/source/spec.gmidl`. Hand written: `spec.gmidl`, `src/native` (desktop),
`third_party/CMakeLists.txt` and `third_party/gmhid` (hidapi build), `AndroidSource/Java/GMHID.java`, `GMHID.js`
(HTML5) and `GMHID_web`. Everything else (`code_gen/`, `GMHID_API`, `ExtensionCore_api`, the function list in
`GMHID.yy`, `AndroidSource/Java/code_gen`, CMake presets) is regenerated by `extgen --config config.json`; then run
`perl tools/patch_extcore_web.pl source/GMHID_gml/scripts/ExtensionCore_api/ExtensionCore_api.gml`.

hidapi is compiled into the extension (no separate library to ship). Its `hid_*` functions would clash with the
extension's own (`hid_open`, `hid_read`...), so `third_party/gmhid/gmhid_hidapi_rename.h` renames every hidapi symbol
to `gmhidapi_*` while compiling it, and only `src/native/hid_backend.cpp` calls hidapi.

From `source/GMHID_gml/extensions/GMHID/source`:

| Target | Command | Output |
|---|---|---|
| Windows | `cmake --preset win-x64-release` then `cmake --build --preset win-x64-release` | `GMHID.dll` |
| macOS | `cmake --preset macos-release` then `cmake --build --preset macos-release` | `libGMHID.dylib` (universal; links IOKit, CoreFoundation) |
| Linux | `cmake --preset linux-clang-x64-release` then `cmake --build --preset linux-clang-x64-release` (needs `libudev-dev`) | `libGMHID.so` |
| Android | nothing to build: GameMaker compiles the Java | |

## Support

GMHID is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

GMHID: free to use, also in games you sell. Your game's credits must say "Uses GMHID by Kaguva Games". See [LICENSE](LICENSE).
hidapi: used under its BSD-style licence (see `THIRD_PARTY_NOTICES.md`).
