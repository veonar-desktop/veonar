#!/usr/bin/env bash
# Looks for mistakes that can be found without installing anything. GitHub runs it for every pull
# request (workflows/check.yaml), and you can too: ../CONTRIBUTING.md.
# It builds the website and reads the PKGBUILDs, so it runs code from this repository.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

failed=0
part() { printf '\n==> %s\n' "$1"; }
bad() { echo "  FAILED: $*" >&2; failed=1; }

qmllint=$(command -v qmllint || echo /usr/lib/qt6/bin/qmllint)
for tool in diff luac shellcheck mdbook python3 "$qmllint"; do
    command -v "$tool" >/dev/null || { echo "missing: $tool (see CONTRIBUTING.md)" >&2; exit 1; }
done

# files FIND-OPTIONS: only what belongs to the repository, not what a build left here
files() {
    find . \( -path ./.git -o -path ./build -o -path './pkgs/*/src' -o -path './pkgs/*/pkg' \
        -o -path './pkgs/*/veonar' \) -prune -o -type f "$@" -print0
}

part "Shell scripts"
mapfile -d '' -t scripts < <(files -size -400k | xargs -0 awk '
    FNR == 1 { if (/^#!.*[\/ ](ba)?sh/) printf "%s%c", FILENAME, 0; nextfile }')
(( ${#scripts[@]} )) || bad "found none"
for f in "${scripts[@]}" pkgs/*/PKGBUILD; do bash -n "$f" || bad "$f"; done
# Only real mistakes; the rest is a matter of taste
shellcheck --severity=error "${scripts[@]}" || bad "shellcheck"

part "Lua"
files -name '*.lua' | xargs -0 -n1 luac -p || bad "Lua"

part "QML"
# Only the syntax: the types of Quickshell aren't known here
while IFS= read -r -d '' f; do
    out=$("$qmllint" --max-warnings -1 "$f" 2>&1) || { echo "$out"; bad "$f"; }
done < <(files -name '*.qml')

part "Python"
while IFS= read -r -d '' f; do
    python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])' "$f" || bad "$f"
done < <(files \( -name '*.py' -o -path ./bin/veonar-firefox -o -path ./iso/live/veonar-install \))

part "JSON"
while IFS= read -r -d '' f; do
    python3 -m json.tool "$f" >/dev/null || bad "$f"
done < <(files -name '*.json' -not -name shell-example.json)    # that one has comments

part "Package lists"
# The same comparison as when the package is built
(
    set -e
    srcdir=$(mktemp -d) startdir=$PWD/pkgs/veonar
    trap 'rm -rf "$srcdir"' EXIT
    ln -s "$PWD" "$srcdir/veonar"
    source pkgs/veonar/PKGBUILD
    check
) || bad "packages/desktop.txt and the depends in pkgs/ differ"

part "Website and links"
site/build.py || bad "the website"

echo
(( ! failed )) || { echo "Something failed, see above." >&2; exit 1; }
echo "All good"
