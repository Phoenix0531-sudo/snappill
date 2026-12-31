#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$SCRIPT_DIR"

echo "Running Swift unit tests..."
swift test

echo "Building universal macOS binary (arm64 + x86_64)..."
swift build -c release --arch arm64 --arch x86_64

BIN_PATH="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/SnapPillMac"
APP_DIR="$SCRIPT_DIR/dist/SnapPill.app"
CONTENTS_DIR="$APP_DIR/Contents"

rm -rf "$APP_DIR" "$SCRIPT_DIR/dist/SnapPill-macOS.zip"
mkdir -p "$CONTENTS_DIR/MacOS" "$CONTENTS_DIR/Resources"

cp "$BIN_PATH" "$CONTENTS_DIR/MacOS/SnapPill"
chmod +x "$CONTENTS_DIR/MacOS/SnapPill"

cat > "$CONTENTS_DIR/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>SnapPill</string>
    <key>CFBundleIdentifier</key>
    <string>dev.hoangquocviet.snappill</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>SnapPill</string>
    <key>CFBundleDisplayName</key>
    <string>SnapPill</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright (c) 2026 Hoang Quoc Viet - MIT License</string>
</dict>
</plist>
EOF

# Ad-hoc sign so macOS Gatekeeper handles the bundle cleanly
codesign --force --deep --sign - "$APP_DIR" || true

cp "$ROOT_DIR/LICENSE" "$SCRIPT_DIR/dist/"
cp "$ROOT_DIR/THIRD-PARTY-NOTICES.md" "$SCRIPT_DIR/dist/"
cp "$ROOT_DIR/README.md" "$SCRIPT_DIR/dist/"

cd "$SCRIPT_DIR/dist"
ditto -c -k --sequesterRsrc --keepParent "SnapPill.app" "SnapPill-macOS.zip"
echo "Packaged: $SCRIPT_DIR/dist/SnapPill-macOS.zip"
ls -lh "$SCRIPT_DIR/dist/SnapPill-macOS.zip"
