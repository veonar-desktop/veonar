# Working on Veonar

`veonar-dev` links your settings to this repository, so a change in `core/`, `dotfiles/` or `theme/` shows up as soon as you save. It's part of the package `veonar-core`. `install.sh` links only `dotfiles/` and `theme/`, until they have a package too.

```bash
veonar-dev on                  # gets the repository into ~/veonar if it isn't there
veonar-dev on ~/code/veonar    # or use another folder, like your own fork
veonar-dev                     # is it on, and from which folder
veonar-dev off                 # back to the packages
```

It shows every change and asks first; `--dry-run` only shows them. After `on` or `off`, press CTRL + ALT + R to restart the shell, then log out and in again.

- What was in a link's place is kept next to it as `….veonar-dev-bak`. `off` puts it back.
- Links of your own stay, for example those of [`install.sh --personal`](personal.md).
- `off` keeps a link as long as no installed package has anything to replace it.
- It never updates or deletes the repository. That's up to you: `git pull`.

## What isn't linked

These always come from the packages:

| Files | To try a change |
|---|---|
| Commands in `bin/` | Run them from the repository: `bin/veonar-updates` |
| Login screen, `core/greeter/` | `qs -p core/greeter/preview.qml`, or with a real login: `sudo core/greeter/test-on-spare-screen.sh` |
| `conf/`, `theme/etc/`, `nvidia/` | They need a new version of their package |

## Packages

The packages are in `pkgs/`. A change to a file in a package only reaches anyone with a higher `pkgver` in its `PKGBUILD`.
