#!/usr/bin/env bash
# install/links.sh — link the repo's user configs into $HOME (see install/links.txt; with
# --personal also the links.txt in your own folder, which wins where both name a target).
# Runs as the user; never uses sudo.

# link_one SRC TARGET  — make TARGET a symlink to SRC. Anything already at TARGET
# is moved aside to TARGET.veonar-bak (or TARGET.veonar-bak.<timestamp> if that exists).
link_one() {
    local src=$1 target=$2 backup
    [[ -e $src ]] || die "missing in repo: $src"

    if [[ -L $target && $(readlink "$target") == "$src" ]]; then
        ok "$target"
        return
    fi

    if [[ -e $target || -L $target ]]; then
        backup="$target.veonar-bak"
        [[ -e $backup || -L $backup ]] && backup="$backup.$(date +%Y%m%d-%H%M%S)"
        run mv "$target" "$backup"
        if [[ ${DRY_RUN:-0} -eq 1 ]]; then info "would move existing $target to $backup"; else warn "moved existing $target to $backup"; fi
    fi

    run mkdir -p "$(dirname "$target")"
    run ln -s "$src" "$target"
    if [[ ${DRY_RUN:-0} -eq 1 ]]; then info "would link $target → $src"; else ok "linked $target → $src"; fi
}

# read_links FILE  — prints "source<TAB>target" for every link in FILE.
read_links() {
    local line src target
    while IFS= read -r line || [[ -n $line ]]; do
        line=${line%%#*}
        read -r src target <<< "$line"
        [[ -z $src ]] && continue
        [[ -n $target ]] || die "$1: no target for $src"
        printf '%s\t%s\n' "$src" "${target/#\~/$HOME}"
    done < "$1"
}

step_links() {
    step "User configuration (links into ~)"

    if (( ! ${DRY_RUN:-0} )) && ! pacman -Q veonar-core >/dev/null 2>&1; then
        die "veonar-core isn't installed (run step 'packages' first)"
    fi

    local src target links own_links='' own=$PERSONAL_DIR/links.txt
    links=$(read_links "$VEONAR_DIR/install/links.txt")
    if (( ${PERSONAL:-0} )) && [[ -f $own ]]; then own_links=$(read_links "$own"); fi

    while IFS=$'\t' read -r src target; do
        # Your own link takes this place: don't switch it back and forth.
        if cut -f2 <<< "$own_links" | grep -qxF -- "$target"; then continue; fi
        # The package veonar-core has these. Links are for working on Veonar (veonar-dev on).
        if [[ $src == core/* && ! -L $target ]]; then continue; fi
        link_one "$VEONAR_DIR/$src" "$target"
    done <<< "$links"

    if [[ -n $own_links ]]; then
        while IFS=$'\t' read -r src target; do
            link_one "$PERSONAL_DIR/$src" "$target"
        done <<< "$own_links"
    fi

    # The small files that load the package's settings, where nothing is linked
    veonar_setup home
}
