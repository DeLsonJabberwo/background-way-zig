#!/usr/bin/env bash
set -euo pipefail

REPO="DeLsonJabberwo/background-way-zig"
INSTALL_DIR="${PREFIX:-$HOME/.local/bin}"

# Detect architecture
ARCH="$(uname -m)"
case "$ARCH" in
    x86_64)
        TARGET="x86_64-linux"
        ;;
    aarch64|arm64)
        TARGET="aarch64-linux"
        ;;
    *)
        echo "Unsupported architecture: $ARCH"
        echo "Only x86_64 and aarch64 are supported."
        exit 1
        ;;
esac

ASSET="background-${TARGET}"
DEST="${INSTALL_DIR}/background"

echo "Installing background (${TARGET})..."
echo "Destination: $DEST"

# Create install directory if needed
mkdir -p "$INSTALL_DIR"

# Download latest release
LATEST_URL="https://github.com/${REPO}/releases/latest/download/${ASSET}"

echo "Downloading from: $LATEST_URL"
if command -v curl >/dev/null 2>&1; then
    curl -fsSL --proto '=https' "$LATEST_URL" -o "$DEST"
elif command -v wget >/dev/null 2>&1; then
    wget -q "$LATEST_URL" -O "$DEST"
else
    echo "Error: curl or wget is required."
    exit 1
fi

chmod +x "$DEST"

echo ""
echo "background installed successfully to: $DEST"

# Warn if install dir is not in PATH
if [[ ":${PATH}:" != *":${INSTALL_DIR}:"* ]]; then
    echo ""
    echo "WARNING: $INSTALL_DIR is not in your PATH."
    echo "Add it to your shell profile:"
    echo "    export PATH=\"${INSTALL_DIR}:\$PATH\""
fi
