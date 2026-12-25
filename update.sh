#!/usr/bin/env bash
# Refresh the two release pins as a regular Arch user. No Git changes are staged.
set -euo pipefail
cd "$(dirname -- "$0")"

base=https://github.com/stablyai/orca/releases/download
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
fetch() {
    curl --fail --silent --show-error --location --proto '=https' \
        --retry 3 --connect-timeout 15 --max-time 90 "$1"
}
fetch https://api.github.com/repos/stablyai/orca/releases/latest > "$tmp/release.json"
tag=$(jq -er '.tag_name' "$tmp/release.json")
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Unexpected release tag: $tag" >&2; exit 1; }
version=${tag#v}
current=$(sed -n 's/^pkgver=//p' PKGBUILD)
if (( $(vercmp "$version" "$current") < 0 )); then
    echo "Ignoring upstream downgrade from $current to $version."
    exit 0
fi

fetch "$base/$tag/orca-server-sha256sums.txt" > "$tmp/sums"
checksum() {
    local file="orca-server-linux-$1.tar.gz" hash
    hash=$(awk -v file="$file" '$2 == file {print $1}' "$tmp/sums")
    if [[ ! $hash =~ ^[a-f0-9]{64}$ ]] || ! jq -e --arg file "$file" --arg hash "sha256:$hash" \
        '[.assets[] | select(.name == $file) | .digest] == [$hash]' "$tmp/release.json" >/dev/null; then
        echo "Missing or inconsistent SHA-256 for $file" >&2
        return 1
    fi
    printf '%s\n' "$hash"
}
x64=$(checksum x64)
arm64=$(checksum arm64)
if [[ $current == "$version" ]]; then
    grep -Fxq "sha256sums_x86_64=('$x64')" PKGBUILD &&
        grep -Fxq "sha256sums_aarch64=('$arm64')" PKGBUILD ||
        { echo "Checksums changed at the same version, review manually." >&2; exit 1; }
    echo "Already tracking $tag."
    exit 0
fi

sed -e "s/^pkgver=.*/pkgver=$version/" -e 's/^pkgrel=.*/pkgrel=1/' \
    -e "s/^sha256sums_x86_64=.*/sha256sums_x86_64=('$x64')/" \
    -e "s/^sha256sums_aarch64=.*/sha256sums_aarch64=('$arm64')/" \
    PKGBUILD > "$tmp/PKGBUILD"
(cd "$tmp" && makepkg --printsrcinfo) > "$tmp/.SRCINFO"
grep -Fq "pkgver = $version" "$tmp/.SRCINFO"
grep -Fq "sha256sums_x86_64 = $x64" "$tmp/.SRCINFO"
grep -Fq "sha256sums_aarch64 = $arm64" "$tmp/.SRCINFO"
install -m644 "$tmp/PKGBUILD" "$tmp/.SRCINFO" .
echo "Updated $current to $version. Review the diff and run makepkg before merging."
