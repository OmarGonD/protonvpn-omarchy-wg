#!/usr/bin/env bash
# Reverts everything install.sh changed on the system:
#   - brings down any WireGuard tunnel the widget may have left up
#   - removes the passwordless sudoers rule and the privileged helper
# It leaves /etc/wireguard and your configs in place (root:wheel 750/640 is a
# hardening you probably want to keep) and does not remove the plugin from
# Omarchy; do that with:
#   omarchy plugin remove io.github.lajosdeme.protonvpn-wireguard
set -euo pipefail

HELPER_DIR=/usr/local/lib/protonvpn-omarchy-wg
HELPER="$HELPER_DIR/protonvpn-wg-toggle"
SUDOERS_FILE=/etc/sudoers.d/protonvpn-omarchy-wg
LEGACY_SUDOERS_FILE=/etc/sudoers.d/wg-quick

info() { printf '\033[0;34m[INFO]\033[0m %s\n' "$*"; }
ok() { printf '\033[0;32m[OK]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[WARN]\033[0m %s\n' "$*"; }

[[ $EUID -eq 0 ]] && { echo "Run as your normal user; sudo is used where needed." >&2; exit 1; }

info "Bringing down active WireGuard tunnels..."
mapfile -t active < <(ip -j link show type wireguard 2>/dev/null | jq -r '.[] | select(.ifname) | .ifname')
for iface in "${active[@]}"; do
  if [[ -x $HELPER ]] && sudo -n "$HELPER" down "$iface" 2>/dev/null; then
    ok "brought down $iface"
  elif sudo wg-quick down "$iface"; then
    ok "brought down $iface"
  else
    warn "could not bring down $iface — run: sudo wg-quick down $iface"
  fi
done
(( ${#active[@]} == 0 )) && ok "no tunnels were up"

info "Removing the sudoers rule..."
if [[ -f $SUDOERS_FILE ]]; then
  sudo rm -f "$SUDOERS_FILE"
  ok "removed $SUDOERS_FILE"
else
  ok "$SUDOERS_FILE was not present"
fi
if [[ -f $LEGACY_SUDOERS_FILE ]] && sudo grep -q 'wg-quick' "$LEGACY_SUDOERS_FILE"; then
  warn "$LEGACY_SUDOERS_FILE (from an earlier version) still grants wg-quick directly:"
  sudo cat "$LEGACY_SUDOERS_FILE" | sed 's/^/    /'
  read -r -p "Remove it too? [y/N] " reply
  if [[ $reply == [yY]* ]]; then
    sudo rm -f "$LEGACY_SUDOERS_FILE"
    ok "removed $LEGACY_SUDOERS_FILE"
  fi
fi

info "Removing the privileged helper..."
if [[ -d $HELPER_DIR ]]; then
  sudo rm -rf "$HELPER_DIR"
  ok "removed $HELPER_DIR"
else
  ok "$HELPER_DIR was not present"
fi

if sudo -n "$HELPER" up x &>/dev/null || sudo -n /usr/bin/wg-quick --help &>/dev/null; then
  warn "something still grants passwordless WireGuard access — inspect /etc/sudoers.d/"
else
  ok "no passwordless WireGuard access remains"
fi

echo
ok "System changes reverted. /etc/wireguard and its configs were left as they are."
echo "  Remove the widget with: omarchy plugin remove io.github.lajosdeme.protonvpn-wireguard"
