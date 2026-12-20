#!/usr/bin/env bash
# install/lib.sh — shared helpers for the Veonar installer. Sourced, not run.

# ---- logging ---------------------------------------------------------------
if [[ -t 1 ]]; then
    C_BLUE=$'\e[34m' C_GREEN=$'\e[32m' C_YELLOW=$'\e[33m' C_RED=$'\e[31m' C_BOLD=$'\e[1m' C_RESET=$'\e[0m'
else
    C_BLUE='' C_GREEN='' C_YELLOW='' C_RED='' C_BOLD='' C_RESET=''
fi

step()    { printf '\n%s==> %s%s\n' "$C_BOLD" "$*" "$C_RESET"; }
info()    { printf '%s  ->%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok()      { printf '%s  ok%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn()    { printf '%s  !!%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
die()     { printf '%s  xx%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; exit 1; }

# ---- running commands ------------------------------------------------------
# run CMD...  — runs the command, or only prints it in --dry-run mode.
# Every command that changes the system must go through run().
run() {
    if [[ ${DRY_RUN:-0} -eq 1 ]]; then
        printf '%s  [dry-run]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"
    else
        "$@"
    fi
}

# install_system_file SRC DEST [MODE]  — copies a file into a root-owned location.
# An existing, different DEST is kept as DEST.veonar-bak (once; never overwritten).
# Exception: dconf compiles every file in db/*.d/, backups too, so those go to /etc/dconf/.
# MODE defaults to 644. Every file actually changed is added to CHANGED_FILES.
CHANGED_FILES=()
install_system_file() {
    local src=$1 dest=$2 mode=${3:-644} as_root=sudo backup=$2.veonar-bak
    [[ $dest == /etc/dconf/db/*.d/* ]] && backup=/etc/dconf/${dest##*/}.veonar-bak
    [[ ${DRY_RUN:-0} -eq 1 ]] && as_root=''    # dry-run never asks for sudo; root-only files may read as missing
    [[ -f $src ]] || die "missing file in repo: $src"
    if $as_root test -f "$dest" && $as_root cmp -s "$src" "$dest"; then
        ok "$dest is up to date"
        return
    fi
    if $as_root test -f "$dest" && ! $as_root test -e "$backup"; then
        run sudo cp -a "$dest" "$backup"
    fi
    run sudo install -D -m "$mode" "$src" "$dest"
    CHANGED_FILES+=("$dest")
    if [[ ${DRY_RUN:-0} -eq 1 ]]; then info "would install $dest"; else ok "installed $dest"; fi
}

# veonar_setup PART...  — the changes to other packages' files. It shows them and asks.
veonar_setup() {
    local options=()
    if (( ${DRY_RUN:-0} )); then options+=(--dry-run); fi
    if (( ${ASSUME_YES:-0} )); then options+=(--yes); fi
    "$VEONAR_DIR/bin/veonar-setup" "${options[@]}" "$@"
}

# changed PATTERN  — true if any changed file matches the glob PATTERN.
changed() {
    local f
    for f in "${CHANGED_FILES[@]}"; do
        # shellcheck disable=SC2053
        [[ $f == $1 ]] && return 0
    done
    return 1
}

# confirm "Question?" [default y|n]  — returns 0 for yes. --yes answers the default.
confirm() {
    local question=$1 default=${2:-y} hint answer
    [[ $default == y ]] && hint='[Y/n]' || hint='[y/N]'
    if [[ ${ASSUME_YES:-0} -eq 1 ]]; then
        [[ $default == y ]]; return
    fi
    read -r -p "  ?? $question $hint " answer
    answer=${answer:-$default}
    [[ $answer =~ ^[Yy] ]]
}

# ---- package lists ---------------------------------------------------------
# read_list FILE [official|aur]
# Prints package names from a packages/*.txt file, one per line.
# '#' starts a comment; a trailing '# AUR' marks an AUR package.
read_list() {
    local file=$1 want=${2:-official} line name
    [[ -f $file ]] || die "package list not found: $file"
    while IFS= read -r line || [[ -n $line ]]; do
        name=${line%%#*}                       # drop comments
        name=${name//[[:space:]]/}             # trim
        [[ -z $name ]] && continue
        if [[ $line == *'# AUR'* ]]; then
            [[ $want == aur ]] && printf '%s\n' "$name"
        else
            [[ $want == official ]] && printf '%s\n' "$name"
        fi
    done < "$file"
}
