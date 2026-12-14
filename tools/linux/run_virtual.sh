#!/bin/bash
# GMHID autotest on Linux with the virtual HID device (the game is already in ~/run/<name>: see README.md, Autotest).
#     bash tools/linux/run_virtual.sh <name> [virtual|bluetooth|usb] [norule]
# Uses sudo for /dev/uhid and a temporary udev rule in /run; both are gone afterwards.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"; NAME=$1; BUS=${2:-virtual}; RULE=/run/udev/rules.d/70-gmhid-test.rules
cleanup() { sudo -n pkill -f "virtual_hid.py --bus" ; sudo -n rm -f $RULE; sudo -n udevadm control --reload; }
trap cleanup EXIT
if [ "${3:-}" != norule ]; then
    sudo -n mkdir -p /run/udev/rules.d; sudo -n cp "$HERE/70-gmhid-test.rules" $RULE; sudo -n udevadm control --reload
fi
sudo -n python3 "$HERE/virtual_hid.py" --bus "$BUS" --seconds 100 > /tmp/gmhid_virtual.log 2>&1 </dev/null &
sleep 2
LXRUN_TIMEOUT=90 lxrun "$NAME"
cat /tmp/gmhid_virtual.log
