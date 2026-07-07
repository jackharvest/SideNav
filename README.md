# SideNav

A tiny macOS menu bar app that makes your mouse's back/forward side buttons work in Finder (and everywhere else).

## Why

Mice without an official macOS driver (e.g. Razer's DeathAdder line - Razer Synapse is Windows-only) send raw "button 3 / button 4" clicks that Finder and most Mac apps simply ignore. Those apps only respond to the standard **⌘[** (back) / **⌘]** (forward) keyboard shortcut. SideNav listens for those two buttons system-wide and turns them into that shortcut.

## Requirements

- macOS 13 (Ventura) or later
- A mouse with distinct back/forward buttons that report as HID button 3 and button 4 (the common default - see [Troubleshooting](#troubleshooting) if yours differ)

## Installing

There's no signed release yet, so you build it locally (takes a few seconds, no Xcode required - just the Swift toolchain that ships with Command Line Tools):

```sh
git clone https://github.com/jackharvest/SideNav.git
cd SideNav
./build.sh
cp -R SideNav.app /Applications/
open /Applications/SideNav.app
```

On first launch, macOS will show a permission dialog and add SideNav to **System Settings > Privacy & Security > Accessibility** in an off state - toggle it on there, then click **Enabled** in SideNav's menu bar menu if it isn't already checked.

## Usage

Click the ↔ icon in the menu bar:

- **Enabled** - turns the remap on/off instantly. This is your quick undo: switch it off and your mouse behaves stock again.
- **Launch at Login** - starts SideNav automatically next time you log in.
- **Uninstall SideNav…** - turns off the remap, removes the login item, clears saved settings, and moves SideNav.app to the Trash (recoverable until you empty it).
- **Quit SideNav** - exits without uninstalling.

## Uninstalling

Use the **Uninstall SideNav…** menu item above - it handles everything and only takes one confirmation click. If SideNav won't launch for some reason, you can undo everything by hand instead:

1. Open **System Settings > General > Login Items**, remove SideNav if it's listed.
2. Open **System Settings > Privacy & Security > Accessibility**, remove SideNav if it's listed.
3. Delete `/Applications/SideNav.app`.
4. Optionally delete its saved settings: `defaults delete com.jackharvest.sidenav`

## Troubleshooting

If your mouse's back/forward buttons don't report as HID button 3/4, the remap won't fire. Confirm your button numbers with the included diagnostic script:

```sh
cd scripts
swiftc diagnose_buttons.swift -o diagnose_buttons
./diagnose_buttons
```

Click your side buttons and watch the printed `buttonNumber` values (grant Accessibility permission to your terminal app if prompted). If they're not 3/4, update `kBackButton` / `kForwardButton` at the top of `main.swift` and rebuild.

## How it works

SideNav creates a session-level `CGEventTap` that listens for `otherMouseDown`/`otherMouseUp` events. When it sees button 3 or 4, it swallows the click and synthesizes a `⌘[` or `⌘]` key event instead. Everything else passes through untouched. Login-item registration uses the modern `SMAppService` API rather than a hand-installed LaunchAgent, so enabling/disabling it is always clean and fully reversible.

## License

MIT, see [LICENSE](LICENSE).
