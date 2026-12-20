#!/usr/bin/env bash
# install/system.sh — copy conf/ (and nvidia/) into /etc, then rebuild what depends on it.

install_grub_theme() {
    local archive=$VEONAR_DIR/theme/grub/poly-dark/poly-dark.tar.gz
    local target=/boot/grub/themes/poly-dark tmp as_root=sudo
    # Often only root can read /boot. A dry-run never asks for sudo, so it may not know.
    [[ ${DRY_RUN:-0} -eq 1 ]] && as_root=''
    tmp=$(mktemp -d)
    tar -xzf "$archive" --strip-components=1 -C "$tmp"
    if $as_root test -d "$target" && $as_root diff -rq "$tmp" "$target" >/dev/null 2>&1; then
        ok "GRUB theme poly-dark is up to date"
    else
        run sudo mkdir -p "$target"
        run sudo cp -r "$tmp/." "$target/"
        CHANGED_FILES+=("$target")
        if [[ ${DRY_RUN:-0} -eq 1 ]]; then info "would install the GRUB theme, unless it's there already"; else ok "installed the GRUB theme poly-dark"; fi
    fi
    rm -rf "$tmp"
}

# Cursor theme, bundled (official repos don't have it). /usr/share/icons, because that is
# where every app looks, also as root. Left alone while the AUR package owns the files.
install_cursor_theme() {
    local name=Bibata-Modern-Classic icons=/usr/share/icons tmp
    local archive=$VEONAR_DIR/theme/cursors/$name.tar.xz
    if pacman -Qqo "$icons/$name" >/dev/null 2>&1; then
        warn "cursor $name belongs to package $(pacman -Qqo "$icons/$name" | paste -sd' ') — left alone"
        warn "  to use Veonar's copy: remove that package, then ./install.sh --only system"
        return
    fi
    tmp=$(mktemp -d)
    tar -xJf "$archive" -C "$tmp"
    if [[ -d $icons/$name ]] && diff -rq "$tmp/$name" "$icons/$name" >/dev/null 2>&1; then
        ok "cursor theme $name is up to date"
    else
        run sudo tar -xJf "$archive" --no-same-owner -C "$icons"
        if [[ ${DRY_RUN:-0} -eq 1 ]]; then info "would install cursor theme $name"; else ok "installed cursor theme $name"; fi
    fi
    rm -rf "$tmp"
}

# restore_original FILE SHA256...
# Earlier versions of Veonar replaced these files of other packages; now its settings are in
# files of its own, or not needed. Puts the saved original back, but only over a version that
# came from Veonar (SHA256): whatever the user changed since stays.
restore_original() {
    local file=$1 backup=$1.veonar-bak sum known ours=0
    shift
    [[ -f $file && -f $backup ]] || return 0
    sum=$(sha256sum < "$file"); sum=${sum%% *}
    for known in "$@"; do
        if [[ $sum == "$known" ]]; then ours=1; fi
    done
    if (( ! ours )); then
        warn "$file was changed after Veonar installed it — left alone (the original: $backup)"
        return 0
    fi
    run sudo mv -f "$backup" "$file"
    CHANGED_FILES+=("$file")
    if [[ ${DRY_RUN:-0} -eq 1 ]]; then info "would put back the original $file"; else ok "put back the original $file"; fi
}

restore_originals() {
    restore_original /etc/mkinitcpio.conf \
        90b9a67eb466ed2186e3fb6ffa4a2193df3b7d1f3fc4e401faf72f13a5370249 \
        3c4e302bf6d266892df7c55007382c6fdde95bb2028cd0a6ce43405e4ce21958
    restore_original /etc/default/grub \
        f08ea9544711a589e8aa977b84bb969b2a0a79d9e212803722d150c3ebd68f1b
    restore_original /etc/greetd/config.toml \
        7b26dded6ebabff0401238f42cf26593931067afbba049f8f4fce0d0d6c95e77
    restore_original /etc/snap-pac.ini \
        31207e4f46e1f79364319be9804605d7bfbd13a8088617c76fda703988fc2eda \
        bf95da09a793bc4dee72fe23000864c873c889d5a62f1c56f76e7c37be4bb375
    restore_original /etc/libvirt/libvirtd.conf \
        ac357e8f2bbcad611cc2ae49cd7203e6348fe4df3f6d1ac5f677ae53c510f6ac \
        8684249a387cb9da9e2407eb2c7a8d593af8c50cbb3d7ce091a1369927b23193
}

# Let greetd read its config before it goes into /etc: if greetd rejects the file, there is
# no login screen at the next boot. No screen (vt none) and an impossible socket path, so
# greetd stops right after reading it.
check_greetd_config() {
    local file=$1 tmp out
    command -v greetd >/dev/null || die "greetd is not installed (run step 'packages' first)"
    tmp=$(mktemp -d)
    sed 's/^vt = .*/vt = "none"/' "$file" > "$tmp/config.toml"
    grep -q '^vt = "none"' "$tmp/config.toml" || die "no 'vt =' line in $file"
    out=$(timeout 5 greetd --config "$tmp/config.toml" --socket-path "$tmp/none/sock" </dev/null 2>&1 || true)
    rm -rf "$tmp"
    [[ $out == *"config: Config {"* ]] || die "greetd rejects $file — not installing it: $out"
    ok "greetd accepts its config"
}

# Veonar's login screen. Runs before conf/ is copied: greetd's config starts it, so it must
# be there first, even if a later step fails.
install_greeter() {
    local f
    for f in shell.qml LoginView.qml Theme.qml hyprland.lua keyboard.lua veonar.png; do
        install_system_file "$VEONAR_DIR/core/greeter/$f" "/usr/share/veonar/greeter/$f"
    done
    install_system_file "$VEONAR_DIR/bin/veonar-greeter" /usr/local/bin/veonar-greeter 755
    # Before the drop-in for greetd.service, which names it
    install_system_file "$VEONAR_DIR/conf/veonar/greetd.toml" /etc/veonar/greetd.toml
    if (( ${PERSONAL:-0} )) && [[ -f $PERSONAL_DIR/greeter.lua ]]; then
        install_system_file "$PERSONAL_DIR/greeter.lua" /etc/veonar/greeter.lua
    fi
}

# Prints one value from /etc/vconsole.conf, where localectl keeps the keyboard settings.
vconsole() { sed -n "s/^$1=//p" /etc/vconsole.conf 2>/dev/null | tail -n 1 | tr -d "\"'"; }

# One system-wide keyboard layout for the login screen and the desktop (core/hypr/keyboard.lua
# reads it). The Caps Lock question is asked once; change it later with localectl.
ensure_keyboard() {
    local marker=/etc/veonar/keyboard-chosen keymap options kept
    # archinstall only sets the console keymap: let localectl find the matching layout.
    keymap=$(vconsole KEYMAP)
    if [[ -z $(vconsole XKBLAYOUT) && -n $keymap ]]; then
        run sudo localectl set-keymap "$keymap"
    fi

    options=$(vconsole XKBOPTIONS)
    if [[ -e $marker || $options == *caps:* ]]; then
        ok "keyboard: $(vconsole XKBLAYOUT) ${options:+($options)}"
        return
    fi
    kept=$options
    if confirm "Swap Caps Lock and Escape? (Veonar's default)"; then
        options=${kept:+$kept,}caps:swapescape
        run sudo localectl set-x11-keymap --no-convert \
            "$(vconsole XKBLAYOUT | grep . || echo us)" "$(vconsole XKBMODEL)" "$(vconsole XKBVARIANT)" "$options"
    fi
    run sudo install -D -m 644 /dev/null "$marker"
}

# The locale named in /etc/locale.conf must be generated, or apps fall back to C.
ensure_locale() {
    local lang
    lang=$(sed -n 's/^LANG=//p' /etc/locale.conf 2>/dev/null | tr -d '"')
    if [[ -z $lang ]]; then
        warn "no LANG in /etc/locale.conf — locale left alone"
        return
    fi
    # locale -a prints e.g. en_US.utf8 for en_US.UTF-8
    if locale -a 2>/dev/null | grep -qix "${lang/.UTF-8/.utf8}"; then
        ok "locale $lang is generated"
        return
    fi
    grep -q "^#\?${lang} " /etc/locale.gen || die "locale $lang not found in /etc/locale.gen"
    run sudo sed -i "s/^#${lang} /${lang} /" /etc/locale.gen
    run sudo locale-gen
}

step_system() {
    step "System configuration (conf/ → /etc)"

    veonar_setup snapshots

    check_greetd_config "$VEONAR_DIR/conf/veonar/greetd.toml"
    ensure_keyboard
    install_greeter

    # conf/<path> → /etc/<path>
    local f rel
    while IFS= read -r -d '' f; do
        rel=${f#"$VEONAR_DIR/conf/"}
        [[ $rel == README.md ]] && continue
        # Veonar's hooks include grub-btrfs-overlayfs: never install it without
        # grub-btrfs, or the next kernel update fails to build the initramfs.
        if [[ $rel == mkinitcpio.conf.d/veonar.conf ]] && ! pacman -Q grub-btrfs >/dev/null 2>&1; then
            warn "skipping /etc/mkinitcpio.conf.d/veonar.conf: it needs grub-btrfs, which is not installed (run step 'packages' first)"
            continue
        fi
        install_system_file "$f" "/etc/$rel"
    done < <(find "$VEONAR_DIR/conf" -type f -print0 | sort -z)

    # Only now that Veonar's own files are in place
    restore_originals

    # nvidia/<path> → /etc/<path>, only on systems with the Nvidia driver
    if pacman -Q nvidia-utils >/dev/null 2>&1; then
        while IFS= read -r -d '' f; do
            rel=${f#"$VEONAR_DIR/nvidia/"}
            install_system_file "$f" "/etc/$rel"
        done < <(find "$VEONAR_DIR/nvidia" -type f -print0 | sort -z)
    else
        info "no Nvidia driver installed — skipping nvidia/"
    fi

    install_grub_theme
    install_cursor_theme

    # Default wallpaper; ~/.config/veonar/wallpaper overrides it (WallpaperImage.qml)
    install_system_file "$VEONAR_DIR/theme/wallpapers/default.png" /usr/share/veonar/wallpapers/default.png

    # Firefox: the default profile, Veonar's look, and the launcher entry that opens it
    for f in "$VEONAR_DIR"/core/firefox/*.{json,css}; do
        install_system_file "$f" "/usr/share/veonar/firefox/${f##*/}"
    done
    install_system_file "$VEONAR_DIR/core/firefox/firefox.desktop" /usr/local/share/applications/firefox.desktop

    # GTK 3 theme for apps running as root (named in conf/gtk-3.0/settings.ini)
    local gtk_theme=/usr/local/share/themes/Veonar/gtk-3.0
    install_system_file "$VEONAR_DIR/theme/gtk/veonar-gtk3.css" "$gtk_theme/gtk.css"
    install_system_file "$VEONAR_DIR/theme/gtk/gruvbox.css" "$gtk_theme/gruvbox.css"

    ensure_locale

    # Earlier installer versions left backups inside db/*.d/, where dconf compiles them
    # too and the old values win. Move them out.
    local stray
    for stray in /etc/dconf/db/*.d/*.veonar-bak; do
        [[ -e $stray ]] || continue
        run sudo mv "$stray" "/etc/dconf/${stray##*/}"
        CHANGED_FILES+=("$stray")
    done

    # Compile the desktop defaults (conf/dconf) into the database apps read.
    if ! command -v dconf >/dev/null; then
        warn "dconf not installed — desktop defaults not compiled"
    elif changed '/etc/dconf/*' || [[ ! -f /etc/dconf/db/local ]]; then
        run sudo dconf update
    else
        ok "desktop defaults (dconf): nothing to compile"
    fi

    if changed '/etc/systemd/system/*'; then
        run sudo systemctl daemon-reload
    fi

    # Before the rebuilds below: the startup image and GRUB's entries depend on it.
    veonar_setup login firewall startup

    # Rebuild only what changed.
    if changed /etc/mkinitcpio.conf || changed '/etc/mkinitcpio.conf.d/*' || changed '/etc/modprobe.d/*'; then
        run sudo mkinitcpio -P \
            || die "mkinitcpio failed — do NOT reboot until the errors above are fixed (then re-run: ./install.sh --only system)"
    else
        ok "initramfs: nothing to rebuild"
    fi

    if changed '/etc/default/grub*' || changed /boot/grub/themes/poly-dark; then
        run sudo grub-mkconfig -o /boot/grub/grub.cfg
        # Not if the user kept a unified image: then there is no such entry
        if (( ! DRY_RUN )) && [[ -x /etc/grub.d/10_linux ]] && ! sudo grep -qE '^[[:space:]]*linux[[:space:]].*vmlinuz-linux' /boot/grub/grub.cfg; then
            die "GRUB has no entry for the kernel — do NOT reboot until this is fixed"
        fi
        if (( ! DRY_RUN )) && ! sudo grep -q 'themes/poly-dark' /boot/grub/grub.cfg; then
            warn "GRUB's menu has no theme: it didn't read /etc/default/grub.d/veonar.cfg (starting up works anyway)"
        fi
    else
        ok "GRUB config: nothing to rebuild"
    fi
}
