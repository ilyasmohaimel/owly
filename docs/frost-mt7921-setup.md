# AirDrop on Arch with the MT7921

Tested on Arch Linux (7.3.11-arch1-2), PCI ID `14c3:7961`, stock
`mt7921e`, NetworkManager, hostapd and an iPhone. This branch builds on
the PAE workaround from [upstream PR 149](https://github.com/t4t5/owly/pull/149).
Use the Owly daemon built from this branch with the Owly 0.5.0 client
and the upstream systemd and D-Bus integration.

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

In `/etc/owly/radio.toml`, set `station` to your Wi-Fi interface,
`allow_untested = true`, `reconnect_after = false` and `tx_amsdu = false`.
Use your actual regulatory country if specifying `country`.

On a compatible 5 GHz association, AirDrop uses the same channel without
requiring an IPv4 gateway to answer ping. When disconnected, the radio can
run its own hidden AP. Keep Wi-Fi enabled. Channel 149 was tested in both
modes. No custom kernel module is required.

Hold `owly radio up` in one terminal. In another, use
`owly receive --dir ~/Downloads/AirDrop` or `owly send --to "iPhone" -- FILE`
with the actual receiver name. Enable Everyone for 10 Minutes on the iPhone
for discovery as needed.
