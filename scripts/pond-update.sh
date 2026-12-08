#!/usr/bin/env bash
# Move the dive.sh desktop to Pond's newest commit, if dive.sh's patches
# still apply to it.
#
#   scripts/pond-update.sh [--summary FILE]
#
# Exit codes:  0 = updated the PKGBUILDs to the new commit
#             10 = already on Pond's latest commit
#             20 = Pond has updates, but a dive.sh patch no longer applies
#                  (nothing changed; FILE says which patch)
# Used by ./dive.sh pond-update and by .github/workflows/pond-update.yml.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
POND=https://github.com/bflycomputer/pond-interface.git
PKGS=(dive-shell dive-lockscreen dive-wallpaper dive-screenshot)
SUMMARY=/dev/null
[[ ${1:-} == --summary ]] && SUMMARY=$2

out() { [[ -n ${GITHUB_OUTPUT:-} ]] && echo "$1=$2" >> "$GITHUB_OUTPUT"; return 0; }

current=$(sed -n 's/^_commit=//p' "$HERE/packages/dive-shell/PKGBUILD")
latest=$(git ls-remote "$POND" HEAD | cut -f1)
out current "$current"; out latest "$latest"; out short "${latest:0:7}"

if [[ $current == "$latest" ]]; then
  echo "Already on Pond's latest commit (${current:0:7})."
  exit 10
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo "Pond has moved: ${current:0:7} → ${latest:0:7}. Fetching..."
git clone -q --filter=blob:none "$POND" "$tmp/pond-interface"
git -C "$tmp/pond-interface" checkout -q "$latest"
changes=$(git -C "$tmp/pond-interface" log --format='- %s (`%h`)' "$current..$latest" 2>/dev/null || true)
count=$(grep -c '^- ' <<<"$changes" || true)

echo "Testing the dive.sh patches against it..."
set +e
results=$(python3 "$HERE/desktop/patch.py" "$tmp/pond-interface" 2>&1)
patched=$?
set -e
echo "$results"

{
  echo "Pond moved from \`${current:0:7}\` to \`${latest:0:7}\` ($count commits)."
  echo
  echo "### What changed in Pond"
  echo "${changes:-_(could not list the commits)_}"
  echo
  echo "### dive.sh patches"
  echo '```'
  echo "$results"
  echo '```'
} > "$SUMMARY"

if (( patched != 0 )); then
  echo
  echo "A dive.sh patch no longer matches Pond's code, so nothing was changed."
  echo "Fix the pattern in desktop/patch.py (the FAILED line says which), then run this again."
  exit 20
fi

version="0.3.0.r$(date +%Y%m%d)"
for p in "${PKGS[@]}"; do
  sed -i -e "s/^_commit=.*/_commit=$latest/" -e "s/^pkgver=.*/pkgver=$version/" -e "s/^pkgrel=.*/pkgrel=1/" \
    "$HERE/packages/$p/PKGBUILD"
done
echo
echo "Updated ${PKGS[*]} to Pond ${latest:0:7} (version $version)."
exit 0
