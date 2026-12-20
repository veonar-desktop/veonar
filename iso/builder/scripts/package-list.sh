#!/usr/bin/env bash
# package-list.sh REPO [group,group] — the ISO's packages, one per line.
# system + desktop + default groups + optional groups + iso/packages-extra.txt − iso/packages-exclude.txt
set -euo pipefail
VEONAR_DIR=$1
groups=${2:-}
# shellcheck source=/dev/null
source "$VEONAR_DIR/install/lib.sh"   # read_list, die
# shellcheck source=/dev/null
source "$VEONAR_DIR/install/packages.sh"   # DEFAULT_GROUPS

lists=("$VEONAR_DIR/packages/system.txt" "$VEONAR_DIR/packages/desktop.txt")
IFS=, read -r -a names <<< "$groups"
for g in "${DEFAULT_GROUPS[@]}" "${names[@]}"; do
    lists+=("$VEONAR_DIR/packages/$g.txt")
done
lists+=("$VEONAR_DIR/iso/packages-extra.txt")

all=$(for f in "${lists[@]}"; do read_list "$f" official; done | sort -u)
exclude=$(read_list "$VEONAR_DIR/iso/packages-exclude.txt" official | sort -u)

# A name that is in no list is a leftover or a typo.
stale=$(comm -13 <(echo "$all") <(echo "$exclude"))
[[ -z $stale ]] || die "iso/packages-exclude.txt names packages that are in no list:" $stale

comm -23 <(echo "$all") <(echo "$exclude")
