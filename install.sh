#!/usr/bin/env bash
# ============================================================================
# CC-Privacy-Shield - Installer for Linux/macOS
# ============================================================================

set -euo pipefail

REPO_URL="https://raw.githubusercontent.com/StanleyChanH/CC-Privacy-Shield/main"
INSTALL_DIR="$HOME/.local/bin"
SCRIPT_NAME="claude-shield.sh"
LINK_NAME="claude-shield"

printf "\n  CC-Privacy-Shield Installer\n  -------------------------\n\n"

# Create install directory
mkdir -p "$INSTALL_DIR"

# Download script
printf "  Downloading %s...\n" "$SCRIPT_NAME"
if command -v curl &>/dev/null; then
    curl -fsSL "${REPO_URL}/${SCRIPT_NAME}" -o "${INSTALL_DIR}/${SCRIPT_NAME}"
elif command -v wget &>/dev/null; then
    wget -q "${REPO_URL}/${SCRIPT_NAME}" -O "${INSTALL_DIR}/${SCRIPT_NAME}"
else
    printf "  Error: curl or wget required.\n"
    exit 1
fi

# Set permissions
chmod +x "${INSTALL_DIR}/${SCRIPT_NAME}"

# Create symlink
ln -sf "${INSTALL_DIR}/${SCRIPT_NAME}" "${INSTALL_DIR}/${LINK_NAME}"

# Check PATH
if [[ ":$PATH:" != *":${INSTALL_DIR}:"* ]]; then
    printf "\n  Add %s to your PATH:\n" "$INSTALL_DIR"
    printf "    echo 'export PATH=\"%s:\$PATH\"' >> ~/.bashrc\n" "$INSTALL_DIR"
    printf "    source ~/.bashrc\n"
fi

printf "\n  Installed! Run with: claude-shield\n\n"
