# Updates and snapshots

Arch has no big releases: new versions of everything arrive all the time, and Veonar's own packages come with them. Veonar saves the state of the system around every update, so you can go back when one breaks something.

## Upgrade

The bar shows how many updates there are, and looks for new ones every hour. To install them, click there or press `Ctrl` + `Alt` + `U`.

A window lists what is new and asks before it starts. It upgrades the packages, and Flatpak apps if you have any. If something needs a restart, such as a new kernel, it says so and offers to restart at the end.

In a terminal, this upgrades the packages:

```bash
sudo pacman -Syu
```

Good habits:

- **Upgrade often**, once a week for example. Many small steps are easier than one big one.
- **Always upgrade everything.** Arch doesn't support upgrading single packages, so don't use `pacman -Sy NAME`.
- **Not right before something important.** Leave some time in case you have to go back.
- Sometimes an update needs a step by hand. Arch announces those in its [news](https://archlinux.org/news/).

## What is saved

| | When | Kept |
|---|---|---|
| **The system** (`/`): programs and their settings in `/etc` | Before and after every `pacman` run | About 20 |
| **Your files** (`/home`) | Every hour | 24 hourly, 7 daily, 4 weekly |

The two are separate. Going back to an older system doesn't touch your files.

**Snapshots are not a backup.** They are on the same disk: if it breaks, they are gone too. Copy what matters to another disk or computer as well.

This list shows the system's snapshots, with `pacman`'s command next to each. The ones marked `pre` were made before it ran, `post` after:

```bash
sudo snapper -c root list
```

## An update broke something

### The desktop still works

If only one program has a problem, its older version is probably still on your disk:

```bash
ls /var/cache/pacman/pkg/ | grep firefox
sudo pacman -U /var/cache/pacman/pkg/firefox-VERSION-x86_64.pkg.tar.zst
```

The next upgrade brings the new version again. By then it may be fixed.

### Go back to an older system

Every snapshot has its own kernel, so this also works after a kernel update.

1. Restart, and choose **Arch Linux snapshots** in the boot menu. Pick a snapshot from before the update, and then the entry with the kernel.
2. Look around: does everything work again? This is only a try. What you change in the system now is gone after the next restart, but changes to your own files stay.
3. Is it good? Then keep it. Open a terminal and run:

   ```bash
   sudo veonar-rollback
   ```

   It knows which snapshot you are in, and asks before it changes anything.
4. Restart, and start normally.

Your files stay as they are, and so do [virtual machines](snapshots.md#virtual-machines). Everything else in the system is as it was then: programs installed since are gone, and so are changes in `/etc`.

If it isn't good, restart and try another one. As long as you don't run `veonar-rollback`, nothing has changed.

The system you left is kept, in case you need something from it. When all is well, delete it to free the space:

```bash
sudo veonar-rollback --cleanup
```

Before you upgrade again, look whether the problem is solved, or the same update breaks it again.

## Get a file back

You deleted or changed one of your files by mistake? Look for a snapshot from before that:

```bash
sudo snapper -c home list
```

The number is in the first column. With number 42, your home folder from that time is here:

```bash
sudo ls /home/.snapshots/42/snapshot/$USER
```

Copy the file back, here under a new name so that nothing is overwritten:

```bash
sudo cp -a /home/.snapshots/42/snapshot/$USER/Documents/letter.odt ~/Documents/letter-old.odt
```

## New versions of settings files

When an update brings a new version of a file in `/etc` that you changed, `pacman` keeps yours and puts the new one next to it, with the ending `.pacnew`. It says so while upgrading. Look at them now and then:

```bash
pacdiff --output
```

To go through them one by one, with Neovim showing the differences:

```bash
DIFFPROG="nvim -d" pacdiff --sudo
```

## Check Veonar's setup

Some of Veonar's settings are in files that belong to other packages. This checks them, and offers to put back what is missing:

```bash
veonar-setup
```

It's safe to run at any time, and asks before each change. You only need it when something no longer works as it did.

## More

Other problems, and what to do: [When something goes wrong](problems.md).

How the snapshots are stored, and how to convert older ones: [snapshots.md](snapshots.md).
