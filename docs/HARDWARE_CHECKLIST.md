# GMHID: checks that need a person and a device

The autotest covers everything that works without special hardware (and, on desktop, opens and reads whatever HID
interface the machine already has). These checks need a device in your hands. Any USB gamepad works for the reading
checks; a keyboard works too on Linux and Android (Windows and macOS keep keyboards for themselves, see the README).
Checks that write need a device whose reports you know (a custom board, or a device with a documented LED / rumble
report); never send random reports to a device you don't know.

Run the demo (`source/GMHID_gml/GMHID.yyp`, Default configuration) and tick each box.

## Every desktop platform (Windows, macOS, Linux)

- [ ] **List:** the gamepad shows in *Devices* with the right vendor / product ids, its name and `usage 1/5`
      (gamepad) or `1/4` (joystick).
- [ ] **Hot-plug:** unplug it: it disappears within a second. Plug it back in: it comes back. (A `DeviceRemoved` and
      a `DeviceAdded` line appear in the log.)
- [ ] **Monitor, Events:** open it in the monitor and press buttons / move sticks: reports scroll, the bytes change
      with the buttons, the rate shows its report rate (often 60-1000 a second).
- [ ] **Monitor, Queue:** switch to *Queue 64*: the same reports arrive; *dropped* stays 0 at normal frame rates.
- [ ] **Monitor, hid_read poll:** the same reports arrive.
- [ ] **Descriptor:** the monitor shows a report descriptor that starts with `05 01 09 05` (gamepad) or similar.
- [ ] **Unplug while open:** with the monitor reading, unplug the device: a *Closed (Disconnected)* line appears, no
      crash, and *Close device* then works. Plug it back in and open it again.
      reacts. *Output via control* does the same over the control pipe.
- [ ] **Feature reports (a device that has one):** *Get feature report* and *Request feature (async)* show the same
      bytes; *Send feature* changes what the device does.
- [ ] **Serial:** `hid_open(vid, pid, "<its serial>", cb)` opens it when the device reports a serial number.
- [ ] **Bluetooth (Windows, macOS, Linux):** pair a Bluetooth gamepad: it shows with `bus Bluetooth` and reads like
      the USB one.

Platform extras:

- [ ] **Windows:** a keyboard opens but *Monitor* shows one `AccessDenied` error and no reports (expected).
- [ ] **macOS:** reading a keyboard asks for **Input Monitoring** (or shows nothing until it is allowed in System
      Settings › Privacy & Security). The keyboard keeps typing in other apps while the demo has it open.
- [ ] **Linux:** without a udev rule, opening gives `AccessDenied`; after adding the rule from the README and
      replugging, it opens and reads.

## Android (phone with USB OTG; an OTG adapter and a USB gamepad or keyboard)

- [ ] **List:** with the device plugged in, *Devices* lists it (`has_access` false at first, serial empty).
- [ ] **Access:** *Request access* shows the system dialog; *OK* gives `success true` and `has_access` true, the
      serial number now shows. *Cancel* gives `AccessDenied`. Two devices plugged in: two dialogs in a row, one
      callback.
- [ ] **Monitor:** opens, reads in all three modes as on desktop. A USB keyboard stops typing into the system while
      it is open (the driver is detached) and works again after *Close device*.
- [ ] **Hot-plug:** unplugging while open gives *Closed (Disconnected)*; the device list follows plugs and unplugs.
- [ ] **Bluetooth:** a paired Bluetooth gamepad does **not** show (expected: Android does not give apps access).

## HTML5 (Chrome or Edge on desktop, served over https or http://localhost)

- [ ] **No device yet:** the device list is empty and `hid_is_supported()` is true. In Firefox or Safari it is false.
- [ ] **Access:** the *Request access* button opens the browser's chooser; pick the gamepad: it appears in the list
      (`webhid:1`). Cancel: `AccessDenied` with "closed the chooser".
- [ ] **Remembered:** reload the page: the device is listed without asking again.
- [ ] **Monitor:** opening shows *Opened* after a moment; reports arrive in all three modes; the descriptor line says
      `Unsupported` (expected).
- [ ] **Hot-plug:** unplug and replug the allowed device: `DeviceRemoved` / `DeviceAdded`.
- [ ] **Send / feature (a device you know):** *Write output* and *Send feature* work; *Request feature (async)* shows
      the report; *Get feature report* says `Unsupported` (expected).
