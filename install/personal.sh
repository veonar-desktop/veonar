#!/usr/bin/env bash
# install/personal.sh — find your own additions (--personal, see docs/personal.md).
# Sets PERSONAL_DIR, which the other steps read.

is_git_address() { [[ $1 == *://* || $1 =~ ^[^/]+@[^/]+:.+ ]]; }

# find_personal [FOLDER|GIT ADDRESS]
# A git address is cloned to the default folder. Without an argument, the default folder is
# used, and if there is none, you are asked.
find_personal() {
    local from=$1 default
    default=$(dirname "$VEONAR_DIR")/veonar-personal
    step "Your own additions"

    if [[ -z $from && ! -d $default ]]; then
        if [[ ${ASSUME_YES:-0} -eq 1 ]]; then
            die "no folder $default — name a folder or a git address after --personal"
        fi
        read -r -p "  ?? Where are they? A folder or a git address: " from
        from=${from/#\~\//$HOME/}
        [[ -n $from ]] || die "no folder or git address given"
    fi

    PERSONAL_DIR=${from:-$default}
    if is_git_address "$PERSONAL_DIR"; then
        PERSONAL_DIR=$default
        if [[ -d $default ]]; then
            warn "$default exists already: using it as it is, nothing cloned or updated"
        else
            warn "this can install any package and run its own script (aur.sh): only use a repository you trust"
            confirm "Clone $from to $default?" y || die "aborted"
            if [[ ${DRY_RUN:-0} -eq 1 ]]; then
                info "would clone $from to $default — what is in it can't be shown in a dry-run"
                PERSONAL=0
                return
            fi
            command -v git >/dev/null || run sudo pacman -S --needed git
            git clone -- "$from" "$default" || die "could not clone $from"
        fi
    fi

    [[ -d $PERSONAL_DIR ]] || die "no such folder: $PERSONAL_DIR"
    PERSONAL_DIR=$(cd "$PERSONAL_DIR" && pwd)    # links need the full path
    ok "using $PERSONAL_DIR"

    # An extra step of your own, right after the packages.
    if [[ -f $PERSONAL_DIR/aur.sh ]]; then
        # shellcheck source=/dev/null
        source "$PERSONAL_DIR/aur.sh"
        STEPS=(packages aur system links services extras)
    fi
}
