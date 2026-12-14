#!/usr/bin/env python3
"""A virtual HID device for GMHID's autotest, through /dev/uhid (Linux, needs root). It exists only while this script runs.

    sudo python3 tools/linux/virtual_hid.py [--bus virtual|bluetooth|usb] [--seconds 120]

Vendor F055, product 4831, serial GMHID-0001, usage FF00/0001, plus a second top-level collection (FF00/0002).
  input 1    [01, counter, A5, 5A, 0...]  9 bytes, every 10 ms
  output 2   [02, command, a, b, ...]     9 bytes
      1 echo       answers with input 3: [03, how (1 = interrupt pipe, 2 = SET_REPORT), bytes 1-7]
      2 replug     leaves after b * 10 ms and comes back a * 10 ms later (0 = at once: Linux may reuse /dev/hidrawN)
      3 burst      sends a * 16 input 1 reports in one go
  feature 4  9 bytes: SET stores it, GET returns it; GET of input 1 answers [01, EE, ...]
"""
import argparse, os, select, struct, sys, time

VID, PID = 0xF055, 0x4831
BUS = {"usb": 3, "bluetooth": 5, "virtual": 6}


def report(rid, kind):
    return bytes([0x85, rid, 0x09, rid, 0x15, 0x00, 0x26, 0xFF, 0x00, 0x75, 0x08, 0x95, 0x08, kind, 0x02])


DESC = (bytes([0x06, 0x00, 0xFF, 0x09, 0x01, 0xA1, 0x01])
        + report(1, 0x81) + report(2, 0x91) + report(3, 0x81) + report(4, 0xB1) + bytes([0xC0])
        + bytes([0x06, 0x00, 0xFF, 0x09, 0x02, 0xA1, 0x01]) + report(5, 0x81) + bytes([0xC0]))
DESTROY, OPEN, CLOSE, OUTPUT, GET_REPORT, GET_REPLY, CREATE2, INPUT2, SET_REPORT, SET_REPLY = 1, 4, 5, 6, 9, 10, 11, 12, 13, 14


class Device:
    def __init__(self, bus):
        self.fd = os.open("/dev/uhid", os.O_RDWR)
        self.send(struct.pack("<I128s64s64sHHIIII", CREATE2, b"GMHID Virtual Device", b"gmhid/virtual", b"GMHID-0001",
                              len(DESC), bus, VID, PID, 0x0110, 0) + DESC)

    def send(self, ev):
        os.write(self.fd, ev)

    def input(self, data):
        self.send(struct.pack("<IH", INPUT2, len(data)) + data)

    def close(self):
        self.send(struct.pack("<I", DESTROY))
        os.close(self.fd)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bus", default="virtual", choices=BUS)
    ap.add_argument("--seconds", type=float, default=120)
    a = ap.parse_args()
    dev, back_at, feature, counter = Device(BUS[a.bus]), 0.0, bytes([4]) + bytes(8), 0
    end, tick = time.time() + a.seconds, time.time()

    def stream(d):
        nonlocal counter
        counter = (counter + 1) & 255
        d.input(bytes([1, counter, 0xA5, 0x5A, 0, 0, 0, 0, 0]))

    print("virtual HID device up", flush=True)
    while time.time() < end:
        if dev is None:
            if time.time() >= back_at:
                dev = Device(BUS[a.bus])
                print("back", flush=True)
            else:
                time.sleep(0.005)
            continue
        if time.time() >= tick:
            tick = time.time() + 0.01
            stream(dev)
        if not select.select([dev.fd], [], [], 0.005)[0]:
            continue
        ev = os.read(dev.fd, 4380)
        kind = struct.unpack_from("<I", ev)[0]
        data, how = None, 0
        if kind == OUTPUT:
            size = struct.unpack_from("<H", ev, 4 + 4096)[0]
            data, how = ev[4:4 + size], 1
        elif kind == SET_REPORT:
            rid, rnum, rtype, size = struct.unpack_from("<IBBH", ev, 4)
            body = ev[12:12 + size]
            dev.send(struct.pack("<IIH", SET_REPLY, rid, 0))
            if rtype == 0:
                feature = body
            else:
                data, how = body, 2
        elif kind == GET_REPORT:
            rid, rnum, rtype = struct.unpack_from("<IBB", ev, 4)
            body = feature if (rtype, rnum) == (0, 4) else bytes([1, 0xEE, 0, 0, 0, 0, 0, 0, 0]) if (rtype, rnum) == (2, 1) else b""
            dev.send(struct.pack("<IIHH", GET_REPLY, rid, 0 if body else 5, len(body)) + body)
        if data and data[0] == 2 and len(data) >= 3:
            print("output", "interrupt" if how == 1 else "control", data.hex(), flush=True)
            if data[1] == 1:
                dev.input(bytes([3, how]) + data[1:8])
            elif data[1] == 2:
                time.sleep(data[3] * 0.01)
                dev.close()
                dev, back_at = None, time.time() + data[2] * 0.01
            elif data[1] == 3:
                for _ in range(data[2] * 16):
                    stream(dev)
    if dev:
        dev.close()


main()
