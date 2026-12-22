# Taking part

Reports, ideas and changes are welcome. This page says how each one gets in.

| You have | Go to |
|---|---|
| A question | [The Matrix room](docs/community.md) |
| A problem | [When something goes wrong](docs/problems.md) first, then [an issue on GitHub](https://github.com/veonar-desktop/veonar/issues/new/choose) |
| An idea | [An issue on GitHub](https://github.com/veonar-desktop/veonar/issues/new/choose), or the room |
| A change | A pull request on GitHub: [how to make one](#make-a-change) |
| A security problem | Not in public: write to `@flouda:matrix.org` on Matrix |

The [rules of the room](docs/community.md#the-rules) apply everywhere.

## What fits Veonar

Veonar is [opinionated](README.md#principles): it chooses one good way instead of offering all of them. So a good change can still be the wrong one for Veonar.

**Likely to fit**

- Fixing something that doesn't work, also on hardware we don't have
- Clearer documentation
- Making something faster, smaller or simpler
- What is on the [roadmap](ROADMAP.md)

**Rather not**

- Another app for something that has one already. Everyone can [install their own](docs/make-it-yours.md)
- An option for every taste. `~/.config/veonar/` is there for that
- Packages from the AUR, or default apps that aren't free software
- Another theme, or other default keys, without a strong reason

**Ask before you write something bigger**, in an issue or in the room. It would be a pity if you spent days on something that doesn't fit.

## Make a change

1. Fork [the repository on GitHub](https://github.com/veonar-desktop/veonar), and get your fork.
2. Try your change on your own desktop: [Working on Veonar](docs/development.md) explains `veonar-dev`, and what it doesn't cover. Changes to the installer or the ISO belong in [a virtual machine](docs/vm-test.md).
3. Keep it to one topic, and write like the files around it: short comments that say why, and simple words.
4. Change the documentation too, if something works differently afterwards.
5. Leave `pkgver` in the `PKGBUILD` files alone. It's raised when your change goes in.
6. Open a pull request. Say what it changes and why, and how you tested it. For something visible, add a picture.

Only send what you understand and have tried yourself, whatever tools you wrote it with.

## What happens then

1. **Automatic checks** look for mistakes in scripts, Lua, QML, the package lists and the links. They start once a maintainer allows it. To run them yourself on Arch:

   ```bash
   sudo pacman -S --needed diffutils lua mdbook qt6-declarative shellcheck
   .github/check.sh
   ```

2. **A maintainer reads every line** and tries the change. Files that run as root or on every computer are read most carefully: `pkgs/`, `install.sh`, `install/`, `bin/`, `conf/` and `iso/`.
3. **It's merged on Veonar's own Forgejo**, where development happens, and the mirror brings it back to GitHub. You stay the author of your commits.
4. **It's built and goes to `veonar-testing`**, and to everyone after a test: [how packages are published](docs/development.md#how-packages-are-built-and-published). Nothing from a pull request runs on Veonar's server before it's merged.

This is a small project, so an answer can take a while. If yours isn't taken, you'll hear why.

## License

What you contribute is published under the same license as Veonar, the [GPL, version 3 or later](LICENSE). If something comes from another project, say so, and add it to [licenses/](licenses/README.md).
