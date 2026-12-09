# Firefox Two-Step Tab Unloader

**English** · [Русский](README.ru.md)

A simple QoL middle mouse button overhaul.
Unload tabs easily. Make your important tabs remain without eating up too much RAM in a single click.

Default way of doing such task requires 2 clicks and slight mouse movement.
FTsTU provides functionality close to a Zen behavior for pinned and grouped tabs.
Problem is, either way you'll need multiple clicks and a mouse drag.

OR you can just click your middle mouse button.
- Middle-click a loaded tab to **unload** it.
- Middle-click an unloaded tab to **close** it.
OR
- Left-click an unloaded tab to **load** it back again.

Works with regular and pinned tabs.

## Requirements

Requires Firefox, LibreWolf, or Zen with **Unload Tab** in the tab context menu. Tested on LibreWolf and Zen.

The script runs with browser privileges through AutoConfig and applies to every profile for that installation. LibreWolf's built-in settings and local overrides still load in the AutoConfig sandbox. [Mozilla AutoConfig documentation](https://support.mozilla.org/en-US/kb/customizing-firefox-using-autoconfig)

## Installation

Quit the browser, then run the installer for your browser from the project directory.
Pass the install path if you have multiple copies or installed the browser somewhere else.

| Browser | Windows | Linux and macOS |
| --- | --- | --- |
| Firefox | `install-firefox.ps1` | `install-firefox.sh` |
| LibreWolf | `install-librewolf.ps1` | `install-librewolf.sh` |
| Zen | `install-zen.ps1` | `install-zen.sh` |

### Windows

```powershell
.\install-firefox.ps1
# Or specify the installation directory
.\install-librewolf.ps1 -BrowserDir 'C:\Program Files\LibreWolf'
```

If PowerShell blocks the script, run it with `RemoteSigned` for this invocation.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\install-zen.ps1
```

### Linux

```sh
sh install-firefox.sh
# Or specify a system-wide installation
sudo sh install-firefox.sh /usr/lib/firefox
```

For a tarball install, pass the directory that contains the browser executable and `omni.ja`. Use `sudo` if the install directory requires root access. Snap, Flatpak, Nix, and AppImage packages are outside the scope of this installer.

### macOS

```sh
sh install-firefox.sh '/Applications/Firefox.app'
sh install-librewolf.sh '/Applications/LibreWolf.app'
sh install-zen.sh '/Applications/Zen.app'
```

Use `sudo` if you need write access to the app bundle.

Launch the browser when the installer finishes. On reinstall, the installer leaves identical files in place and backs up any files it replaces to `two-step-tab-unloader.backup.*`. If a browser update removes the add-on files, rerun the installer.

If the installer finds an existing third-party AutoConfig, it prints the conflicting file path and stops.

### Manual installation

1. Quit the browser.
2. Locate the browser's install directory. On macOS, open `Contents/Resources` inside the `.app` bundle.
3. Back up any files you plan to replace. If you already use a third-party AutoConfig, integrate the script with it before copying these files.
4. Copy `autoconfig/middle-click-unload.cfg` to the install directory.
5. Copy `autoconfig/middle-click-unload.js` to `defaults/pref/` under the install directory. Create the directory if needed. Keep the `.js` file's LF line endings.
6. Launch the browser.

## Uninstall

Quit the browser and delete `middle-click-unload.cfg` and `defaults/pref/middle-click-unload.js` from the install directory. On macOS, start from `Contents/Resources`. To disable the script temporarily, rename the `.js` file to `middle-click-unload.disabled`.

## License

Licensed under GPL-3.0-or-later.
Adapted from tom-tour's `middle-click-unload`. [License text](LICENSE) · [Original project](https://github.com/tom-tour/middle-click-unload)
