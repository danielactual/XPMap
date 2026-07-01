# Tasks

`ROADMAP.md` tracks product direction and future feature ideas. This file tracks decomposed near-term work while we are actively building.

## Active

- [x] Re-probe ACK05 after wake/reconnect and note whether macOS enumerates VID `0x28BD` / PID `0x0202`.
- [x] Compact the main app layout by stacking the Remote view above the selected-key assignment view.
- [x] Reduce vertical whitespace inside the visual ACK05 remote layout.
- [x] Rebuild and verify the app launches after layout changes.
- [x] Add per-key nickname field and display nickname on the visual remote when present.
- [x] Rebuild and verify the app after nickname changes.
- [x] Add a shortcut recorder so mappings can be captured from real key presses.
- [x] Add raw HID diagnostics for unknown ACK05 report bit changes to probe the roller center button.
- [x] Rebuild and verify the app after recorder and probe changes.

## Follow-Up

- [x] ACK05 now enumerates in `hidutil` and `ioreg` as `Shortcut Remote` at VID `0x28BD` / PID `0x0202`.
