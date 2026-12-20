# Your own additions

Settings go into `~/.config/veonar/`, see the [README](../README.md#make-it-yours). If you install Veonar with `install.sh` on more than one computer, you can also keep your own packages and links in a folder or a git repository:

```bash
./install.sh --personal ~/my-veonar                              # a folder
./install.sh --personal https://example.com/me/my-veonar.git     # cloned to veonar-personal, next to Veonar's folder
./install.sh --personal                                          # veonar-personal again; asks if there is none
```

Keep the folder: your configuration files are links into it. The installer clones it once and never updates it, that's up to you (`git pull`). It can install any package and run its own script, so only use a repository you trust.

A complete example is [veonar-personal](https://git.flouda.net/veonar/veonar-personal), the setup of Veonar's author. Copy it and replace what isn't yours.

Every file is optional:

| File | |
|---|---|
| `packages.txt` | Packages to install as well, one per line |
| `links.txt` | Links into your home folder: `path-in-this-folder  ~/target`. They win over Veonar's own ([install/links.txt](../install/links.txt)) |
| `greeter.lua` | Settings for the login screen, copied to `/etc/veonar/greeter.lua` |
| `code/extensions.txt` | VS Code extensions, one per line |
| `aur.sh` | An extra step after the packages: a shell script with a function `step_aur`. Veonar itself uses no AUR. Packages marked `# AUR` in `packages.txt` are left to it |

For example, `links.txt` with your Hyprland settings:

```
hypr.lua    ~/.config/veonar/hypr.lua
```
