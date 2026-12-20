FROM docker.io/library/archlinux:base

# The keyring first: an older base image may not know the newest packager keys.
RUN pacman -Sy --noconfirm archlinux-keyring \
 && pacman -Su --noconfirm --needed archiso dconf git openssl \
 && pacman -Scc --noconfirm

# The scripts are not copied in: compose.yaml mounts the repo, so they are never outdated.
ENTRYPOINT ["bash", "/veonar/iso/builder/scripts/build.sh"]
