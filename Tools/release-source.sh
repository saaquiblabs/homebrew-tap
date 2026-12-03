#!/bin/sh
# Serve a release's source tarball from GitHub Releases, so GitHub counts its downloads.
#
#   Tools/release-source.sh curtain 0.5.1
#   Tools/release-source.sh lost-buttons 0.4.4
#
# Homebrew used to fetch /archive/refs/tags/vX.tar.gz, which GitHub never counts. This script
# downloads that same archive (same bytes, same sha256, same top folder NAME-VERSION/), uploads it
# to the tag's GitHub release as NAME-VERSION.tar.gz, and points the cask or formula's url and
# sha256 at it. Each brew install or upgrade then shows up as one download on the release; the apps
# themselves still make no network requests.
#
# Run it after `gh release create vX.Y.Z` and instead of editing url/sha256 by hand. Safe to rerun:
# an asset already there is checked, not replaced.
set -eu

name=${1:?usage: $0 <curtain|lost-buttons> <version>}
version=${2:?usage: $0 <curtain|lost-buttons> <version>}
repo="saaquiblabs/$name"
tag="v$version"
asset="$name-$version.tar.gz"
here=$(cd "$(dirname "$0")/.." && pwd)

case $name in
  curtain) file="$here/Casks/curtain.rb" ;;
  lost-buttons) file="$here/Formula/lost-buttons.rb" ;;
  *) echo "unknown app: $name" >&2; exit 64 ;;
esac

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

curl -fsSL -o "$work/$asset" "https://github.com/$repo/archive/refs/tags/$tag.tar.gz"
top=$(tar tzf "$work/$asset" | head -1)
[ "$top" = "$name-$version/" ] || { echo "unexpected top folder: $top" >&2; exit 1; }
sha=$(shasum -a 256 "$work/$asset" | cut -d' ' -f1)

gh release view "$tag" -R "$repo" >/dev/null || {
  echo "no GitHub release for $tag yet: run gh release create $tag first" >&2; exit 1; }

if gh release view "$tag" -R "$repo" --json assets -q '.assets[].name' | grep -qx "$asset"; then
  gh release download "$tag" -R "$repo" -p "$asset" -O "$work/existing.tar.gz"
  have=$(shasum -a 256 "$work/existing.tar.gz" | cut -d' ' -f1)
  [ "$have" = "$sha" ] || { echo "$asset on the release differs from the tag archive" >&2; exit 1; }
  echo "$asset already on $tag"
else
  gh release upload "$tag" -R "$repo" "$work/$asset"
  echo "uploaded $asset to $tag"
fi

# Point the cask/formula at the asset (the cask keeps #{version} in its url).
if [ "$name" = curtain ]; then
  url='https://github.com/saaquiblabs/curtain/releases/download/v#{version}/curtain-#{version}.tar.gz'
  sed -i '' -E \
    -e "s|^  version \".*\"|  version \"$version\"|" \
    -e "s|^  sha256 \".*\"|  sha256 \"$sha\"|" \
    -e "s|^  url \".*\"|  url \"$url\"|" "$file"
else
  url="https://github.com/$repo/releases/download/$tag/$asset"
  sed -i '' -E \
    -e "s|^  url \".*\"|  url \"$url\"|" \
    -e "s|^  sha256 \".*\"|  sha256 \"$sha\"|" "$file"
fi

echo "$file -> $asset ($sha)"
