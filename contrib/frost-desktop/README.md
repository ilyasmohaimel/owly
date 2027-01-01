# Frost’s AirDrop desktop integration

This optional frontend uses the Owly CLI and radio service from the fork. It gives you a compact PySide6 send and receive window, an action in Dolphin’s existing Share menu, and a Caelestia quick toggle.

## Install the picker and Dolphin action

First follow the [fork setup guide](../../docs/frost-mt7921-setup.md) and check `owly doctor`. On Arch, install the desktop dependencies and build from the repository root:

```sh
sudo pacman -S --needed python-pyside6 cmake purpose kcoreaddons
cmake -S contrib/frost-desktop -B build/frost-desktop \
  -DFROST_QT_PLUGIN_DIR="$(/usr/lib/qt6/bin/qtpaths --plugin-dir)"
cmake --build build/frost-desktop
sudo cmake --install build/frost-desktop
```

The installer puts the picker on PATH (normally `/usr/local/bin`) and the plugin in Qt’s KDE Purpose plugin directory. Close and reopen Dolphin, then select local files and choose **Share → Send with AirDrop…**. The picker lists nearby devices and keeps the selection if you scan again. It also accepts files from the command line:

```sh
frost-airdrop-ui ~/Pictures/photo.jpg
```

Run `frost-airdrop-ui` with no files to receive. Incoming requests require approval, and saved files go to `~/Downloads/AirDrop`. The receiver uses your hostname by default. Set `OWLY_DEVICE_NAME` in the launch environment to use another name.

To build only the picker, configure with `-DFROST_BUILD_DOLPHIN=OFF` and skip the KDE development dependencies. If you have a manual installation of the picker, check which one your PATH picks with `command -v frost-airdrop-ui`.

## Add the Caelestia toggle

The [patch](caelestia/airdrop-toggle.patch) targets the layout of Frost’s Caelestia checkout. It adds AirDrop to Quick toggles and launches the picker on PATH. Before applying it, save a copy of your existing `Toggles.qml`, then check that the patch matches your version:

```sh
patch_file="$PWD/contrib/frost-desktop/caelestia/airdrop-toggle.patch"
toggles_dir="$HOME/.config/quickshell/caelestia/modules/utilities/cards"
patch --dry-run -d "$toggles_dir" -p1 < "$patch_file"
```

If the dry run succeeds, repeat without `--dry-run` and reload Caelestia. If it fails, use the diff to add the AirDrop delegate to your version manually. The installer does not edit your shell config.

On Hyprland, you can keep the picker compact by adding this rule to your Lua configuration:

```lua
hl.window_rule({ match = { class = "frost-airdrop" }, float = true, center = true })
```
