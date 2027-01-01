#!/usr/bin/bash
# Install the fork on a stock MT7921 Arch system as a regular user.
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }
[[ $EUID -ne 0 ]] || fail 'Run as your desktop user. The installer calls sudo when needed.'
[[ -f /etc/arch-release ]] || fail 'This installer is for Arch Linux.'
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
country=${1:-}
[[ $# -le 1 && ( -z $country || $country =~ ^[A-Z]{2}$ ) ]] ||
    fail 'Usage: install-frost.sh [actual two-letter regulatory country]'

cards=()
for netdev in /sys/class/net/*; do
    [[ -d "$netdev/wireless" && -r "$netdev/device/vendor" && -r "$netdev/device/device" ]] || continue
    [[ $(<"$netdev/device/vendor") == 0x14c3 && $(<"$netdev/device/device") == 0x7961 ]] || continue
    [[ $(basename "$(readlink "$netdev/device/driver")") == mt7921e ]] || continue
    cards+=("${netdev##*/}")
done
[[ ${#cards[@]} -eq 1 ]] || fail 'Expected exactly one MT7921 (14c3:7961) using mt7921e. See the compatibility guide.'
[[ ! -e /sys/module/mt7921e/parameters/awdl_fixed_rate ]] || fail 'Restore the stock kernel module before using this installer.'
systemctl is-active --quiet NetworkManager || fail 'This profile requires NetworkManager.'
[[ ! -e /sys/class/net/awdl0 ]] || fail 'Close the active AirDrop session before installing.'
if pacman -Q frost-owly-mt7921 >/dev/null 2>&1 ||
    [[ -d /etc/systemd/system/owlyd.service.d || -e /etc/systemd/system/owlyd.service ||
       -d /run/systemd/system/owlyd.service.d ]]; then
    fail 'An existing custom Owly install or service override needs manual migration. See docs/frost-mt7921-setup.md.'
fi

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cat > "$work/drivers.toml" <<'TOML'
[devices."14c3:7961"]
status = "untested"
mode = "shared"
mt76_pm_off = true
channels = [149, 44, 6]
tx_rate = "mcs4"
tx_pae_fixrate = true
tx_noack = false
TOML
cat > "$work/radio.toml" <<TOML
station = "${cards[0]}"
allow_untested = true
reconnect_after = false
tx_amsdu = false
channels = [149, 44, 6]
TOML
if [[ -n $country ]]; then
    printf 'country = "%s"\n' "$country" >> "$work/radio.toml"
fi
for config in drivers.toml radio.toml; do
    path="/etc/owly/$config"
    if [[ -e $path || -L $path ]]; then
        cmp -s "$work/$config" "$path" ||
            fail "$path has custom settings. See docs/frost-mt7921-setup.md to migrate them."
    fi
done

dolphin=OFF
packages=(base-devel cargo cmake hostapd iw pyside6 ripgrep)
if command -v dolphin >/dev/null; then
    dolphin=ON
    packages+=(purpose kcoreaddons)
fi
sudo pacman -S --needed "${packages[@]}"
cmake_options=(-DFROST_BUILD_DOLPHIN="$dolphin")
if [[ $dolphin == ON ]]; then
    cmake_options+=(-DFROST_QT_PLUGIN_DIR="$(/usr/lib/qt6/bin/qtpaths --plugin-dir)")
fi
cmake -S "$root/contrib/frost-desktop" -B "$work/desktop" "${cmake_options[@]}"
cmake --build "$work/desktop" --parallel 2
(cd "$root/packaging/arch/owly" && makepkg -fsi)
sudo install -d -m755 /etc/owly
for config in drivers.toml radio.toml; do
    path="/etc/owly/$config"
    if [[ -e $path || -L $path ]]; then
        cmp -s "$work/$config" "$path" || fail "$path changed during installation. Merge the fork profile manually."
    else
        sudo install -m644 "$work/$config" "$path"
    fi
done
sudo cmake --install "$work/desktop"
sudo systemctl daemon-reload
sudo systemctl restart owlyd

toggles_dir="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/caelestia/modules/utilities/cards"
toggle_patch="$root/contrib/frost-desktop/caelestia/airdrop-toggle.patch"
if [[ -f "$toggles_dir/Toggles.qml" ]]; then
    if rg -q 'roleValue: "airdrop"' "$toggles_dir/Toggles.qml" 2>/dev/null ||
        patch --batch --reverse --dry-run -s -d "$toggles_dir" -p1 < "$toggle_patch" >/dev/null 2>&1; then
        echo 'Caelestia AirDrop toggle already present.'
    elif patch --batch --forward --dry-run -s -d "$toggles_dir" -p1 < "$toggle_patch" >/dev/null 2>&1; then
        backup=$(mktemp "$toggles_dir/Toggles.qml.before-airdrop.XXXXXX")
        cp -p -- "$toggles_dir/Toggles.qml" "$backup"
        patch --batch --forward -d "$toggles_dir" -p1 < "$toggle_patch"
        printf 'Caelestia toggle installed. Reload the shell. Backup: %s\n' "$backup"
    else
        echo 'Caelestia layout differs. See contrib/frost-desktop/README.md to add the toggle manually.'
    fi
fi
if [[ $dolphin == ON ]]; then
    echo 'Reopen Dolphin for Share → Send with AirDrop…'
else
    echo 'Dolphin is absent. Installed the picker without its Share plugin.'
fi
echo 'Launch frost-airdrop-ui to send or receive.'
owly doctor
