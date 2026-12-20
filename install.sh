#!/usr/bin/env bash
# install.sh — set up Veonar on an Arch Linux system.
#
# Run as your normal user from the repo:  ./install.sh [options]
#
#   --dry-run          print every action, change nothing
#   --yes              accept the default answer to every question
#   --with g1,g2       optional groups to install (skips the questions),
#                      e.g. --with nvidia,containers  (see packages/*.txt)
#   --personal [FROM]  afterwards, add your own things with bin/veonar-personal. FROM is a
#                      folder or a git address; default: the folder veonar-personal next to
#                      this one, or the one used last time (docs/personal.md)
#   --only s1,s2       run only these steps (checks always runs)
#   -h, --help         show this help
#
# Steps: checks, packages, system, home, services, extras
# Each step is safe to run again.

set -euo pipefail

VEONAR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export VEONAR_DIR

DRY_RUN=0 ASSUME_YES=0 WITH_GROUPS='' ONLY_STEPS='' PERSONAL=0 PERSONAL_FROM=''
STEPS=(packages system home services extras)

usage() { sed -n '2,17p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

while (( $# )); do
    case $1 in
        --dry-run) DRY_RUN=1 ;;
        --yes)     ASSUME_YES=1 ;;
        --personal)
            PERSONAL=1
            if [[ -n ${2:-} && $2 != -* ]]; then PERSONAL_FROM=$2; shift; fi ;;
        --with)    WITH_GROUPS=${2:?--with needs a list}; shift ;;
        --only)    ONLY_STEPS=${2:?--only needs a list}; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown option: $1" >&2; usage >&2; exit 1 ;;
    esac
    shift
done

# shellcheck source=install/lib.sh
source "$VEONAR_DIR/install/lib.sh"
# shellcheck source=install/checks.sh
source "$VEONAR_DIR/install/checks.sh"
# shellcheck source=install/packages.sh
source "$VEONAR_DIR/install/packages.sh"
# shellcheck source=install/system.sh
source "$VEONAR_DIR/install/system.sh"
# shellcheck source=install/services.sh
source "$VEONAR_DIR/install/services.sh"
# shellcheck source=install/extras.sh
source "$VEONAR_DIR/install/extras.sh"

# The files in the home folder that load the packages' settings. Links into this folder are
# made by veonar-dev; those that are there stay.
step_home() {
    if (( ! DRY_RUN )) && ! pacman -Q veonar-core veonar-dotfiles >/dev/null 2>&1; then
        die "Veonar's packages aren't installed (run step 'packages' first)"
    fi
    veonar_setup home
}

# A first snapshot, to come back to. The next ones are made whenever pacman runs.
first_snapshot() {
    if (( DRY_RUN )) || [[ ! -f /etc/snapper/configs/root ]]; then return 0; fi
    if sudo snapper -c root --csvout list --columns number | grep -q '^[1-9]'; then return 0; fi
    step "First snapshot"
    if sudo snapper -c root create --cleanup-algorithm number --userdata important=yes \
        --description "Veonar installed"; then
        ok "made. GRUB lists it under its snapshots"
    else
        warn "no snapshot made. The next one comes with the next pacman run"
    fi
}

# ---- main --------------------------------------------------------------------
if (( DRY_RUN )); then warn "dry-run: nothing will be changed"; fi
IFS=, read -r -a only <<< "$ONLY_STEPS"
for s in "${only[@]}"; do
    [[ " checks ${STEPS[*]} " == *" $s "* ]] || die "no such step: $s (there are: checks ${STEPS[*]})"
done

step_checks

for s in "${STEPS[@]}"; do
    if [[ -n $ONLY_STEPS && ",$ONLY_STEPS," != *",$s,"* ]]; then
        continue
    fi
    "step_$s"
done

if (( PERSONAL )); then
    beside=${VEONAR_DIR%/*}/veonar-personal own=()
    if [[ -n $PERSONAL_FROM ]]; then own=("$PERSONAL_FROM" "$beside"); elif [[ -d $beside ]]; then own=("$beside"); fi
    if (( DRY_RUN )); then own+=(--dry-run); fi
    if (( ASSUME_YES )); then own+=(--yes); fi
    "$VEONAR_DIR/bin/veonar-personal" "${own[@]}"
fi

if [[ -z $ONLY_STEPS ]]; then first_snapshot; fi

# Put there by veonar-install (iso/live/first-login.sh): no longer needed after a full run.
first_login=/etc/profile.d/veonar-first-login.sh
if [[ -z $ONLY_STEPS && -e $first_login ]]; then run sudo rm "$first_login"; fi

step "Done"
if (( DRY_RUN )); then info "this was a dry-run — run again without --dry-run to apply"; fi
