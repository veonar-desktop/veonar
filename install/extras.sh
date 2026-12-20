#!/usr/bin/env bash
# install/extras.sh — small things that don't fit the other steps.

# vi / vim → nvim, in /usr/local/bin (local additions; pacman never touches it).
link_editor() {
    local name=$1 target=/usr/local/bin/$1 nvim
    nvim=$(command -v nvim) || { warn "nvim not installed — skipped $name link"; return; }

    if [[ -L $target && $(readlink "$target") == "$nvim" ]]; then
        ok "$target → $nvim"
    elif [[ -e $target || -L $target ]]; then
        warn "$target already exists and is not a link to nvim — left alone"
    else
        run sudo ln -s "$nvim" "$target"
        if [[ ${DRY_RUN:-0} -eq 1 ]]; then info "would link $target → $nvim"; else ok "linked $target → $nvim"; fi
    fi
}

step_extras() {
    step "Extras"

    link_editor vi
    link_editor vim

    veonar_setup code

    # Marker the bar watches for finished upgrades (bin/veonar-upgrade writes it).
    local marker=$HOME/.cache/veonar/upgraded
    if [[ -e $marker ]]; then ok "$marker exists"; else run mkdir -p "${marker%/*}"; run touch "$marker"; ok "created $marker"; fi

    # Login shell: zsh (dotfiles/zsh). Without this, a new user stays on bash.
    local shell
    shell=$(getent passwd "$USER" | cut -d: -f7)
    if [[ $shell == */zsh ]]; then
        ok "login shell is zsh"
    elif [[ -x /usr/bin/zsh ]]; then
        run sudo chsh -s /usr/bin/zsh "$USER"
        warn "login shell changed to zsh — takes effect at the next login"
    else
        warn "zsh not installed — login shell left as $shell"
    fi

    # Folders the keybinds expect (core/hypr/config.lua saves screenshots here).
    local dir
    for dir in "$HOME/Pictures/screenshots"; do
        if [[ -d $dir ]]; then
            ok "$dir exists"
        else
            run mkdir -p "$dir"
            if [[ ${DRY_RUN:-0} -eq 1 ]]; then info "would create $dir"; else ok "created $dir"; fi
        fi
    done
}
