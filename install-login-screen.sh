#!/bin/bash
# Optional: run the login screen (GDM) at your current refresh rate and enable
# Keep Redraw there too. Debian/Ubuntu GDM layout only.
#   sudo ./install-login-screen.sh              install
#   sudo ./install-login-screen.sh --uninstall  remove
set -e
[[ $EUID -eq 0 ]] || { echo "Run with sudo."; exit 1; }
cd "$(dirname "$0")"

EXT=keep-redraw@local
SYS_EXT=/usr/share/gnome-shell/extensions/$EXT
GDM_DCONF=/usr/share/gdm/dconf/95-keep-redraw
GDM_HOME=$(getent passwd gdm | cut -d: -f6)
GEN=/usr/share/gdm/generate-config

[[ -n $GDM_HOME && -x $GEN ]] || { echo "Debian/Ubuntu GDM not found."; exit 1; }

if [[ $1 == --uninstall ]]; then
    rm -rf "$SYS_EXT" "$GDM_DCONF" "$GDM_HOME/.config/monitors.xml" "$GDM_HOME"/seat*/config/monitors.xml
    "$GEN"
    echo "Removed. Takes effect after reboot."
    exit 0
fi

USER_HOME=$(getent passwd "${SUDO_USER:?Run with sudo from your user account}" | cut -d: -f6)
[[ -f $USER_HOME/.config/monitors.xml ]] || { echo "No monitors.xml for $SUDO_USER. Set the refresh rate in Settings first."; exit 1; }

# 1. System-wide copy of the extension (the login screen cannot see ~/.local)
install -d "$SYS_EXT"
install -m 644 "$EXT"/* "$SYS_EXT"/

# 2. Enable it in the login screen's settings
printf "[org/gnome/shell]\nenabled-extensions=['%s']\n" "$EXT" > "$GDM_DCONF"
"$GEN"

# 3. Give the login screen the same display configuration as the user.
#    Older GDM: greeter runs as "gdm" with config in $GDM_HOME/.config.
#    Newer GDM: greeter runs as a dynamic user per seat with config in
#    $GDM_HOME/seatN/config.
install -d -o gdm -g gdm "$GDM_HOME/.config"
install -m 644 -o gdm -g gdm "$USER_HOME/.config/monitors.xml" "$GDM_HOME/.config/monitors.xml"
for dir in "$GDM_HOME"/seat*/config; do
    [[ -d $dir ]] || continue
    owner=$(stat -c %u "$dir")
    install -m 644 -o "$owner" -g "$(stat -c %g "$dir")" "$USER_HOME/.config/monitors.xml" "$dir/monitors.xml"
    echo "Display config copied to $dir"
done

echo "Installed. Takes effect after reboot."
