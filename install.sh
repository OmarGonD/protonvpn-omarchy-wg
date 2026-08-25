#!/usr/bin/env bash
# One-time system setup for the Proton VPN (WireGuard) Omarchy plugin.
#
#   1. Installs wireguard-tools and libnotify if missing.
#   2. Lets members of `wheel` run wg-quick without a password, so the bar
#      widget can bring tunnels up/down without a prompt.
#   3. Makes /etc/wireguard readable by `wheel` only (root:wheel, 750/640),
#      so the widget can list configs and read server names while private
#      keys stay hidden from other users.
#
# The plugin itself is installed separately:
#   omarchy plugin add https://github.com/lajosdeme/protonvpn-omarchy-wg.git --enable
set -euo pipefail

CONFIG_DIR="${1:-/etc/wireguard}"

info() { printf '\033[0;34m[INFO]\033[0m %s\n' "$*"; }
ok() { printf '\033[0;32m[OK]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }
die() { printf '\033[0;31m[ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] && die "Run as your normal user, not root (sudo is used where needed)."
id -nG "$USER" | tr ' ' '\n' | grep -qx wheel || die "$USER is not in the wheel group. Run: sudo usermod -aG wheel $USER, then log out and back in."

info "Checking packages..."
missing=()
for pkg in wireguard-tools libnotify; do
  pacman -Qi "$pkg" &>/dev/null || missing+=("$pkg")
done
if ((${#missing[@]})); then
  sudo pacman -S --needed --noconfirm "${missing[@]}"
fi
ok "wireguard-tools and libnotify present"

info "Configuring passwordless wg-quick for wheel..."
sudo install -m 0440 /dev/stdin /etc/sudoers.d/wg-quick <<'EOF'
# Installed by protonvpn-omarchy-wg: let wheel toggle WireGuard tunnels without a password.
%wheel ALL=(ALL) NOPASSWD: /usr/bin/wg-quick
EOF
sudo visudo -cf /etc/sudoers.d/wg-quick >/dev/null || { sudo rm -f /etc/sudoers.d/wg-quick; die "sudoers syntax check failed"; }
ok "/etc/sudoers.d/wg-quick installed"

info "Setting permissions on $CONFIG_DIR..."
sudo mkdir -p "$CONFIG_DIR"
sudo chown root:wheel "$CONFIG_DIR"
sudo chmod 750 "$CONFIG_DIR"
shopt -s nullglob
confs=("$CONFIG_DIR"/*.conf)
if ((${#confs[@]})); then
  sudo chown root:wheel "${confs[@]}"
  sudo chmod 640 "${confs[@]}"
  ok "${#confs[@]} config(s) set to root:wheel 640"
else
  warn "No .conf files in $CONFIG_DIR yet."
  echo "  Download WireGuard configs at https://account.protonvpn.com/downloads (platform: GNU/Linux),"
  echo "  then: sudo install -o root -g wheel -m 640 ~/Downloads/*.conf $CONFIG_DIR/"
fi

info "Verifying..."
if sudo -n wg-quick --help &>/dev/null; then
  ok "sudo -n wg-quick works without a password"
else
  warn "sudo -n wg-quick still prompts. Log out and back in, then re-check with: sudo -n wg-quick --help"
fi
ls "$CONFIG_DIR" >/dev/null && ok "$CONFIG_DIR is readable by $USER"

echo
ok "System setup done. Now install the widget:"
echo "  omarchy plugin add https://github.com/lajosdeme/protonvpn-omarchy-wg.git --enable"
