# Proton VPN (WireGuard) for Omarchy

An Omarchy (Quattro / 4.x) shell plugin that drives Proton VPN through your own
WireGuard configs and `wg-quick` — no Proton CLI, no GUI app.

**Why WireGuard instead of the official CLI?** On the Proton **Free** plan the
official `proton-vpn-cli` refuses any `--country`, `--city`, or server argument
(`RequiresHigherTierError`: *"Location selection is not available on the free
plan"*). Proton's website, however, lets free accounts download WireGuard
configs for any free server. Drop those configs in `/etc/wireguard` and this
widget lets you pick a country from the bar. Paid accounts work the same way.

If you have a paid plan and want the CLI's richer features (NetShield, kill
switch, per-city picks without pre-downloading configs), use
[nameless312/protonvpn-plugin-omarchy](https://github.com/nameless312/protonvpn-plugin-omarchy)
instead — this plugin deliberately mirrors its UI.

## Features

- Monochrome Proton VPN mark drawn natively (`ProtonIcon.qml`) so it follows your theme like the other bar icons; slashed when disconnected, tooltip shows the active server
- Left click: panel · right click: toggle last-used tunnel · middle click: refresh
- Panel: current server, country flag, endpoint; live uptime, tunnel IP,
  download/upload rate and totals
- Searchable list of your configs labeled by country and Proton server name
  (`🇺🇸 United States — US-FREE#58 · omarchy-US`)
- Switching tunnels tears the current one down first, in one step
- Desktop notifications on connect/disconnect/error
- Remembers the last tunnel you used

## Requirements

- Omarchy 4.x (Quattro shell)
- `wireguard-tools`, `libnotify`, `iproute2`, `bash` (standard on Omarchy)
- Your user in the `wheel` group
- Proton VPN WireGuard configs in `/etc/wireguard/*.conf`

## Install

### 1. System setup (once)

```sh
git clone https://github.com/lajosdeme/protonvpn-omarchy-wg.git
cd protonvpn-omarchy-wg
./install.sh
```

The script:

- installs `wireguard-tools` / `libnotify` if missing
- writes `/etc/sudoers.d/wg-quick` so `wheel` can run `/usr/bin/wg-quick`
  without a password (that is the only command it grants)
- sets `/etc/wireguard` to `root:wheel 750` and the configs to `640`, so the
  widget can read server names while private keys stay hidden from other users

### 2. Get configs

1. Sign in at <https://account.protonvpn.com/downloads>
2. **WireGuard configuration** → platform **GNU/Linux** → pick servers → download
3. Install them:

```sh
sudo install -o root -g wheel -m 640 ~/Downloads/*.conf /etc/wireguard/
```

Name them however you like (`omarchy-US.conf`, `nl-1.conf`, ...); the widget
reads the country from the Proton server comment inside the file.

### 3. Add the plugin

```sh
omarchy plugin add https://github.com/lajosdeme/protonvpn-omarchy-wg.git --enable
```

Move it around with `omarchy bar move io.github.lajosdeme.protonvpn-wireguard --section right`.

## Settings

Per-widget settings live in `~/.config/omarchy/shell.json` on the widget entry:

| Key                  | Default          | Meaning                                    |
|----------------------|------------------|--------------------------------------------|
| `configDir`          | `/etc/wireguard` | Directory scanned for `*.conf`             |
| `refreshIntervalSec` | `15`             | Status poll interval while the panel is closed |

## Security notes

- The plugin runs unsandboxed inside `omarchy-shell` like every Omarchy plugin.
  Review `Panel.qml` and `Model.js` before enabling.
- Every subprocess is an argv vector. The two bash snippets are constant
  strings that read inputs only from positional parameters.
- Only comment lines and `Endpoint` are read from your configs. Private keys
  never leave the files.
- The only privileged command is `sudo -n wg-quick up|down <name>`.

## Development

```sh
node --test tests/model.test.js   # unit tests for Model.js
omarchy plugin validate .   # manifest check
ln -s "$PWD" ~/.config/omarchy/plugins/io.github.lajosdeme.protonvpn-wireguard
omarchy restart shell        # symlinked dirs are not hot-reloaded; restart after edits
omarchy plugin enable io.github.lajosdeme.protonvpn-wireguard
```

## Credits

UI structure and the tunnel-stats helpers follow
[nameless312/protonvpn-plugin-omarchy](https://github.com/nameless312/protonvpn-plugin-omarchy) (MIT).
The original waybar/WireGuard approach came from
[rulonder's Omarchy discussion](https://github.com/basecamp/omarchy/discussions/1366).

## License

MIT — see [LICENSE](LICENSE).
