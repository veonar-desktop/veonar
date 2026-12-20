# archinstall plugin, used by veonar-install: installs Veonar's packages into the new system.
# on_genfstab is the last step before archinstall offers to reboot. After the reboot,
# first-login.sh starts `veonar-setup install`, which only has the questions left.
import os
import shutil
import subprocess
from pathlib import Path

__archinstall__version__ = 4.5

REPO = Path('/home/live/veonar')            # Veonar's files in the live system
MAIN_KEY = '4F98A6FA852946147257CFEED2FA34F00591F225'    # as in keys/README.md
INCLUDE = 'Include = /etc/pacman.d/veonar*.conf'          # as in bin/veonar-setup
NETWORKS = Path('/etc/NetworkManager/system-connections')
RESULT = Path('/run/veonar-install/result')
FIRST_LOGIN = Path('/usr/share/veonar/install/first-login.sh')
START_LINE = 'curl -fsSL https://git.flouda.net/veonar/veonar/raw/branch/main/install.sh | bash'


def first_user(target: Path) -> tuple[str, int, int, Path] | None:
	for line in (target / 'etc/passwd').read_text().splitlines():
		name, _, uid, gid, _, home, _ = line.split(':')
		if 1000 <= int(uid) < 60000:
			return name, int(uid), int(gid), target / home.lstrip('/')
	return None


def chroot(target: Path, *command: str, user: str | None = None, output: bool = False) -> str:
	"""Runs a command in the new system. Its progress shows on the screen, unless output is wanted."""
	if user:
		command = ('runuser', '-u', user, '--', *command)
	done = subprocess.run(['arch-chroot', str(target), *command], check=True, text=True,
		stdout=subprocess.PIPE if output else None)
	return done.stdout or ''


def pacman_conf(text: str) -> str:
	"""Veonar's repository before the first one, and [multilib], as veonar-setup does it."""
	lines, out, added, in_multilib = text.splitlines(), [], False, False
	for line in lines:
		bare = line.strip()
		if not added and bare.startswith('[') and bare != '[options]':
			out += ["# Veonar's package repository (added by veonar-setup)", INCLUDE, '']
			added = True
		if bare.lstrip('#').strip() == '[multilib]' and bare.startswith('#'):
			out.append('[multilib]')
			in_multilib = True
			continue
		if in_multilib and bare.startswith('#') and bare.lstrip('#').strip().startswith('Include'):
			line, in_multilib = bare.lstrip('#').strip(), False
		out.append(line)
	return '\n'.join(out) + '\n'


def install_packages(target: Path, user: str) -> None:
	shutil.copyfile(REPO / 'keys/veonar.asc', target / 'root/veonar.asc')
	chroot(target, 'pacman-key', '--add', '/root/veonar.asc')
	chroot(target, 'pacman-key', '--lsign-key', MAIN_KEY)
	(target / 'root/veonar.asc').unlink()

	conf = target / 'etc/pacman.conf'
	if INCLUDE not in conf.read_text():
		conf.write_text(pacman_conf(conf.read_text()))
	shutil.copyfile('/etc/pacman.d/veonar.conf', target / 'etc/pacman.d/veonar.conf')

	# veonar-setup first: it knows the groups, and which of several packages to take
	chroot(target, 'pacman', '-Syu', '--noconfirm', '--needed', '--overwrite', 'etc/pacman.d/veonar.conf',
		'veonar-keyring', 'veonar-conf')
	groups = target / 'usr/share/veonar/groups'
	defaults = sorted(f.stem for f in groups.glob('*.txt') if f.read_text().startswith('# Default: '))
	names = ['veonar']
	for group in defaults:
		for line in (groups / f'{group}.txt').read_text().splitlines():
			name = line.split('#')[0].strip()
			if name:
				names.append(name)
	names += chroot(target, 'veonar-setup', '--choices', 'desktop', *defaults, user=user, output=True).split()
	chroot(target, 'pacman', '-S', '--noconfirm', '--needed', *dict.fromkeys(names))


def copy_networks(target: Path) -> int:
	"""Wi-Fi connections from the live session, so the first boot is online."""
	dest = target / 'etc/NetworkManager/system-connections'
	count = 0
	for f in NETWORKS.glob('*.nmconnection'):
		dest.mkdir(parents=True, exist_ok=True)
		shutil.copyfile(f, dest / f.name)
		os.chmod(dest / f.name, 0o600)
		count += 1
	return count


def root_is_fine(target: Path) -> bool:
	"""Snapshots and veonar-rollback need btrfs with the root in subvolume @."""
	out = subprocess.run(['findmnt', '-no', 'FSTYPE,OPTIONS', str(target)], capture_output=True, text=True).stdout
	return out.startswith('btrfs') and any(o in ('subvol=/@', 'subvol=@') for o in out.split()[-1].split(','))


def install(target: Path) -> str:
	user = first_user(target)
	if user is None:
		return 'Veonar was NOT installed: the new system has no normal user. Run veonar-install again and add one.\n'
	name = user[0]
	networks = copy_networks(target)
	try:
		print('\n==> Installing Veonar into the new system. This downloads several GB.\n', flush=True)
		install_packages(target, name)
		text = f'Done. Reboot without the USB stick and log in as {name}.\n'
		hook = target / 'etc/profile.d/veonar-first-login.sh'
		shutil.copyfile(FIRST_LOGIN, hook)
		os.chmod(hook, 0o644)
		text += 'A few questions are left, about optional groups and settings: they come right after.\n'
	except (OSError, subprocess.CalledProcessError) as err:
		text = (f'Arch is installed, but Veonar is NOT: {err}\n'
			f'Reboot without the USB stick, log in as {name} and run:\n  {START_LINE}\n')
	if networks:
		text += f'\nCopied {networks} saved network connection(s).\n'
	if not root_is_fine(target):
		text += '\nWarning: the root is not btrfs with subvolumes, so snapshots and rollback will not work.\n'
	return text


class Plugin:
	def on_genfstab(self, installation) -> None:  # type: ignore[no-untyped-def]
		try:
			text = install(Path(installation.target))
		except Exception as err:
			# The system itself is installed: say what happened, but let archinstall finish.
			text = f'Veonar was NOT installed into the new system: {err!r}\nAfter the reboot: {START_LINE}\n'
		RESULT.parent.mkdir(parents=True, exist_ok=True)
		RESULT.write_text(text)
		print(text)
