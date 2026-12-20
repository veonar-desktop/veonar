#!/usr/bin/env bash
# Tries the login screen with the real greetd, PAM and "greeter" user on a spare virtual
# terminal. Your normal login (greetd.service, /etc/greetd) is not touched.
#
#   sudo core/greeter/test-on-spare-screen.sh          the login screen
#   sudo core/greeter/test-on-spare-screen.sh --break  broken on purpose: tuigreet must appear
#
# A correct password opens a small "login worked" screen instead of Hyprland, because uwsm
# refuses a second Hyprland for the same user. It returns to your desktop by itself after
# 3 minutes; Ctrl+Alt+F1 (or F2...) goes back at any time.
set -euo pipefail

vt=8
limit=180
unit=veonar-greeter-test

die() { echo "error: $*" >&2; exit 1; }
[[ $EUID -eq 0 && -n ${SUDO_USER:-} ]] || die "run it with sudo, from your desktop"
[[ ${1:-} == '' || ${1:-} == --break ]] || die "unknown option $1"
id greeter >/dev/null 2>&1 || die "user greeter is missing (package greetd)"
! systemctl is-active --quiet "$unit" || die "a test is already running: systemctl stop $unit"
! fuser -s "/dev/tty$vt" 2>/dev/null || die "tty$vt is in use"

repo=$(realpath "$(dirname "$0")/../..")
back=$(fgconsole)
since=$(date '+%F %T')
tmp=$(mktemp -d /run/veonar-greeter-test.XXXXXX)

cleanup() {
    trap - EXIT INT TERM
    systemctl stop "$unit" 2>/dev/null || true
    systemctl reset-failed "$unit" 2>/dev/null || true
    chvt "$back" || true
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# A copy, because the greeter user can't read your home folder.
chmod 755 "$tmp"
mkdir "$tmp/greeter"
cp -L "$repo"/core/greeter/*.{qml,lua,png} "$tmp/greeter/"
install -m 755 "$repo/bin/veonar-greeter" "$tmp/veonar-greeter"
chmod -R a+rX "$tmp/greeter"
if [[ ${1:-} == --break ]]; then echo 'broken on purpose {' >> "$tmp/greeter/shell.qml"; fi

install -d -o greeter -g greeter "$tmp/tuigreet"    # tuigreet must not remember the test
install -d -o "$SUDO_USER" "$tmp/result"

cat > "$tmp/session" <<EOF
#!/bin/bash
{ id; echo "tty: \$(tty)  session: \${XDG_SESSION_ID:-none}  runtime: \${XDG_RUNTIME_DIR:-none}"; } > $tmp/result/login
clear
printf '\n  Login worked: you are %s.\n\n  Press Enter to go back to your desktop.\n' "\$(id -un)"
read -r
touch $tmp/result/finished
sleep 10
EOF
chmod 755 "$tmp/session"

# The real config, pointed at the copies above.
sed -e "s|^vt = .*|vt = $vt|" \
    -e "s|/usr/local/bin/veonar-greeter|env VEONAR_GREETER_DIR=$tmp/greeter VEONAR_GREETER_SESSION=$tmp/session $tmp/veonar-greeter|" \
    -e "s|uwsm start hyprland.desktop|$tmp/session|" \
    "$repo/conf/greetd/config.toml" > "$tmp/config.toml"
grep -q "$tmp/veonar-greeter" "$tmp/config.toml" || die "conf/greetd/config.toml doesn't start veonar-greeter"

echo "Switching to the login screen on tty$vt. Back at any time: Ctrl+Alt+F$back"
systemd-run --quiet --collect --unit="$unit" \
    -p KeyringMode=shared -p SendSIGHUP=yes -p IgnoreSIGPIPE=no -p TimeoutStopSec=8 \
    -p RuntimeMaxSec=$((limit + 30)) -p BindPaths="$tmp/tuigreet:/var/cache/tuigreet" \
    greetd --config "$tmp/config.toml"

outcome="no login within $limit seconds"
end=$((SECONDS + limit))
while (( SECONDS < end )); do
    if [[ -e $tmp/result/finished ]]; then outcome='login worked'; break; fi
    if ! systemctl is-active --quiet "$unit"; then outcome='greetd stopped by itself'; break; fi
    sleep 0.2
done
if [[ $outcome != 'login worked' && -s $tmp/result/login ]]; then outcome="login worked, then: $outcome"; fi

login=$(cat "$tmp/result/login" 2>/dev/null || true)
cleanup
echo
echo "Result: $outcome"
[[ -z $login ]] || echo "$login"
echo
echo "--- log ---"
journalctl --no-pager -o short --since "$since" _SYSTEMD_UNIT="$unit.service" + UNIT="$unit.service" \
    + SYSLOG_IDENTIFIER=greetd + SYSLOG_IDENTIFIER=veonar-greeter | tail -n 80
