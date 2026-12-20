#!/usr/bin/env bash
# package-list.sh REPO [group,group] — the ISO's packages, one per line.
# desktop + default groups + optional groups + iso/packages-extra.txt − iso/packages-exclude.txt
set -euo pipefail
repo=$1 groups=${2:-}
die() { echo "error: $*" >&2; exit 1; }
# '#' starts a comment
names() { sed 's/#.*//; s/[[:space:]]//g; /^$/d' "$1"; }

# Default groups say so in their first line, as bin/veonar-setup reads them
lists=("$repo/packages/desktop.txt")
mapfile -t -O 1 lists < <(grep -lE '^# Default: ' "$repo"/packages/*.txt)
IFS=, read -r -a extra <<< "$groups"
for g in "${extra[@]}"; do
    [[ -f $repo/packages/$g.txt ]] && head -n 1 "$repo/packages/$g.txt" | grep -q '^# Optional: ' \
        || die "no such optional group: $g"
    lists+=("$repo/packages/$g.txt")
done
lists+=("$repo/iso/packages-extra.txt")

all=$(for f in "${lists[@]}"; do names "$f"; done | sort -u)
exclude=$(names "$repo/iso/packages-exclude.txt" | sort -u)

# A name that is in no list is a leftover or a typo.
stale=$(comm -13 <(echo "$all") <(echo "$exclude"))
[[ -z $stale ]] || die "iso/packages-exclude.txt names packages that are in no list:" $stale

comm -23 <(echo "$all") <(echo "$exclude")
