#!/usr/bin/env bash
# PasteBar build script — uses raw swiftc, zero SPM, zero xctest, zero deps
set -euo pipefail

APP="PasteBar"
BUNDLE="${APP}.app"
BUILD=".build"
SRC="PasteBar"

RED='\033[0;31m'; GRN='\033[0;32m'; YLW='\033[1;33m'; NC='\033[0m'

echo -e "${YLW}=== PasteBar Builder ===${NC}"

# ── Check swiftc ──────────────────────────────────────────────────────────
if ! command -v swiftc &>/dev/null; then
  echo -e "${RED}swiftc not found. Run: xcode-select --install${NC}"
  exit 1
fi
SWIFT_VERSION=$(swiftc --version 2>&1 | head -1)
echo "Compiler: $SWIFT_VERSION"

# ── SDK path ──────────────────────────────────────────────────────────────
SDK=$(xcrun --sdk macosx --show-sdk-path 2>/dev/null)
if [ -z "$SDK" ]; then
  echo -e "${RED}Could not find macOS SDK. Is xcode-select set up?${NC}"
  echo "Run: xcode-select --install"
  exit 1
fi
echo "SDK: $SDK"

# ── Source files ──────────────────────────────────────────────────────────
SOURCES=$(find "$SRC" -name "*.swift" | sort | tr '\n' ' ')
COUNT=$(find "$SRC" -name "*.swift" | wc -l | tr -d ' ')
echo "Sources: $COUNT .swift files"

rm -rf "$BUILD"
mkdir -p "$BUILD"

# ── Detect host arch ──────────────────────────────────────────────────────
HOST_ARCH=$(uname -m)          # arm64 or x86_64
OTHER_ARCH=$( [ "$HOST_ARCH" = "arm64" ] && echo "x86_64" || echo "arm64" )

FRAMEWORKS="-framework AppKit -framework Carbon -framework Foundation -framework CoreGraphics"

# ── Compile host arch ─────────────────────────────────────────────────────
echo "Compiling ${HOST_ARCH}…"
swiftc -O \
  -target "${HOST_ARCH}-apple-macos11" \
  -sdk "$SDK" \
  $FRAMEWORKS \
  -o "$BUILD/${APP}_${HOST_ARCH}" \
  $SOURCES
echo -e "${GRN}✓ ${HOST_ARCH} compiled${NC}"

# ── Compile other arch (optional, makes universal binary) ─────────────────
echo "Compiling ${OTHER_ARCH} (universal)…"
if swiftc -O \
  -target "${OTHER_ARCH}-apple-macos11" \
  -sdk "$SDK" \
  $FRAMEWORKS \
  -o "$BUILD/${APP}_${OTHER_ARCH}" \
  $SOURCES 2>/dev/null; then
  lipo -create \
    "$BUILD/${APP}_${HOST_ARCH}" \
    "$BUILD/${APP}_${OTHER_ARCH}" \
    -output "$BUILD/$APP"
  echo -e "${GRN}✓ Universal binary (arm64 + x86_64)${NC}"
else
  cp "$BUILD/${APP}_${HOST_ARCH}" "$BUILD/$APP"
  echo "✓ Single arch (${HOST_ARCH})"
fi

# ── Assemble .app bundle ──────────────────────────────────────────────────
rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS"
mkdir -p "$BUNDLE/Contents/Resources"

cp "$BUILD/$APP"  "$BUNDLE/Contents/MacOS/$APP"
chmod +x          "$BUNDLE/Contents/MacOS/$APP"
cp "Info.plist"   "$BUNDLE/Contents/Info.plist"

echo ""
echo -e "${GRN}✓ ${BUNDLE} ready${NC}"
echo ""
echo "  Run:     open ${BUNDLE}"
echo "  Install: cp -r ${BUNDLE} /Applications/ && open /Applications/${BUNDLE}"
echo ""
echo -e "${YLW}On first launch, grant Accessibility access when prompted:${NC}"
echo "  System Preferences → Security & Privacy → Privacy → Accessibility → add PasteBar"
