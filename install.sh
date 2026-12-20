#!/usr/bin/env bash
# install.sh — set up Veonar on an Arch Linux system.
#
# Run as your normal user from the repo:  ./install.sh [options]
#
#   --dry-run          print every action, change nothing
#   --yes              accept the default answer to every question
#   --with g1,g2       optional groups to install (skips the questions),
#                      e.g. --with nvidia,dev  (see packages/*.txt)
#   --personal [FROM]  also use your own additions. FROM is a folder or a git address to
#                      clone; default: the folder veonar-personal next to this one
#                      (docs/personal.md)
#   --only s1,s2       run only these steps (checks always runs)
#   -h, --help         show this help
#
# Steps: checks, packages, system, links, services, extras
# Each step is safe to run again.

set -euo pipefail

VEONAR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export VEONAR_DIR

DRY_RUN=0 ASSUME_YES=0 WITH_GROUPS='' ONLY_STEPS='' PERSONAL=0 PERSONAL_FROM='' PERSONAL_DIR=''
STEPS=(packages system links services extras)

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
# shellcheck source=install/links.sh
source "$VEONAR_DIR/install/links.sh"
# shellcheck source=install/services.sh
source "$VEONAR_DIR/install/services.sh"
# shellcheck source=install/extras.sh
source "$VEONAR_DIR/install/extras.sh"
# shellcheck source=install/personal.sh
source "$VEONAR_DIR/install/personal.sh"

# ---- main --------------------------------------------------------------------
if (( DRY_RUN )); then warn "dry-run: nothing will be changed"; fi

step_checks
if (( PERSONAL )); then find_personal "$PERSONAL_FROM"; fi

for s in "${STEPS[@]}"; do
    if [[ -n $ONLY_STEPS && ",$ONLY_STEPS," != *",$s,"* ]]; then
        continue
    fi
    "step_$s"
done

# Put there by veonar-install (iso/live/first-login.sh): no longer needed after a full run.
first_login=/etc/profile.d/veonar-first-login.sh
if [[ -z $ONLY_STEPS && -e $first_login ]]; then run sudo rm "$first_login"; fi

step "Done"
if (( DRY_RUN )); then info "this was a dry-run — run again without --dry-run to apply"; fi
