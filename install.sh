#!/bin/bash
set -e
cd "$(dirname "$0")"
EXT=keep-redraw@local
mkdir -p ~/.local/share/gnome-shell/extensions ~/.local/bin ~/.config/systemd/user
cp -r "$EXT" ~/.local/share/gnome-shell/extensions/
install -m 755 refresh-by-power.sh ~/.local/bin/refresh-by-power.sh

# Uzantiyi bir sonraki oturumda etkinlestir / enable on next login
if ! gnome-extensions enable "$EXT" 2>/dev/null; then
    cur=$(gsettings get org.gnome.shell enabled-extensions)
    case "$cur" in
        *"'$EXT'"*) ;;
        "@as []"|"[]") gsettings set org.gnome.shell enabled-extensions "['$EXT']" ;;
        *) gsettings set org.gnome.shell enabled-extensions "${cur%]}, '$EXT']" ;;
    esac
fi

if [[ $1 != --no-power-service ]]; then
    cp systemd/refresh-by-power.service ~/.config/systemd/user/
    systemctl --user daemon-reload
    systemctl --user enable refresh-by-power.service
fi
echo "Kuruldu. Oturumu kapatip acin. / Installed. Log out and back in."
