#!/usr/bin/env bash
# PasteBar installer
# Usage: curl -fsSL https://raw.githubusercontent.com/msunitha1982/PasteBar/main/install.sh | bash

set -euo pipefail

REPO="msunitha1982/PasteBar"   # ← GitHub Actions replaces this automatically on release
APP="PasteBar"
INSTALL_DIR="/Applications"

RED='\033[0;31m'; GRN='\033[0;32m'; YLW='\033[1;33m'; BLD='\033[1m'; NC='\033[0m'

echo ""
echo -e "${BLD}PasteBar Installer${NC}"
echo "────────────────────────────────────"

# ── Check macOS version ───────────────────────────────────────────────────
OS_VER=$(sw_vers -productVersion)
MAJOR=$(echo "$OS_VER" | cut -d. -f1)
if [ "$MAJOR" -lt 11 ]; then
  echo -e "${RED}✗ PasteBar requires macOS Big Sur (11.0) or later.${NC}"
  echo "  You have: macOS $OS_VER"
  exit 1
fi
echo -e "  macOS $OS_VER ${GRN}✓${NC}"

# ── Check for Local Installation ──────────────────────────────────────────
if [ -f "./build.sh" ] && [ -d "./PasteBar" ]; then
  echo -e "${YLW}  Local source files detected. Building and installing from local source...${NC}"
  
  # 1. Run local build
  chmod +x ./build.sh
  ./build.sh
  
  # 2. Install
  echo "  Installing to $INSTALL_DIR..."
  rm -rf "$INSTALL_DIR/$APP.app"
  cp -r "$APP.app" "$INSTALL_DIR/$APP.app"
  
  # 3. Remove quarantine (so macOS doesn't block unsigned app on first open)
  xattr -dr com.apple.quarantine "$INSTALL_DIR/$APP.app" 2>/dev/null || true
  
  # 4. Launch
  echo -e "${BLD}Launching PasteBar...${NC}"
  open "$INSTALL_DIR/$APP.app"
  
  echo ""
  echo -e "${BLD}Almost done!${NC}"
  echo "────────────────────────────────────"
  echo "PasteBar lives in your menu bar (top-right, clipboard icon)."
  echo ""
  echo -e "${YLW}One required step:${NC} grant Accessibility access so PasteBar"
  echo "can paste items into other apps."
  echo ""
  echo "  System Preferences → Security & Privacy"
  echo "  → Privacy → Accessibility → add PasteBar ✓"
  echo ""
  echo -e "Press ${BLD}⌘⇧V${NC} anywhere to open your clipboard history."
  echo ""
  exit 0
fi

# ── Find latest release URL ───────────────────────────────────────────────
echo "  Fetching latest release..."
LATEST_URL=$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" \
  | grep '"browser_download_url"' \
  | grep 'PasteBar.zip' \
  | sed 's/.*"browser_download_url": "\(.*\)".*/\1/')

if [ -z "$LATEST_URL" ]; then
  # No release yet — fall back to building from source
  echo -e "${YLW}  No pre-built release found. Building from source...${NC}"
  build_from_source
  exit 0
fi

echo -e "  Downloading PasteBar.app..."
TMP=$(mktemp -d)
curl -fsSL "$LATEST_URL" -o "$TMP/PasteBar.zip"

# ── Install ───────────────────────────────────────────────────────────────
echo "  Installing to $INSTALL_DIR..."
unzip -q "$TMP/PasteBar.zip" -d "$TMP"
rm -rf "$INSTALL_DIR/$APP.app"
cp -r "$TMP/$APP.app" "$INSTALL_DIR/$APP.app"
rm -rf "$TMP"

echo -e "${GRN}  ✓ PasteBar installed!${NC}"
echo ""

# ── Remove quarantine (so macOS doesn't block unsigned app on first open) ─
xattr -dr com.apple.quarantine "$INSTALL_DIR/$APP.app" 2>/dev/null || true

# ── Launch ────────────────────────────────────────────────────────────────
echo -e "${BLD}Launching PasteBar...${NC}"
open "$INSTALL_DIR/$APP.app"

echo ""
echo -e "${BLD}Almost done!${NC}"
echo "────────────────────────────────────"
echo "PasteBar lives in your menu bar (top-right, clipboard icon)."
echo ""
echo -e "${YLW}One required step:${NC} grant Accessibility access so PasteBar"
echo "can paste items into other apps."
echo ""
echo "  System Preferences → Security & Privacy"
echo "  → Privacy → Accessibility → add PasteBar ✓"
echo ""
echo -e "Press ${BLD}⌘⇧V${NC} anywhere to open your clipboard history."
echo ""

# ── Build from source fallback ────────────────────────────────────────────
build_from_source() {
  echo "  Checking for Swift compiler..."
  if ! command -v swiftc &>/dev/null; then
    echo -e "${YLW}  Swift compiler not found. Launching Xcode Command Line Tools installer...${NC}"
    echo "  (Please click 'Install' on the macOS dialog that appears)"
    xcode-select --install
    
    echo -n "  Waiting for installation to complete (press Ctrl+C to cancel)"
    while ! command -v swiftc &>/dev/null; do
      echo -n "."
      sleep 5
    done
    echo ""
    echo -e "${GRN}  ✓ Xcode Command Line Tools installed!${NC}"
  fi

  TMP=$(mktemp -d)
  echo "  Cloning PasteBar..."
  git clone --depth 1 "https://github.com/${REPO}.git" "$TMP/PasteBar"
  cd "$TMP/PasteBar"
  chmod +x build.sh
  ./build.sh
  rm -rf "$INSTALL_DIR/$APP.app"
  cp -r "$APP.app" "$INSTALL_DIR/$APP.app"
  rm -rf "$TMP"
  xattr -dr com.apple.quarantine "$INSTALL_DIR/$APP.app" 2>/dev/null || true
  open "$INSTALL_DIR/$APP.app"
}
