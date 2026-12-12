#!/bin/bash
# Prizde: yuksek yenileme hizi + Keep Redraw acik.
# Pilde : ~60Hz + Keep Redraw kapali (60Hz'de titreme olmaz, pil korunur).
# On AC: high refresh + Keep Redraw on. On battery: ~60Hz + Keep Redraw off.
#
# Istege bagli ayar / optional overrides: ~/.config/refresh-by-power.conf
#   HIGH_MODE=3072x1920@165.002
#   LOW_MODE=3072x1920@60.001
EXT=keep-redraw@local
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/refresh-by-power.conf"
last=""

internal_connector() {
    for s in /sys/class/drm/card*-eDP-*/status; do
        [[ $(cat "$s") == connected ]] && { basename "$(dirname "$s")" | sed 's/^card[0-9]*-//'; return; }
    done
}

external_connected() {
    for s in /sys/class/drm/card*-*/status; do
        [[ $s == *eDP* ]] && continue
        [[ $(cat "$s") == connected ]] && return 0
    done
    return 1
}

# Dahili ekranin mevcut cozunurlugundeki (VRR olmayan) modlar
modes_for_current_res() {
    local cur res
    cur=$(gdctl show 2>/dev/null | awk '/Current mode/{getline; gsub(/.*──/,""); print; exit}')
    res=${cur%@*}
    gdctl show -v 2>/dev/null | grep -oE "${res}@[0-9.]+(\+vrr)?" | grep -v '+vrr' | sort -u
}

pick_modes() {
    [[ -f $CONF ]] && source "$CONF"
    local list; list=$(modes_for_current_res)
    [[ -z $HIGH_MODE ]] && HIGH_MODE=$(echo "$list" | sort -t@ -k2 -g | tail -1)
    [[ -z $LOW_MODE ]] && LOW_MODE=$(echo "$list" | awk -F@ '{d=$2-60; if(d<0)d=-d; print d, $0}' | sort -g | head -1 | cut -d' ' -f2)
}

apply() {
    if external_connected; then last=""; return; fi
    local want
    if [[ $(gdbus call --system --dest org.freedesktop.UPower --object-path /org/freedesktop/UPower \
          --method org.freedesktop.DBus.Properties.Get org.freedesktop.UPower OnBattery) == *true* ]]; then
        want=bat
    else
        want=ac
    fi
    [[ $want == "$last" ]] && return
    local con scale cmode mode
    con=$(internal_connector); [[ -z $con ]] && return
    pick_modes
    [[ $want == bat ]] && mode=$LOW_MODE || mode=$HIGH_MODE
    [[ -z $mode ]] && return
    scale=$(gdctl show 2>/dev/null | awk '/Scale:/{print $NF; exit}')
    cmode=$(grep -oP '(?<=<colormode>)[^<]+' "${XDG_CONFIG_HOME:-$HOME/.config}/monitors.xml" 2>/dev/null | head -1)
    # -P kullanilmaz: GNOME'un "degisiklikleri koru" penceresi cikmasin
    [[ $want == bat ]] && gnome-extensions disable "$EXT"
    gdctl set -L --primary --scale "${scale:-1}" -M "$con" --mode "$mode" ${cmode:+--color-mode "$cmode"} || return
    [[ $want == ac ]] && gnome-extensions enable "$EXT"
    last=$want
    echo "guc durumu / power: $want -> $mode"
}

if [[ $1 == --dry-run ]]; then
    pick_modes; echo "connector=$(internal_connector) high=$HIGH_MODE low=$LOW_MODE"; exit 0
fi

until gdctl show >/dev/null 2>&1; do sleep 2; done
apply
gdbus monitor --system --dest org.freedesktop.UPower --object-path /org/freedesktop/UPower |
while read -r _; do apply; done
