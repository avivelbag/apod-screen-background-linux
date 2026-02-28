#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_NAME="apod-wallpaper"
USER_SYSTEMD_DIR="$HOME/.config/systemd/user"

echo "Installing APOD Wallpaper Switcher systemd service..."

mkdir -p "$USER_SYSTEMD_DIR"

if [ ! -f "$SCRIPT_DIR/download_and_switch_wallpaper_apod.sh" ]; then
    echo "Error: download_and_switch_wallpaper_apod.sh not found in $SCRIPT_DIR"
    exit 1
fi

chmod +x "$SCRIPT_DIR/download_and_switch_wallpaper_apod.sh"

sed "s|/home/avivelbag/Documents/git/apod_wallpaper_switcher|$SCRIPT_DIR|g; s|User=avivelbag||g" \
    "$SCRIPT_DIR/$SERVICE_NAME.service" > "$USER_SYSTEMD_DIR/$SERVICE_NAME.service"

cp "$SCRIPT_DIR/$SERVICE_NAME.timer" "$USER_SYSTEMD_DIR/$SERVICE_NAME.timer"

systemctl --user daemon-reload

systemctl --user enable "$SERVICE_NAME.timer"
systemctl --user start "$SERVICE_NAME.timer"

echo "Installation complete!"
echo ""
echo "Service status:"
systemctl --user status "$SERVICE_NAME.timer" --no-pager || true
echo ""
echo "To check timer schedule:"
echo "  systemctl --user list-timers $SERVICE_NAME.timer"
echo ""
echo "To run the wallpaper switcher immediately:"
echo "  systemctl --user start $SERVICE_NAME.service"
echo ""
echo "To view logs:"
echo "  journalctl --user -u $SERVICE_NAME.service"
echo ""
echo "To uninstall, run: ./uninstall.sh"