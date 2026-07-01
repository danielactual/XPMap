# XpMap Roadmap

## MVP

- Native macOS 26 app with a normal Dock presence.
- Direct ACK05 USB-C support through raw HID bitmask mode.
- Per-application profiles with a global fallback profile.
- Visual ACK05 layout for assigning K1-K10 and dial detents.
- Keyboard shortcut output through macOS Accessibility-controlled events.
- Shortcut recorder for capturing mappings from real key presses.
- Modifier-hold actions for keys such as Option, Control, Shift, or Command.
- JSON import and export for mappings.
- Diagnostic view for connected HID interfaces, raw reports, and dispatched actions.

## Near-Term

- Detect and document whether the roller center button is exposed in raw mode on macOS.
- Better frontmost-app profile creation using installed app icons and bundle metadata.
- Login item helper or onboarding that points users to macOS Login Items.
- Safer command-action editor with warnings at definition time.
- Profile-level fallback behavior controls for unassigned keys.

## Later

- User-defined shell, AppleScript, URL, app launch, and text-snippet actions.
- App automation actions, including switching to a target app and sending a selected key or text payload.
- Claude-specific permission helper actions if they can be implemented cleanly and safely.
- Layer/group support similar to the official driver, including temporary hold layers and profile groups.
- Dial acceleration and mode-dependent dial behavior.
- Roller center button support, if exposed by the ACK05, to cycle through user-defined preset Spaces.
- Optional photo-backed visual skin for the ACK05.
- Signed/notarized release workflow for distribution beyond local development.
