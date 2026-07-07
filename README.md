<p align="center">
  <img src="Resources/icon-preview.png" width="128" height="128" alt="SideNav icon">
</p>

<h1 align="center">SideNav</h1>

<p align="center">A tiny macOS menu bar app that makes your mouse's back/forward side buttons work in Finder (and everywhere else).</p>

## Why

Mice without an official macOS driver (e.g. Razer's DeathAdder line - Razer Synapse is Windows-only) send raw "button 3 / button 4" clicks that Finder and most Mac apps simply ignore. Those apps only respond to the standard **⌘[** (back) / **⌘]** (forward) keyboard shortcut. SideNav listens for those two buttons system-wide and turns them into that shortcut.

## Requirements

- macOS 13 (Ventura) or later
- A mouse with distinct back/forward buttons that report as HID button 3 and button 4 (the common default - see [Troubleshooting](#troubleshooting) if yours differ)

## Installing

### Option 1: Download the DMG (easiest)

1. Grab the latest `SideNav-x.y.z.dmg` from [Releases](https://github.com/jackharvest/SideNav/releases/latest).
2. Open it and drag **SideNav** onto the **Applications** shortcut.
3. Open SideNav from your Applications folder.

SideNav isn't notarized by Apple (no paid developer account behind this), so on first open, macOS Gatekeeper will refuse to launch it as "from an unidentified developer." Right-click (or Control-click) **SideNav.app** in Applications and choose **Open**, then confirm - you only need to do this once.

On first launch, macOS will also show a permission dialog and add SideNav to **System Settings > Privacy & Security > Accessibility** in an off state - toggle it on there, then click **Enabled** in SideNav's menu bar menu if it isn't already checked.

### Option 2: Build from source

No Xcode required - just the Swift toolchain that ships with Command Line Tools:

```sh
git clone https://github.com/jackharvest/SideNav.git
cd SideNav
./build.sh
cp -R SideNav.app /Applications/
open /Applications/SideNav.app
```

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

SideNav creates a session-level `CGEventTap` that listens for `otherMouseDown`/`otherMouseUp` events. When it sees button 3 or 4, it swallows the click and synthesizes a `⌘[` or `⌘]` key event instead. Everything else passes through untouched. Login-item registration uses the modern `SMAppService` API rather than a hand-installed LaunchAgent, so enabling/disabling it is always clean and fully reversible. Requesting Accessibility access goes through `AXIsProcessTrustedWithOptions(prompt: true)`, which is what makes SideNav auto-register (in a denied state) in System Settings the first time it runs, instead of requiring you to add it manually.

## Releasing

`./release.sh` builds the app and packages it into a DMG (`SideNav-x.y.z.dmg`) with the custom background in `scripts/dmg_background.png` and a drag-to-Applications layout, via [create-dmg](https://github.com/create-dmg/create-dmg) (`brew install create-dmg`). Bump `CFBundleShortVersionString` in `Info.plist` first.

## License

MIT, see [LICENSE](LICENSE).
