# AirDrop on Arch with the MT7921

Tested on Arch Linux (7.3.11-arch1-2), PCI ID `14c3:7961`, stock
`mt7921e`, NetworkManager, hostapd and an iPhone. This branch builds on
the PAE workaround from [upstream PR 149](https://github.com/t4t5/owly/pull/149).
## What this fork adds

- **Shared mode:** AirDrop runs a hidden AP on the station’s channel. A gateway that ignores IPv4 ping no longer blocks this mode.
- **Direct mode:** If the station has no Wi-Fi association, Owly picks an allowed channel and starts its own hidden AP. No router or internet connection is needed for the transfer.
- **Stock driver:** The local profile uses the 54 Mbps basic rate for 5 GHz PAE injection. That is a radio rate, not file throughput.

Frost’s ASUS ROG Strix G513QY uses the built-in MT7921 and the stock Arch Wi-Fi driver. The desktop setup also has a local PySide6 picker, Dolphin’s **Share → Send with AirDrop…**, and a Caelestia quick toggle. The fork includes these in the optional [desktop integration](../contrib/frost-desktop/README.md).

## Install on Arch

Use the [one-command installer](../README.md#install-the-fork-on-arch) for a fresh
Arch setup or a regular upstream `owly` package without custom configuration.
It installs the fork under the same Arch package name, so it replaces the stock
package. A later upgrade from another package source can replace the fork again.
Rerun the installer from the updated fork to restore this build.

For a custom system or a radio-only install, build the Arch package manually:

```sh
sudo pacman -S --needed base-devel git hostapd
git clone --branch frost/mt7921-airdrop https://github.com/ilyasmohaimel/owly.git
cd owly/packaging/arch/owly
makepkg -si
```

If you already have a custom Owly package or service override, inspect `systemctl cat owlyd` first and back up `/etc/owly`. Check that the service starts the fork’s daemon rather than an older override. Use `iw dev` to identify your station interface.

## Configure

Add this device override in `/etc/owly/drivers.toml`:

```toml
[devices."14c3:7961"]
status = "untested"
mode = "shared"
mt76_pm_off = true
channels = [149, 44, 6]
tx_rate = "mcs4"
tx_pae_fixrate = true
tx_noack = false
```

Example `/etc/owly/radio.toml`:

```toml
station = "wlp5s0"
allow_untested = true
reconnect_after = false
tx_amsdu = false
channels = [149, 44, 6]
```

Replace `wlp5s0` with your interface. Set `country` to your actual regulatory country if needed for direct mode. Frost’s configuration uses `CN`. Restart an already-running daemon after editing the profile.

```sh
sudo systemctl restart owlyd
owly doctor
```

On a compatible 5 GHz association, AirDrop uses the same channel without
requiring an IPv4 gateway to answer ping. When disconnected, the radio can
run its own hidden AP. Keep Wi-Fi enabled. Channel 149 was tested in both
modes. No custom kernel module is required.

## Send and receive

Hold `owly radio up` in one terminal. In another, use
`owly receive --dir ~/Downloads/AirDrop` or `owly send --to "iPhone" -- FILE`
with the actual receiver name. Enable Everyone for 10 Minutes on the iPhone
for discovery as needed.


## If discovery fails

- Keep Wi-Fi enabled. For shared mode, check that the connected AP is on a supported 5 GHz channel. Channel 149 is the one verified on this card.
- If you want direct mode, disconnect from the Wi-Fi network with NetworkManager and leave the radio enabled. Restart the AirDrop session after switching modes.
- Check `journalctl -u owlyd -b` for an unavailable channel, missing hostapd or radio startup error. Confirm the iPhone is awake and available for AirDrop.
