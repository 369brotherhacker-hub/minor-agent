#!/bin/sh
# Minnow agent installer — one line for customers:
#
#   curl -fsSL https://releases.minnow.example/install.sh | sh
#
# Downloads the right binary + vendor public key, installs them, then runs
# the interactive setup wizard (domain, license, TLS). Re-run anytime; it
# never overwrites an existing config.
set -e

RELEASE_BASE="${MINNOW_RELEASE_URL:-https://github.com/369brotherhacker-hub/minor-agent/releases/latest/download}"

OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
ARCH="$(uname -m)"
case "$ARCH" in
  x86_64|amd64) ARCH="amd64" ;;
  arm64|aarch64) ARCH="arm64" ;;
  *) echo "unsupported architecture: $ARCH" >&2; exit 1 ;;
esac
[ "$OS" = "linux" ] || [ "$OS" = "darwin" ] || { echo "unsupported OS: $OS" >&2; exit 1; }

BIN="minnow-node-${OS}-${ARCH}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

echo ">> downloading $BIN"
curl -fsSL "$RELEASE_BASE/$BIN" -o "$TMP/minnow-node"
curl -fsSL "$RELEASE_BASE/vendor.pub" -o "$TMP/vendor.pub"
chmod +x "$TMP/minnow-node"

if [ "$(id -u)" = "0" ]; then
  PREFIX="${MINNOW_PREFIX:-/usr/local/bin}"
else
  PREFIX="${MINNOW_PREFIX:-$HOME/.local/bin}"
fi
mkdir -p "$PREFIX"
mv "$TMP/minnow-node" "$PREFIX/minnow-node"
mv "$TMP/vendor.pub"   "$PREFIX/vendor.pub"
echo ">> installed $PREFIX/minnow-node (+ vendor.pub)"

case ":$PATH:" in
  *":$PREFIX:"*) ;;
  *) echo ">> note: add $PREFIX to your PATH (export PATH=$PREFIX:\$PATH)" ;;
esac

echo ">> starting setup wizard"
exec "$PREFIX/minnow-node" "$@"
