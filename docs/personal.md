# Your own additions

Settings go into `~/.config/veonar/`, see [Make it yours](make-it-yours.md). To have the same on every computer, keep your own packages, links and settings in one folder or git repository, and add it with `veonar-personal`:

```bash
veonar-personal ~/my-veonar                              # a folder
veonar-personal https://example.com/me/my-veonar.git     # gets it into ~/veonar-personal first
veonar-personal                                          # again, with the folder used last time
```

It shows what is missing and asks before each part; `--dry-run` only shows it. `veonar-setup install` points to it at the end of an installation.

Keep the folder: your configuration files are links into it. Veonar gets it once and never updates it, that's up to you (`git pull`). It can install any package and run its own script, so only use a repository you trust.

A complete example is [veonar-personal](https://git.flouda.net/veonar/veonar-personal), the setup of Veonar's author. Copy it and replace what isn't yours.

Every file is optional:

| File | |
|---|---|
| `packages.txt` | Packages to install as well, one per line |
| `links.txt` | Links into your home folder: `path-in-this-folder  ~/target`. They win over Veonar's own ([install/links.txt](../install/links.txt)) |
| `greeter.lua` | Settings for the login screen, copied to `/etc/veonar/greeter.lua` |
| `code/extensions.txt` | VS Code extensions, one per line |
| `aur.sh` | An extra step at the end: a shell script with a function `step_aur`. Veonar itself uses no AUR. Packages marked `# AUR` in `packages.txt` are left to it. `--dry-run` only names it and doesn't run it |

For example, `links.txt` with your Hyprland settings:

```
hypr.lua    ~/.config/veonar/hypr.lua
```
