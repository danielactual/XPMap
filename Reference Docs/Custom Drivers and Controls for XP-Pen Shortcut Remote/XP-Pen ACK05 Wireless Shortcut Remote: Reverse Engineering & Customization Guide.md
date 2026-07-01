# XP-Pen ACK05 Wireless Shortcut Remote: Reverse Engineering & Customization Guide

## 1. Introduction

The XP-Pen ACK05 Wireless Shortcut Remote is a compact, battery-powered (1000mAh) macro pad designed primarily for digital artists. It features 10 programmable scissor-switch keys, a physical dial (rotary encoder) with a center button, and supports three connection modes: wired USB-C, a proprietary USB dongle, and Bluetooth 5.0 [1].

While the hardware is highly capable and affordable (around $50), the official driver software has drawn criticism from the community. Users have reported issues such as the software running as root/administrator, requiring constant background execution, and exhibiting telemetry ("phone home") behaviors that may trigger privacy concerns or firewall blocks [2] [3]. 

This document synthesizes current community research, reverse engineering efforts, and alternative software solutions to help you fully utilize and customize the ACK05 remote without relying on the official XP-Pen driver.

## 2. Hardware and Protocol Overview

### 2.1 Microcontroller
Teardowns reveal that the ACK05 is powered by a Nordic nRF52833 microcontroller (marked as M52833 QIAAA0 2310AI). This is a multi-protocol System-on-Chip (SoC) that handles both USB and Bluetooth Low Energy (BLE) communications [4]. Currently, there is no known custom FLOSS firmware (like QMK) available for this device, as open-source projects generally lack support for the proprietary tools required by the Nordic nRF52 family [4].

### 2.2 Default Behavior (No Driver)
Out of the box, without any drivers installed, the ACK05 acts as a standard USB Human Interface Device (HID) keyboard. 

The default key mappings are:
* **K1:** `Ctrl + O`
* **K2:** `Ctrl + N`
* **K3:** `F5`
* **K4:** `Shift`
* **K5:** `Ctrl`
* **K6:** `Alt`
* **K7:** `Ctrl + S`
* **K8:** `Ctrl + Z`
* **K9:** `Space`
* **K10:** `Ctrl + Shift + Z`
* **Dial (Rotate):** `Ctrl + =` (Zoom In) and `Ctrl + -` (Zoom Out)
* **Dial (Center Button):** No standard HID output by default [4].

**Limitations of Default Mode:** 
Because the device sends standard keyboard scan codes, the layout depends on your OS keyboard language settings. For instance, on a French AZERTY layout, the default `Ctrl + Z` (Undo) will register as `Ctrl + W` (Close Window), which can be disastrous in creative software [4]. Furthermore, keys that send multi-key combos (like `Ctrl + O`) are difficult to remap cleanly using simple OS-level tools because you cannot easily strip the modifier keys from the hardware output.

### 2.3 The "Bitmask" Mode (Driver Protocol)
The official XP-Pen driver does not rely on the default keyboard scan codes. Instead, it sends a specific "magic packet" to the device upon connection. This packet switches the ACK05 from standard HID keyboard mode into a raw bitmask reporting mode [5]. 

**The Magic Packet (USB Initialization):**
To switch the device into bitmask mode via USB, the host must send the following 10-byte payload to the device:
`[0x02, 0xb0, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]` [5].

**Bitmask Report Format:**
Once in this mode, the device sends 32-byte HID reports where specific bits represent the state of each physical button and the rotary encoder. 

Based on the open-source `kymars-xppen-ack05` userspace driver [5], the bit mapping in the report buffer (`buf`) is as follows:

| Button | Buffer Index | Bitmask | Hex Value |
| :--- | :--- | :--- | :--- |
| **K1** | `buf[2]` | Bit 0 | `0x01` |
| **K2** | `buf[2]` | Bit 1 | `0x02` |
| **K3** | `buf[2]` | Bit 2 | `0x04` |
| **K4** | `buf[2]` | Bit 3 | `0x08` |
| **K5** | `buf[2]` | Bit 4 | `0x10` |
| **K6** | `buf[2]` | Bit 5 | `0x20` |
| **K7** | `buf[2]` | Bit 6 | `0x40` |
| **K8** | `buf[2]` | Bit 7 | `0x80` |
| **K9** | `buf[3]` | Bit 0 | `0x01` |
| **K10** | `buf[3]` | Bit 1 | `0x02` |
| **Dial (CW)** | `buf[7]` | Bit 0 | `0x01` |
| **Dial (CCW)**| `buf[7]` | Bit 1 | `0x02` |

*Note: The rotary encoder acts statelessly; it emits a "pressed" event in the report buffer for every click of rotation.*

## 3. Customization Alternatives (No Official Driver)

Since creating custom firmware is currently a dead end, customization must happen on the host OS side. There are three main approaches:

### 3.1 Method A: Userspace Drivers (Linux & Python)
This is the most powerful method, as it utilizes the magic packet to switch the device into bitmask mode, giving you complete, raw access to every button and the dial.

* **Rust Userspace Driver (Linux):** Martin Sivak created `kymars-xppen-ack05`, an open-source userspace driver written in Rust. It intercepts the raw bitmask data and creates a virtual keyboard using `uinput`. It supports complex features like layers, long presses, and macros [5].
* **Python Implementation (Cross-Platform potential):** The GitHub repository `smartfastlabs/xp-pen` provides a Python implementation using `pyusb` (or `libusb`). It successfully sends the magic packet, detaches the kernel driver, and reads the raw bitmask to trigger Python functions. The author uses it to trigger Home Assistant API calls [6]. This script can be easily modified to simulate keystrokes using libraries like `pyautogui` or `pynput` on Windows, macOS, or Linux.

**Important Note for Userspace Drivers:** These methods generally only work over the wired USB connection or the proprietary USB dongle. Direct Bluetooth connection uses a different protocol stack and the magic packet initialization for BLE has not yet been fully reverse-engineered [5].

### 3.2 Method B: Input Remapping Software (Default Mode)
If you do not want to run custom scripts, you can leave the device in its default HID keyboard mode and use powerful remapping software to intercept and change the keystrokes.

* **Linux - Input-Remapper:** A popular tool that can intercept the ACK05's inputs. However, because the ACK05 sends complex combos (like `Ctrl+Shift+Z`), users have reported bugs where modifier keys get "stuck" or output incorrectly (e.g., `Control_L+Control_R+C`) [7]. Furthermore, the center dial button does not output a standard keycode in default mode, so it cannot be remapped this way.
* **Windows - PowerToys Keyboard Manager / AutoHotkey:** You can use Microsoft PowerToys or AutoHotkey (AHK) to intercept the default combos. With AHK, you can use libraries like `AutoHotInterception` or `HIDMacros` to specifically target the ACK05's Vendor ID (0x28BD) and Product ID (0x0202) so that remapping `Ctrl+Z` doesn't break Undo on your main keyboard [8].
* **macOS - Karabiner-Elements:** Karabiner-Elements is the standard tool for this on Mac. You can create complex modification rules targeting the specific device ID to remap the default combos to whatever you need [9].

### 3.3 Method C: Udev Hardware Database Rules (Linux Only)
For Linux users who want a low-level fix without running a daemon, you can alter the scan codes directly using `udev/hwdb.d` rules. 

David Revoy documented this method. By creating a file at `/etc/udev/hwdb.d/99-xppen-ack05-remote.hwdb`, you can change the base keys. 

Example rule to fix the AZERTY layout bug and change `Ctrl+O` to `Ctrl+R`:
```ini
evdev:input:b0003v28BDp0202*
 KEYBOARD_KEY_70012=0x13 # [o] => [r]
 KEYBOARD_KEY_70011=0x14 # [n] => [t]
 KEYBOARD_KEY_7003e=0x1c # [F5] => [enter]
 KEYBOARD_KEY_7001d=0x11 # /! azerty french keyboard fix [z] => [w]
```
*Limitation:* You can only remap the base character, not the modifiers. So you can change `Ctrl+O` to `Ctrl+R`, but you cannot change `Ctrl+O` to just `M` [4].

## 4. Conclusion and Recommendations

If you want to completely avoid the XP-Pen driver and its telemetry while maximizing the ACK05's potential:

1. **For Programmers / Tinkerers:** Use the Python `xp-pen` library approach. It puts the device in raw bitmask mode, bypassing all OS layout issues and multi-key combo headaches. You can map any button (including the center dial button) to any action or macro.
2. **For Windows/Mac Power Users:** Leave the device in default mode and use AutoHotkey (with device-specific interception) or Karabiner-Elements. Accept that the center dial button will remain non-functional.
3. **For Linux Artists:** Try the `kymars-xppen-ack05` Rust driver for a full-featured, layered macro pad experience, or use `hwdb` rules for a lightweight, basic fix.

## References
[1] XP-Pen ACK05 Official Store Page
[2] XP-Pen Privacy Policy and Telemetry Discussions
[3] Reddit: Any way to use and customise the XPpen ACK05 shortcuts keyboard without running the XPPen software?
[4] David Revoy: Configuring the XpPen ACK05 Remote with only FLOSS on GNU/Linux
[5] GitHub: MarSik/kymars-xppen-ack05 (Rust Userspace Driver)
[6] GitHub: smartfastlabs/xp-pen (Python Implementation)
[7] GitHub: sezanzeb/input-remapper Issue #1245
[8] AutoHotkey Forums: Device-specific HID interception
[9] Karabiner-Elements Documentation
