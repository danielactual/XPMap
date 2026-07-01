# Context Primer: XP-Pen ACK05 Custom Controls Project

## What We Are Building

We want to write a **custom macOS controller script** for the XP-Pen ACK05 Wireless Shortcut Remote that:
- Requires **no XP-Pen official driver** (which phones home / has telemetry)
- Intercepts button presses and dial rotation from the device
- Maps them to arbitrary macOS actions (keystrokes, AppleScript, shell commands, etc.)

---

## The Device

| Property | Value |
|---|---|
| **Name** | XP-Pen ACK05 Wireless Shortcut Remote |
| **USB Vendor ID** | `0x28BD` |
| **USB Product ID** | `0x0202` |
| **MCU** | Nordic nRF52833 |
| **Connections** | USB-C (wired), proprietary USB dongle, Bluetooth 5.0 |
| **Buttons** | 10 (K1–K10) + dial center button |
| **Dial** | Rotary encoder (CW and CCW) |

**Important:** Only the **wired USB-C** and **USB dongle** connections work without the official driver. Direct Bluetooth is not yet reverse-engineered.

---

## How the Protocol Works

By default, the ACK05 acts as a standard HID keyboard and sends hardcoded key combos (e.g., K8 = Ctrl+Z). This is messy to intercept cleanly.

The official driver sends a **magic initialization packet** that switches the device into a raw **bitmask mode**, where each button is represented by a single bit in a 32-byte HID report. This is the mode we want to use.

### Magic Initialization Packet (send once on connect)
```
[0x02, 0xb0, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]
```
This must be sent as a **HID Feature/Output report** to the device after opening it.

### HID Report Format (after initialization)
The device sends 32-byte reports. The relevant bytes are:

```
buf[1] == 0xF0  (= 240 decimal) — this byte must be 0xF0 for a valid key report
buf[2] — lower 8 buttons (K1–K8), one bit each
buf[3] — upper 2 buttons (K9–K10), lower 2 bits
buf[7] — dial: bit 0 = Clockwise, bit 1 = Counter-Clockwise
```

### Button Bit Map

| Button | Buffer | Bit | Mask |
|---|---|---|---|
| K1 | buf[2] | 0 | 0x01 |
| K2 | buf[2] | 1 | 0x02 |
| K3 | buf[2] | 2 | 0x04 |
| K4 | buf[2] | 3 | 0x08 |
| K5 | buf[2] | 4 | 0x10 |
| K6 | buf[2] | 5 | 0x20 |
| K7 | buf[2] | 6 | 0x40 |
| K8 | buf[2] | 7 | 0x80 |
| K9 | buf[3] | 0 | 0x01 |
| K10 | buf[3] | 1 | 0x02 |
| Dial CW | buf[7] | 0 | 0x01 |
| Dial CCW | buf[7] | 1 | 0x02 |

The dial buttons are **stateless** (they fire a click event per rotation detent, not press/release).
All other buttons are **stateful** (press and release).

### Physical Layout

```
  ( CCW )  [ K1 ][ K2 ][ K3 ][     ]
  ( DIAL)  [ K4 ][ K5 ][ K6 ][ K7  ]
  (  CW )  [ K8 ][   K9    ][ K10  ]
```

---

## Relevant Files in This Bundle

| File/Folder | What It Is |
|---|---|
| `kymars-xppen-ack05/` | Full Rust userspace driver (Linux). Best reference for the protocol. |
| `kymars-xppen-ack05/src/xppen_hid/mod.rs` | **The core HID protocol code** — magic packet, bitmask parsing |
| `kymars-xppen-ack05/src/layout/serialization.rs` | Example layered keymap (Krita-focused) |
| `kymars-xppen-ack05/src/kbd_events/mod.rs` | Long-press / double-tap detection logic |
| `xp-pen/` | Python implementation using pyusb |
| `xp-pen/xp_pen/__init__.py` | **Core Python driver** — detaches kernel driver, reads bitmask, fires events |
| `xp-pen/examples/basic.py` | Minimal Python usage example |
| `xp-pen/examples/home-assistant.py` | Real-world example mapping buttons to HTTP API calls |
| `hid_recorder_data_freedesktop_issue32.md` | Raw hid-recorder + evtest dumps of all 10 keys and the dial |
| `ACK05_Official_User_Manual.pdf` | Official manual — default key layout, driver features |
| `ACK05_Reverse_Engineering_Guide.md` | Full research summary (start here for context) |

---

## macOS-Specific Notes

- On macOS, use **`hidapi`** (via `pip install hidapi`) instead of raw `pyusb` — it handles the HID interface more reliably on macOS without needing to detach kernel drivers.
- Alternatively, `pyusb` with `libusb` (installable via `brew install libusb`) works but may require `sudo`.
- To send keystrokes on macOS from Python, use **`pyautogui`** or **`pynput`**.
- For AppleScript/system-level actions, use Python's `subprocess` to call `osascript`.
- The device will appear in `system_profiler SPUSBDataType` as `XP-Pen Shortcut Remote` with VID `28bd` / PID `0202`.

---

## Suggested Starting Point

Ask Claude to write a Python script that:
1. Opens the ACK05 via `hidapi` (VID=0x28BD, PID=0x0202, usage_page=0xff0a)
2. Sends the magic initialization packet
3. Reads reports in a loop
4. Parses the bitmask to detect button presses/releases and dial rotation
5. Calls user-defined Python functions for each event
6. Includes a simple default mapping (e.g., dial = volume up/down, K8 = Cmd+Z)
