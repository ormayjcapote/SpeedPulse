#!/bin/bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="SpeedPulse"
VERSION="1.0.0"
DIST_DIR="$PROJECT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
STAGING_DIR="$DIST_DIR/dmg_staging"
RW_DMG="$DIST_DIR/${APP_NAME}_temp_rw.dmg"
FINAL_DMG="$DIST_DIR/${APP_NAME}-${VERSION}-macOS.dmg"
VOL_NAME="$APP_NAME $VERSION"

# Build the .app bundle first if it doesn't exist
if [ ! -d "$APP_BUNDLE" ]; then
    echo "==> $APP_NAME.app not found; building app bundle first..."
    "$PROJECT_DIR/Scripts/build_app.sh"
fi

echo "==> Preparing DMG staging directory..."
rm -rf "$STAGING_DIR" "$RW_DMG" "$FINAL_DMG"
mkdir -p "$STAGING_DIR/.background"

cp -R "$APP_BUNDLE" "$STAGING_DIR/$APP_NAME.app"
ln -s /Applications "$STAGING_DIR/Applications"

# Custom volume icon
if [ -f "$APP_BUNDLE/Contents/Resources/AppIcon.icns" ]; then
    cp "$APP_BUNDLE/Contents/Resources/AppIcon.icns" "$STAGING_DIR/.VolumeIcon.icns"
fi

# Generate installer background graphic
swift "$PROJECT_DIR/Scripts/generate_dmg_background.swift" "$STAGING_DIR/.background/background.png"

echo "==> Creating temporary read-write disk image..."
hdiutil create \
    -srcfolder "$STAGING_DIR" \
    -volname "$VOL_NAME" \
    -fs HFS+ \
    -fsargs "-c c=64,a=16,e=16" \
    -format UDRW \
    -size 40m \
    "$RW_DMG"

# Try mounting to configure custom volume icon flag and Finder layout
MOUNT_DIR="/Volumes/$VOL_NAME"
if ATTACH_OUTPUT=$(hdiutil attach -readwrite -noverify -noautoopen "$RW_DMG" 2>&1); then
    DEVICE=$(echo "$ATTACH_OUTPUT" | grep -E '^/dev/' | head -n 1 | awk '{print $1}')
    ACTUAL_MOUNT=$(echo "$ATTACH_OUTPUT" | grep -E '/Volumes/' | head -n 1 | sed 's/.*\(\/Volumes\/.*\)/\1/')
    [ -n "$ACTUAL_MOUNT" ] && MOUNT_DIR="$ACTUAL_MOUNT"

    echo "==> Mounted at $MOUNT_DIR ($DEVICE)"

    # Enable custom volume icon bit
    if [ -f "$MOUNT_DIR/.VolumeIcon.icns" ]; then
        SetFile -c icnC "$MOUNT_DIR/.VolumeIcon.icns" || true
        SetFile -a C "$MOUNT_DIR" || true
    fi

    # Apply Finder window layout (icon positions, size, background image) if Finder automation is permitted
    osascript << EOF 2>/dev/null || echo "==> Note: Skipping Finder AppleScript layout (will still work cleanly)."
tell application "Finder"
    tell disk "$(basename "$MOUNT_DIR")"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {240, 180, 900, 580}
        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 96
        set background picture of viewOptions to file ".background:background.png"
        set position of item "$APP_NAME.app" of container window to {180, 195}
        set position of item "Applications" of container window to {480, 195}
        close
        open
        update without registering applications
        delay 1
        close
    end tell
end tell
EOF

    sync
    hdiutil detach "$DEVICE" -quiet || hdiutil detach "$MOUNT_DIR" -force -quiet || true
else
    echo "==> Note: Could not mount RW image in this environment; creating compressed DMG directly."
fi

echo "==> Compressing final read-only DMG (UDZO)..."
hdiutil convert "$RW_DMG" \
    -format UDZO \
    -imagekey zlib-level=9 \
    -o "$FINAL_DMG"

rm -rf "$RW_DMG" "$STAGING_DIR"

echo "==> Verifying DMG integrity..."
hdiutil verify "$FINAL_DMG"

echo "==> Done! Installer created at:"
echo "    $FINAL_DMG"
ls -lh "$FINAL_DMG"
shasum -a 256 "$FINAL_DMG"
