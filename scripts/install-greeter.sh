#!/usr/bin/env bash

# Helios login screen installer.
# Copies the greetd configuration into system directories, so it needs root:
#   sudo ./scripts/install-greeter.sh
# greetd only reads its configuration when it starts. This script does not restart
# it, because that would end the current session, so a reboot is needed.

set -euo pipefail

SOURCE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../system/greetd" && pwd)"
CONFIG="/etc/greetd/config.toml"
BACKUP="$CONFIG.pre-helios"
PAM="/etc/pam.d/greetd"
PAM_BACKUP="/etc/greetd/pam-greetd.pre-helios"

if [[ "$EUID" -ne 0 ]]; then
    echo "Error: Run this script with sudo."
    exit 1
fi

for program in greetd tuigreet; do
    if ! command -v "$program" >/dev/null 2>&1; then
        echo "Error: $program is not installed."
        exit 1
    fi
done

# Keep the original configuration; never overwrite an existing backup.
if [[ -f "$CONFIG" && ! -e "$BACKUP" ]]; then
    cp -p "$CONFIG" "$BACKUP"
    echo "Backed up the current configuration to $BACKUP"
fi

install -Dm755 "$SOURCE_DIR/helios-greeter" /usr/local/bin/helios-greeter
install -Dm644 "$SOURCE_DIR/config.toml" "$CONFIG"

# Unlock GNOME Keyring with the login password. The leading "-" and "optional"
# mean that logging in still works if the module fails or is removed.
if [[ -f "$PAM" ]] && ! grep -q "pam_gnome_keyring.so" "$PAM"; then
    [[ -e "$PAM_BACKUP" ]] || cp -p "$PAM" "$PAM_BACKUP"
    updated="$(awk '
        /^-?auth[[:space:]]/ { last_auth = NR }
        { lines[NR] = $0 }
        END {
            for (i = 1; i <= NR; i++) {
                print lines[i]
                if (i == last_auth) print "-auth      optional     pam_gnome_keyring.so"
            }
            print "-session   optional     pam_gnome_keyring.so auto_start"
        }' "$PAM")"
    printf '%s\n' "$updated" > "$PAM"
    echo "Enabled keyring unlocking in $PAM (backup: $PAM_BACKUP)"
fi

echo "Installed. Reboot to see the new login screen; logging out is not enough."
echo "To undo: sudo mv $BACKUP $CONFIG, then reboot."
