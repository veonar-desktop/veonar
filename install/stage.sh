#!/usr/bin/env bash
# install/stage.sh DEST — lay out Veonar's defaults the way users get them.
#
# DEST is an empty folder that stands for /. Meant for the packages and the ISO; it never
# touches the running system. Veonar's developer setup (install.sh) links into the repo
# instead and doesn't use this.
#
#   DEST/usr/share/veonar/…        the defaults, replaced by every update
#   DEST/usr/share/veonar/skel/…   a new user's files: short starters that load the defaults
#                                  (skel/ in the repo), and copies that then belong to the user
#   DEST/etc/skel/…                the same, for accounts made later
#   DEST/etc/xdg/quickshell        where `qs` finds the shell; ~/.config/quickshell wins
#   DEST/usr/local/share/applications/…  the "Firefox" launcher entry
#   DEST/usr/share/uwsm/…          session environment; ~/.config/uwsm wins
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
dest=${1:?usage: install/stage.sh DEST}
mkdir -p "$dest"
dest=$(realpath "$dest")
[[ $dest != / ]] || { echo "error: DEST must not be /" >&2; exit 1; }
[[ -z $(ls -A "$dest") ]] || { echo "error: $dest is not empty" >&2; exit 1; }

share=$dest/usr/share/veonar
skel=$share/skel

put() { install -D -m 644 "$repo/$1" "$2"; }    # copies what a link points to

put_dir() {   # put_dir SRC DEST [find options, e.g. to leave files out]
    local src=$1 to=$2 f
    shift 2
    while IFS= read -r -d '' f; do
        put "$src/$f" "$to/$f"
    done < <(cd "$repo/$src" && find -L . -type f "$@" -printf '%P\0')
}

# ---- defaults ----
put_dir core/hypr         "$share/hypr" -not -path '*/.vscode/*' -not -name hyprland.lua
put_dir core/quickshell   "$share/quickshell"
put_dir core/greeter      "$share/greeter" -not -name preview.qml -not -name '*.sh'
put_dir core/firefox      "$share/firefox" -not -name '*.desktop'
put_dir dotfiles/kitty    "$share/kitty"
put_dir dotfiles/nvim     "$share/nvim" -not -name nvim-pack-lock.json
put dotfiles/zsh/.zshrc         "$share/zsh/zshrc"
put dotfiles/zsh/.zprofile      "$share/zsh/zprofile"
put dotfiles/tmux/.tmux.conf    "$share/tmux/tmux.conf"
put theme/gtk/gruvbox.css       "$share/gtk/gruvbox.css"
put theme/qt/gruvbox.conf       "$share/qt/gruvbox.conf"
put theme/wallpapers/default.png "$share/wallpapers/default.png"
put theme/qt/VeonarGruvbox.colors "$dest/usr/share/color-schemes/VeonarGruvbox.colors"
put core/uwsm/env               "$dest/usr/share/uwsm/env.d/50-veonar"
put core/uwsm/env-hyprland      "$dest/usr/share/uwsm/env-hyprland.d/50-veonar"
# Not /usr/share/applications: the firefox package owns that file. This folder wins over it.
put core/firefox/firefox.desktop "$dest/usr/local/share/applications/firefox.desktop"
mkdir -p "$dest/etc/xdg"
ln -s /usr/share/veonar/quickshell "$dest/etc/xdg/quickshell"

# ---- a new user's files ----
put_dir skel "$skel"
# Copied once, then the user's: programs rewrite these themselves or can't load a second file.
put dotfiles/nvim/nvim-pack-lock.json "$skel/.config/nvim/nvim-pack-lock.json"
put dotfiles/nerdctl/nerdctl.toml     "$skel/.config/nerdctl/nerdctl.toml"
put dotfiles/code/settings.json       "$skel/.config/Code - OSS/User/settings.json"
put theme/gtk-3.0/settings.ini        "$skel/.config/gtk-3.0/settings.ini"
put theme/gtk-4.0/settings.ini        "$skel/.config/gtk-4.0/settings.ini"
for v in 5 6; do
    put "theme/qt/qt${v}ct.conf" "$skel/.config/qt${v}ct/qt${v}ct.conf"
    sed -i 's|^color_scheme_path=.*|color_scheme_path=/usr/share/veonar/qt/gruvbox.conf|' "$skel/.config/qt${v}ct/qt${v}ct.conf"
done
mkdir -p "$dest/etc/skel"
cp -r "$skel/." "$dest/etc/skel/"

echo "Veonar's defaults are in $dest"
