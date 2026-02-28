#!/bin/bash

set -e

SERVICE_NAME="apod-wallpaper"
USER_SYSTEMD_DIR="$HOME/.config/systemd/user"

echo "Uninstalling APOD Wallpaper Switcher systemd service..."

systemctl --user stop "$SERVICE_NAME.timer" 2>/dev/null || true
systemctl --user stop "$SERVICE_NAME.service" 2>/dev/null || true

systemctl --user disable "$SERVICE_NAME.timer" 2>/dev/null || true

rm -f "$USER_SYSTEMD_DIR/$SERVICE_NAME.service"
rm -f "$USER_SYSTEMD_DIR/$SERVICE_NAME.timer"

systemctl --user daemon-reload

echo "Uninstallation complete!"
echo ""
echo "Note: Wallpaper images in ~/Pictures/apod/ have been preserved."
echo "Remove them manually if desired: rm -rf ~/Pictures/apod/"