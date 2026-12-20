#!/usr/bin/env bash
# install/extras.sh — small things that don't fit the other steps.

# vi / vim → nvim, in /usr/local/bin (local additions; pacman never touches it).
# Works with `NoExtract = /bin/vim /bin/vi` in conf/pacman.conf.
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

# VS Code (Code-OSS, Open VSX) extensions from dotfiles/code/extensions-*.txt.
# base + dev whenever `code` is installed (it comes with the dev group); with --personal also the
# code/extensions.txt in your own folder.
install_code_extensions() {
    if ! command -v code >/dev/null; then
        info "VS Code not installed — skipping extensions"
        return
    fi
    local lists=("$VEONAR_DIR"/dotfiles/code/extensions-{base,dev}.txt) have=() want=() l ext
    local own=$PERSONAL_DIR/code/extensions.txt
    if (( ${PERSONAL:-0} )) && [[ -f $own ]]; then lists+=("$own"); fi
    mapfile -t have < <(code --list-extensions 2>/dev/null | tr '[:upper:]' '[:lower:]')
    for l in "${lists[@]}"; do
        while IFS= read -r ext; do
            ext=${ext%%#*}; ext=${ext//[[:space:]]/}
            [[ -n $ext ]] && want+=("$ext")
        done < "$l"
    done
    local missing=0
    for ext in "${want[@]}"; do
        if printf '%s\n' "${have[@]}" | grep -qx "${ext,,}"; then
            continue
        fi
        missing=1
        run code --install-extension "$ext"
    done
    (( missing )) || ok "VS Code extensions installed (${#want[@]})"
}

# Papirus folder color. Only set it when none was saved yet, so a color the user picked
# stays. After icon updates, conf/pacman.d/hooks/veonar-papirus-folders.hook restores it.
set_folder_color() {
    local color=yaru theme=Papirus-Dark
    if [[ ! -d /usr/share/icons/$theme ]]; then
        info "$theme not installed — skipping the folder color"
    elif [[ -s /var/lib/papirus-folders/keep ]]; then
        ok "folder color is set ($(sed -n 's/^color=//p' /var/lib/papirus-folders/keep))"
    else
        run sudo /usr/local/bin/papirus-folders -C "$color" -t "$theme"
    fi
}

step_extras() {
    step "Extras"

    link_editor vi
    link_editor vim

    # Veonar's own commands (bin/) → /usr/local/bin
    local f
    for f in "$VEONAR_DIR"/bin/*; do
        install_system_file "$f" "/usr/local/bin/${f##*/}" 755
    done

    set_folder_color
    install_code_extensions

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
