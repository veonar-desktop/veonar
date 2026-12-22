# Working on Veonar

For a change that you want to share, read [Taking part](../CONTRIBUTING.md) first.

`veonar-dev` links your settings to this repository, so a change in `core/`, `dotfiles/` or `theme/` shows up as soon as you save. It's part of the package `veonar-core`.

```bash
veonar-dev on                  # gets the repository into ~/veonar if it isn't there
veonar-dev on ~/code/veonar    # or use another folder, like your own fork
veonar-dev                     # is it on, and from which folder
veonar-dev off                 # back to the packages
```

It shows every change and asks first; `--dry-run` only shows them. After `on` or `off`, press CTRL + ALT + R to restart the shell, then log out and in again.

- What was in a link's place is kept next to it as `….veonar-dev-bak`. `off` puts it back.
- Links of your own stay, for example those of [`veonar-personal`](personal.md).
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

The packages are in `pkgs/`. A change to a file in a package only reaches anyone with a higher `pkgver` in its `PKGBUILD`. If you forget it, the pipeline stops and names the package.

## How packages are built and published

**The pipeline isn't in this repository.** Its scripts are in a private one, together with the setup of Veonar's server, so you can't see its runs here. What it does:

1. It builds the packages from this repository's `main` branch, on Veonar's own server.
2. A version that is already published must have the same content again. If not, a file changed without a new version, and it stops.
3. It looks inside the new packages, and installs them on a fresh Arch system.
4. It signs them and publishes them to `veonar-testing`. Only the signing step gets the key.
5. When the maintainer decides so, everything in `veonar-testing` is installed on a fresh system once more, signatures included. Then the same files go to `veonar`, where everyone gets them.

The ISO is built and signed on the same server, and tried in a virtual machine by hand before it's published. The website is built there too.

These checks show that packages build and install. The desktop itself, installing from the ISO and going back to a snapshot are tested by hand, with [the list for the virtual machine](vm-test.md#what-to-check).

Everything that goes into the packages and the ISO is public. So you can build them yourself, without the pipeline: a package with `makepkg` in its folder in `pkgs/`, the ISO as in [iso/README.md](../iso/README.md).
