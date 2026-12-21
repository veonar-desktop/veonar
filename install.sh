#!/usr/bin/env bash
# install.sh — turns a fresh Arch Linux into Veonar. Run it as your normal user:
#
#   curl -fsSL https://git.flouda.net/veonar/veonar/raw/branch/main/install.sh | bash
#
# It adds Veonar's package repository and its key, then `veonar-setup install` does the rest:
# it asks which optional groups you want, installs everything and sets it up.
# Options go to veonar-setup, with "bash -s --" in front when piped:
#   --with g1,g2   the optional groups, without the list to choose from
#   --yes          the suggested answer to every question
#   --dry-run      only show what would happen
set -euo pipefail

MAIN_KEY=4F98A6FA852946147257CFEED2FA34F00591F225    # as in keys/README.md
KEY_URL=https://git.flouda.net/veonar/veonar/raw/branch/main/keys/veonar.asc
REPO_CONF=/etc/pacman.d/veonar.conf
INCLUDE='Include = /etc/pacman.d/veonar*.conf'    # as in bin/veonar-setup

# Everything is in functions and starts on the last line: piped into bash, the script is read
# completely before anything runs. Questions are read from the terminal, not from the pipe.
if [[ -t 1 ]]; then
    bold=$'\e[1m' green=$'\e[32m' yellow=$'\e[33m' red=$'\e[31m' reset=$'\e[0m'
else
    bold='' green='' yellow='' red='' reset=''
fi
step() { printf '\n%s==> %s%s\n' "$bold" "$*" "$reset"; }
ok()   { printf '%s  ok%s %s\n' "$green" "$reset" "$*"; }
info() { printf '  -> %s\n' "$*"; }
warn() { printf '%s  !!%s %s\n' "$yellow" "$reset" "$*" >&2; }
die()  { printf '%s  xx%s %s\n' "$red" "$reset" "$*" >&2; exit 1; }

ask() {
    local answer
    read -r -p "  ?? $1 [Y/n] " answer < /dev/tty || die "no terminal to ask in"
    [[ ${answer:-y} =~ ^[Yy] ]]
}

checks() {
    step "Checking this computer"
    [[ $EUID -ne 0 ]] || die "run this as your normal user, not root: it uses sudo when needed"
    [[ -f /etc/arch-release ]] || die "this isn't Arch Linux"
    command -v sudo >/dev/null || die "sudo isn't installed"
    [[ -e /dev/tty ]] && : < /dev/tty || die "this needs a terminal for its questions"
    if ! ping -c1 -W3 archlinux.org >/dev/null 2>&1; then die "no internet connection (archlinux.org)"; fi
    ok "Arch Linux, as $USER, online"
    if [[ $(findmnt -no FSTYPE /) != btrfs ]]; then
        warn "the root isn't btrfs: no snapshots, and no starting into an older state"
        ask "Go on anyway?" || exit 1
    fi
    if [[ ! -d /sys/firmware/efi ]]; then warn "this computer starts in legacy BIOS mode. Veonar is only tested with UEFI"; fi
}

# The key: next to this file, or downloaded. Either way it must have the fingerprint above.
get_key() {
    local here file=$tmp/veonar.asc fingerprint
    here=$(dirname -- "${BASH_SOURCE[0]:-}" 2>/dev/null) || here=''
    if [[ -n ${BASH_SOURCE[0]:-} && -f $here/keys/veonar.asc ]]; then
        cp -- "$here/keys/veonar.asc" "$file"
    else
        curl -fsSL --proto '=https' -o "$file" "$KEY_URL" || die "could not download Veonar's key: $KEY_URL"
    fi
    mkdir -p -m 700 "$tmp/gnupg"
    fingerprint=$(gpg --homedir "$tmp/gnupg" --batch --show-keys --with-colons "$file" 2>/dev/null \
        | awk -F: '/^fpr:/ {print $10; exit}')
    [[ $fingerprint == "$MAIN_KEY" ]] || die "the downloaded key isn't Veonar's. Nothing was changed"
}

# Arch ships [multilib] as two comment lines.
add_multilib() {
    awk '
        /^#[[:space:]]*\[multilib\][[:space:]]*$/ { print "[multilib]"; in_it = 1; next }
        in_it && /^#[[:space:]]*Include/          { sub(/^#[[:space:]]*/, ""); in_it = 0 }
        { print }
    ' "$1"
}

# Before the first repository: pacman prefers the one listed first.
add_include() {
    awk -v line="$INCLUDE" '
        !done && /^[[:space:]]*\[/ && !/^[[:space:]]*\[options\]/ {
            print "# Veonar'"'"'s package repository (added by veonar-setup)"; print line; print ""; done = 1
        }
        { print }
    ' "$1"
}

# What /etc/pacman.conf becomes, written to $1
new_pacman_conf() {
    local conf=/etc/pacman.conf new=$1
    cp "$conf" "$new"
    if ! grep -qxF -- "$INCLUDE" "$new" && ! grep -qx '\[veonar\]' "$new"; then add_include "$conf" > "$new"; fi
    # Steam and Nvidia's driver need its 32-bit packages
    add_multilib "$new" > "$new.2" && mv "$new.2" "$new"
}

# --dry-run without Veonar's repository: the lists of packages come from there, so this can
# only show the first part. Needs no sudo, changes nothing.
show_first_part() {
    step "What this would change first"
    get_key
    info "let pacman trust Veonar's key, $MAIN_KEY"
    if [[ ! -f $REPO_CONF ]]; then info "write $REPO_CONF, with the repository https://repo.veonar.io/veonar"; fi
    new_pacman_conf "$tmp/pacman.conf"
    if ! cmp -s /etc/pacman.conf "$tmp/pacman.conf"; then
        info "change /etc/pacman.conf, and keep the old one as pacman.conf.veonar-bak:"
        diff -U0 /etc/pacman.conf "$tmp/pacman.conf" | grep '^[-+][^-+]' | sed 's/^/       /' || true
    fi
    info "update the system, and install veonar-keyring and veonar-conf"
    info "then veonar-setup asks for the optional groups, installs everything and sets it up"
    ok "nothing was changed"
}

add_repository() {
    local conf=/etc/pacman.conf new=$tmp/pacman.conf
    step "Veonar's package repository"
    sudo pacman-key --add "$tmp/veonar.asc" >/dev/null
    sudo pacman-key --lsign-key "$MAIN_KEY" >/dev/null
    ok "pacman trusts Veonar's key"

    # veonar-conf brings this file as a setting. Word for word as in conf/pacman.d/veonar.conf:
    # if this copy were different, pacman would keep it and leave the package's as .pacnew.
    if [[ ! -f $REPO_CONF ]]; then
        # $arch is for pacman
        # shellcheck disable=SC2016
        printf '%s\n' \
            "# Veonar's package repository. /etc/pacman.conf loads this file; veonar-setup added that line." \
            "# Only packages signed with Veonar's key are accepted." \
            '[veonar]' 'SigLevel = Required' 'Server = https://repo.veonar.io/veonar/$arch' > "$tmp/veonar.conf"
        sudo install -m 644 "$tmp/veonar.conf" "$REPO_CONF"
    fi
    new_pacman_conf "$new"
    if ! cmp -s "$conf" "$new"; then
        pacman-conf --config "$new" --repo-list | grep -qx veonar || die "pacman can't read the new $conf. Nothing was changed"
        if [[ ! -e $conf.veonar-bak ]]; then sudo cp -a "$conf" "$conf.veonar-bak"; fi
        sudo install -m 644 "$new" "$conf"
    fi
    ok "pacman.conf has Veonar's repository and [multilib] (before: $conf.veonar-bak)"
}

main() {
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    checks
    if [[ " $* " == *' --dry-run '* ]]; then
        if ! command -v veonar-setup >/dev/null; then show_first_part; exit 0; fi
        exec veonar-setup install "$@" < /dev/tty
    fi
    if ! pacman -Q veonar-conf veonar-keyring >/dev/null 2>&1; then
        cat <<'EOF'

  This installs Veonar. First it adds Veonar's package repository and its key
  to pacman, then it asks which optional groups you want, and installs and
  sets up everything. It asks before each change on the way.

EOF
        ask "Start?" || exit 0
        sudo -v || die "this needs sudo"
        get_key
        add_repository
        step "Veonar's setup"
        sudo pacman -Syu --needed --overwrite "${REPO_CONF#/}" veonar-keyring veonar-conf \
            || die "veonar-conf isn't installed. It's safe to try again"
    fi
    exec veonar-setup install "$@" < /dev/tty
}

main "$@"
