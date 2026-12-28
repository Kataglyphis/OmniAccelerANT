# Install and update ObservANT

For Raspberry Pi OS, Debian and Ubuntu on arm64 and amd64. What it does once it runs:
[The ObservANT package](observant.md).

## A new camera in four steps

1. Set up the board, copy your SSH key to it and attach the camera.
2. On the board, fetch the newest package and check it:

   ```bash
   v=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/Kataglyphis/OmniAccelerANT/releases/latest | sed 's|.*/tag/v||')
   arch=$(dpkg --print-architecture)
   base=https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v$v
   curl -fsSLO "$base/omni-observant_${v}_${arch}.deb" && curl -fsSLO "$base/SHA256SUMS"
   sha256sum --check --ignore-missing SHA256SUMS
   ```

3. `sudo apt install ./omni-observant_${v}_${arch}.deb`. With a firewall, also `sudo ufw allow OmniObservANT`.
4. Open `http://<host>.local:8080/`, turn the picture upright with ⟲ and ⟳, and name the camera on the Settings page.

It starts at every boot and updates itself every night.

Steps 2 and 3 also work [with apt](install.md#with-apt), as `sudo apt install omni-observant`. The nightly update stays
on beside it: only that one checks the camera afterwards and puts a bad release back.

## Which package

| Package | For | Starts |
| --- | --- | --- |
| `.deb` | Debian, Ubuntu, Raspberry Pi OS | At boot |
| Tarball, `--install --user` | The same without `sudo` | At boot |
| AppImage, `--install` | Any other Linux with systemd | At boot |
| Flatpak | A desktop, USB cameras only | When you sign in |

riscv64 has no released package. Build it on the board ([how](observant-packaging.md)).

### Without sudo

The user must be in the `video` group. `v`, `arch` and `base` come from step 2.

```bash
curl -fsSLO "$base/omni-observant-${v}-linux-${arch}.tar.gz"
sha256sum --check --ignore-missing SHA256SUMS
tar -xzf "omni-observant-${v}-linux-${arch}.tar.gz"
./omni-observant/observant --install --user
```

It refuses to run as root or beside a system-wide install. To change to the `.deb` later, run
`~/.local/opt/omni-observant/observant --uninstall --user`, install the `.deb`, and copy `settings.json` and
`visits.json` to `/var/lib/omni-observant/` for the user `omni-observant`.

### The AppImage

Started plainly it runs in the foreground as you. `sudo ./omni-observant-<version>-<arch>.AppImage --install` installs the
same service as the `.deb`, and a newer one upgrades it. It refuses beside the `.deb`. Without FUSE, set
`APPIMAGE_EXTRACT_AND_RUN=1`.

### The Flatpak

`flatpak install ./omni-observant-<version>-<arch>.flatpak`, then `flatpak run org.kataglyphis.omni-observant`. From then on
it starts when you sign in. To switch that off:
`flatpak run --command=omni-observant org.kataglyphis.omni-observant --autostart off`. It cannot use a Raspberry Pi camera.

## Where things are

| | System install | User install |
| --- | --- | --- |
| Program | `/opt/omni-observant` | `~/.local/opt/omni-observant` |
| Settings | `/etc/omni-accelerant/observant.toml` | `~/.config/omni-observant/observant.toml` |
| Visits, pictures, page settings | `/var/lib/omni-observant` | `~/.local/state/omni-observant` |
| Service | `omni-observant.service` | the same, with `systemctl --user` |

- The settings file documents every setting. `omni-observant --print-config` shows those in effect.
- An upgrade never changes the settings file. Only root and the service may read it, because `notify_url` can hold a secret.
- **Start by hand:** `OMNI_OBSERVANT_AUTOSTART=0` at the first install of the `.deb`, `--no-autostart` for the others. Later:
  `sudo systemctl disable --now omni-observant`. Upgrades keep the choice.
- **Remove:** `sudo apt remove omni-observant`, or `purge` to drop the settings too. For the others
  `omni-observant --uninstall`, with `--purge`.

## Updates from the releases

`omni-observant-update.timer` runs every night around 03:30. It installs the newest release when it is newer and its
checksum fits, and restarts the service.

**A bad release is put back.** After an update the updater waits up to 90 s for `/healthz` to say `ok`. If that does not
come, or the package does not install, it installs the old version again and skips the bad one from then on. A camera that was not `ok` before is not
judged. To try a skipped version again, delete `/var/lib/omni-observant-update/skipped-version` (user install:
`~/.local/state/omni-observant/skipped-version`).

| To | Run |
| --- | --- |
| Update now | `sudo systemctl start omni-observant-update.service` |
| See what it did | `journalctl -u omni-observant-update` |
| Switch it off | `sudo systemctl disable --now omni-observant-update.timer` |

A user install uses the same names with `systemctl --user`. The board's own system updates are not part of this.
