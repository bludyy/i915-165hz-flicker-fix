#!/bin/bash
EXT=keep-redraw@local
systemctl --user disable --now refresh-by-power.service 2>/dev/null
rm -f ~/.config/systemd/user/refresh-by-power.service ~/.local/bin/refresh-by-power.sh
systemctl --user daemon-reload
gnome-extensions disable "$EXT" 2>/dev/null
rm -rf ~/.local/share/gnome-shell/extensions/$EXT
echo "Kaldirildi. Oturumu kapatip acin. / Removed. Log out and back in."
