#!/bin/sh
# Installs the practice CLI on macOS or Linux:
#
#   curl -fsSL https://raw.githubusercontent.com/Thurmann/homebrew-tap/main/practicecli/install.sh | sh
#
# Environment:
#   PRACTICECLI_VERSION      the version to install, such as 0.14.0 (default: the latest release)
#   PRACTICECLI_INSTALL_DIR  where to put practice (default: ~/.local/bin)
#   PRACTICECLI_MIRROR       serves <mirror>/latest and <mirror>/practicecli-v<VERSION>/<file>
#                            instead of GitHub
set -eu

tap_repo="Thurmann/homebrew-tap"
latest_url="https://raw.githubusercontent.com/$tap_repo/main/practicecli/latest"
releases_url="https://github.com/$tap_repo/releases/download"

die() {
  echo "practicecli install: $*" >&2
  exit 1
}

# fetch URL FILE downloads URL to FILE.
fetch() {
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$1" -o "$2"
  elif command -v wget >/dev/null 2>&1; then
    wget -q "$1" -O "$2"
  else
    die "curl or wget is needed"
  fi
}

# sha256 FILE prints the SHA-256 of FILE.
sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d ' ' -f 1
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | cut -d ' ' -f 1
  else
    die "sha256sum or shasum is needed"
  fi
}

detect_os() {
  case "$(uname -s)" in
    Darwin) echo darwin ;;
    Linux) echo linux ;;
    *) die "unsupported OS $(uname -s); on Windows, download practice-windows-amd64.exe from the release" ;;
  esac
}

detect_arch() {
  case "$(uname -m)" in
    x86_64 | amd64) echo amd64 ;;
    arm64 | aarch64) echo arm64 ;;
    *) die "unsupported CPU $(uname -m)" ;;
  esac
}

if [ -n "${PRACTICECLI_MIRROR:-}" ]; then
  latest_url="$PRACTICECLI_MIRROR/latest"
  releases_url="$PRACTICECLI_MIRROR"
fi
install_dir="${PRACTICECLI_INSTALL_DIR:-$HOME/.local/bin}"
os="$(detect_os)"
arch="$(detect_arch)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

version="${PRACTICECLI_VERSION:-}"
if [ -z "$version" ]; then
  fetch "$latest_url" "$tmp/latest" || die "could not read the latest version from $latest_url"
  version="$(tr -d ' \r\n' <"$tmp/latest")"
fi
version="${version#v}"

archive="practicecli_${version}_${os}_${arch}.tar.gz"
release="$releases_url/practicecli-v$version"
echo "Downloading practicecli $version for $os/$arch"
fetch "$release/$archive" "$tmp/$archive" || die "could not download $release/$archive"
fetch "$release/checksums.txt" "$tmp/checksums.txt" || die "could not download $release/checksums.txt"

want="$(awk -v f="$archive" '$2 == f { print $1 }' "$tmp/checksums.txt")"
[ -n "$want" ] || die "checksums.txt has no checksum for $archive"
[ "$(sha256 "$tmp/$archive")" = "$want" ] || die "checksum mismatch for $archive; nothing was installed"

tar -xzf "$tmp/$archive" -C "$tmp" practice
mkdir -p "$install_dir"
cp "$tmp/practice" "$install_dir/.practice.new"
chmod 755 "$install_dir/.practice.new"
mv -f "$install_dir/.practice.new" "$install_dir/practice"
echo "Installed $install_dir/practice"

case ":$PATH:" in
  *":$install_dir:"*) ;;
  *) echo "Add $install_dir to your PATH to run practice." ;;
esac
