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

echo "Installed. Reboot to see the new login screen; logging out is not enough."
echo "To undo: sudo mv $BACKUP $CONFIG, then reboot."
