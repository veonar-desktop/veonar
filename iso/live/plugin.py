# archinstall plugin, used by veonar-install: copies Veonar to the new system.
# on_genfstab is the last step before archinstall offers to reboot.
import os
import shutil
import subprocess
from pathlib import Path

__archinstall__version__ = 4.5

SOURCE = Path('/home/live/veonar')
NETWORKS = Path('/etc/NetworkManager/system-connections')
RESULT = Path('/run/veonar-install/result')

FIRST_LOGIN = Path('/usr/share/veonar/install/first-login.sh')


def first_user(target: Path) -> tuple[str, int, int, Path] | None:
	for line in (target / 'etc/passwd').read_text().splitlines():
		name, _, uid, gid, _, home, _ = line.split(':')
		if 1000 <= int(uid) < 60000:
			return name, int(uid), int(gid), target / home.lstrip('/')
	return None


def copy_repo(home: Path, uid: int, gid: int) -> None:
	dest = home / 'veonar'
	shutil.copytree(SOURCE, dest, symlinks=True)
	os.chown(dest, uid, gid)
	for folder, dirs, files in os.walk(dest):
		for name in dirs + files:
			os.chown(os.path.join(folder, name), uid, gid, follow_symlinks=False)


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
		return 'Veonar was NOT copied: the new system has no normal user. Run veonar-install again and add one.\n'
	name, uid, gid, home = user
	copy_repo(home, uid, gid)
	networks = copy_networks(target)
	text = f'Done. Reboot without the USB stick and log in as {name}.\n'
	try:
		hook = target / 'etc/profile.d/veonar-first-login.sh'
		shutil.copyfile(FIRST_LOGIN, hook)
		os.chmod(hook, 0o644)
		text += 'The last step, installing the desktop, then starts by itself.\n'
	except OSError as err:
		text += f'Then run the last step yourself: ~/veonar/install.sh\n(It could not be set up to start by itself: {err})\n'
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
			text = f'Veonar was NOT copied to the new system: {err!r}\n'
		RESULT.parent.mkdir(parents=True, exist_ok=True)
		RESULT.write_text(text)
		print(text)
