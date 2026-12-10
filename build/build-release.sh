#!/usr/bin/env bash
# Build the release ZIP for the ESET website-list tool.
#
# One program: the window (kit/) that builds ESET's "List of blocked addresses" for the remote-access
# tools' websites, the generators it calls (src/eset/), and the ESET-aware undo tool (revert/).
# The Windows program block is a separate repo (pupontech/remote-access-tool-blocker); this ZIP must
# never carry App Control scripts or policies.
#
# This script is the single definition of the layout: CI runs it and asserts the result. Run from the
# repo root.
#
#     ./build/build-release.sh          # writes dist/*.zip + .sha256
#
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"
DATE="${1:-$(tr -d '\r\n' < VERSION)}"
DIST="$ROOT/dist"
mkdir -p "$DIST"

ZIP="$DIST/eset-website-list-$DATE.zip"

# Read the ZIP back with Python, not unzip: unzip is missing on some Windows runner images.
PY=""
for c in python python3 py; do
    if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import zipfile' >/dev/null 2>&1; then PY="$c"; break; fi
done
[ -n "$PY" ] || { echo "MISSING: python (needed to read the ZIP back)" >&2; exit 1; }
zlist() {   # member names, one per line, LF only
    "$PY" -c 'import sys,zipfile; sys.stdout.buffer.write("".join(n + "\n" for n in zipfile.ZipFile(sys.argv[1]).namelist()).encode())' "$1"
}
zread() {   # the bytes of the named members
    "$PY" -c 'import sys,zipfile; z = zipfile.ZipFile(sys.argv[1]); [sys.stdout.buffer.write(z.read(n)) for n in sys.argv[2:]]' "$@"
}

# newest file matching a glob, error if none
pick() {
    local pat="$1"; shift
    local hit
    hit=$(ls -1 "$@" 2>/dev/null | sort | tail -1 || true)
    if [ -z "$hit" ]; then echo "MISSING: no file matching $pat in $*" >&2; exit 1; fi
    printf '%s\n' "$hit"
}

URLGEN=$(pick   'Get-LolrmmUrlList.v*.ps1'     src/eset/Get-LolrmmUrlList.v*.ps1)
HIPSGEN=$(pick  'Get-LolrmmHipsList.v*.ps1'    src/eset/Get-LolrmmHipsList.v*.ps1)
REV_FULL=$(pick 'Revert-RemoteAccessBlock.v*.ps1' revert/Revert-RemoteAccessBlock.v*.ps1)
REV_INST=$(pick 'Install-ESET-Revert.v*.ps1'   revert/Install-ESET-Revert.v*.ps1)
GUIDE=revert/docs/eset-remove-guide.txt
[ -f "$GUIDE" ] || { echo "MISSING: $GUIDE" >&2; exit 1; }

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
cp VERSION "$STAGE/VERSION"
# the window and its engine (the kit's own tests stay in the repo)
cp kit/START-HERE.bat kit/Run-BlockWebsitesGui.bat kit/Block-The-Websites.ps1 "kit/How to use.html" "$STAGE/"
mkdir -p "$STAGE/gui"
cp kit/gui/Gui.Core.psm1 kit/gui/MainWindow.xaml kit/gui/Start-Gui.ps1 kit/gui/steps.json "$STAGE/gui/"
# the generators and the import guide
cp "$URLGEN" "$HIPSGEN" src/eset/HOW-TO-IMPORT.txt src/eset/Run-LolrmmUrlList.bat src/eset/Run-LolrmmHipsList.bat "$STAGE/"
# the ESET-aware undo tool and its guide
cp "$REV_INST" "$REV_FULL" revert/Run-Revert.bat "$STAGE/"
mkdir -p "$STAGE/revert-docs"
cp "$GUIDE" "$STAGE/revert-docs/"

# deterministic zip: fixed order
rm -f "$ZIP"
( cd "$STAGE" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | zip -q -X "$ZIP" -@ )

# ---------------------------------------------------------------- contracts on the REAL output
fail=0
list=$(zlist "$ZIP")
for f in START-HERE.bat Run-BlockWebsitesGui.bat Block-The-Websites.ps1 gui/Start-Gui.ps1 gui/steps.json \
         HOW-TO-IMPORT.txt revert-docs/eset-remove-guide.txt Run-Revert.bat; do
    echo "$list" | grep -qx "$f" || { echo "ERROR: $f missing from the ZIP"; fail=1; }
done
echo "$list" | grep -qE '^Install-ESET-Revert\.v'      || { echo "ERROR: no ESET undo installer"; fail=1; }
echo "$list" | grep -qE '^Revert-RemoteAccessBlock\.v' || { echo "ERROR: no full revert variant"; fail=1; }
if echo "$list" | grep -qE '(Install-RmmAppControl|Build-RmmAppControl|^policy/|WinOnly)'; then
    echo "ERROR: the ZIP contains App Control scripts or policies (they belong to remote-access-tool-blocker)"; fail=1
fi
[ "$fail" -eq 0 ] || exit 1

( cd "$DIST" && sha256sum "$(basename "$ZIP")" > "$(basename "$ZIP").sha256" )
echo '--- built ---'
( cd "$DIST" && sha256sum ./*.zip )
zlist "$ZIP" | sed 's|^|  |'
