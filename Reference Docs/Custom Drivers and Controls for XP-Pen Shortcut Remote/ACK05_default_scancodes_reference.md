# ACK05 Default Scan Codes — Quick Reference

Source: hid-recorder data from freedesktop.org udev-hid-bpf issue #32
Device: `Bus 001 Device 003: ID 28bd:0202 XP-Pen Shortcut Remote`
Kernel name: `HANVON UGEE Shortcut Remote`

## Physical Layout

```
  ┌──────────────────────────────────────┐
  │  ┌────┐   ┌───┐ ┌───┐ ┌───┐ ┌───┐  │
  │  │Dial│   │ K1│ │ K2│ │ K3│ │   │  │
  │  └────┘   └───┘ └───┘ └───┘ │K7 │  │
  │           ┌───┐ ┌───┐ ┌───┐ │   │  │
  │           │ K4│ │ K5│ │ K6│ └───┘  │
  │           └───┘ └───┘ └───┘        │
  │           ┌───┐ ┌──────┐  ┌───┐   │
  │           │ K8│ │  K9  │  │K10│   │
  │           └───┘ └──────┘  └───┘   │
  └──────────────────────────────────────┘
```

## Default Key Mappings (no driver installed)

| Key | Default Output | HID Report (hex) | Scan Code |
|-----|---------------|-----------------|-----------|
| K1  | Ctrl + O      | `06 01 12 00 00 00 00 00` | `0x70012` |
| K2  | Ctrl + N      | `06 01 11 00 00 00 00 00` | `0x70011` |
| K3  | F5            | `06 00 3e 00 00 00 00 00` | `0x7003e` |
| K4  | Shift         | `06 02 00 00 00 00 00 00` | modifier only |
| K5  | Ctrl          | `06 01 00 00 00 00 00 00` | modifier only |
| K6  | Alt           | `06 04 00 00 00 00 00 00` | modifier only |
| K7  | Ctrl + S      | `06 01 16 00 00 00 00 00` | `0x70016` |
| K8  | Ctrl + Z      | `06 01 1d 00 00 00 00 00` | `0x7001d` ⚠️ |
| K9  | Space         | `06 00 2c 00 00 00 00 00` | `0x7002c` |
| K10 | Ctrl+Shift+Z  | `06 03 1d 00 00 00 00 00` | `0x7001d` ⚠️ |
| Dial CW  | Ctrl + Numpad+ | `06 01 57 00 00 00 00 00` | `0x70057` |
| Dial CCW | Ctrl + Numpad- | `06 01 56 00 00 00 00 00` | `0x70056` |
| Dial Btn | (no output)    | `06 00 00 00 00 00 00 00` | none |

⚠️ K8 and K10 both use scancode `0x7001d` (the Z key) — they differ only by modifier bits.
   This is why tools like `keyd` and `input-remapper` crash or misbehave on these keys:
   the kernel sees them as the same physical key pressed with different modifiers.

## HID Report Structure (default keyboard mode, Report ID 6)

```
Byte 0: Report ID (always 0x06)
Byte 1: Modifier bitmask
          bit 0 = Left Ctrl  (0x01)
          bit 1 = Left Shift (0x02)
          bit 2 = Left Alt   (0x04)
          bit 3 = Left GUI   (0x08)
          bit 4 = Right Ctrl (0x10)
          bit 5 = Right Shift(0x20)
          bit 6 = Right Alt  (0x40)
          bit 7 = Right GUI  (0x80)
Byte 2: Keycode 1 (HID Usage ID, keyboard page)
Bytes 3-7: Keycodes 2-6 (usually 0x00)
```

## HID Report Structure (bitmask mode, after magic packet)

```
Byte 0: Report ID (0x02)
Byte 1: Must equal 0xF0 (240) for a valid key report
Byte 2: Button bitmask low  (K1-K8)
Byte 3: Button bitmask high (K9-K10)
Bytes 4-6: (unused / zero)
Byte 7: Dial bitmask
          bit 0 = Clockwise
          bit 1 = Counter-Clockwise
Bytes 8-31: (unused / zero)
```

## udev hwdb Scan Code Format for This Device

Match string: `evdev:input:b0003v28BDp0202*`

- `b0003` = USB bus
- `v28BD` = Vendor ID 0x28BD (XP-Pen / Hanvon Ugee)
- `p0202` = Product ID 0x0202

Example hwdb rule file (`/etc/udev/hwdb.d/99-xppen-ack05-remote.hwdb`):
```ini
evdev:input:b0003v28BDp0202*
 KEYBOARD_KEY_70012=0x13   # K1: Ctrl+O  => Ctrl+R
 KEYBOARD_KEY_70011=0x14   # K2: Ctrl+N  => Ctrl+T
 KEYBOARD_KEY_7003e=0x1c   # K3: F5      => Enter
 KEYBOARD_KEY_7001d=0x11   # K8/K10 fix: Z => W (fixes AZERTY Ctrl+Z issue)
```

Apply with: `sudo systemd-hwdb update && sleep 2 && sudo udevadm trigger`
