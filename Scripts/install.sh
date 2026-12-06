#!/bin/sh
# Baut die Release-Version und legt sie nach /Applications/pdf-dodo.app.
# Aufruf im Projektordner:  Scripts/install.sh
# Eine schon gebaute App installieren (z. B. die beglaubigte aus Scripts/release.sh), ohne neu zu bauen:
#   Scripts/install.sh .build/dist/pdf-dodo.app
#
# Wichtig ist der Schluss: Wird die App an derselben Stelle nur ersetzt, zeigt macOS weiter das zwischengespeicherte
# (leere) Symbol. Erst ein neues Änderungsdatum und die erneute Anmeldung bei den Launch Services holen das echte Icon.
set -e
cd "$(dirname "$0")/.."
TARGET="/Applications/pdf-dodo.app"
BUILT=".build/xcode/Build/Products/Release/pdf-dodo.app"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

if [ -n "$1" ]; then
    BUILT="$1"
    [ -d "$BUILT" ] || { echo "$BUILT fehlt." >&2; exit 1; }
else
    LOG=$(mktemp)
    if ! xcodebuild -project pdf-dodo.xcodeproj -scheme pdf-dodo -configuration Release -derivedDataPath .build/xcode \
            build > "$LOG" 2>&1; then
        grep -E "error:" "$LOG" | head -20 >&2
        echo "Build fehlgeschlagen – /Applications bleibt unverändert. Protokoll: $LOG" >&2
        exit 1
    fi
    grep -E "warning: unre|BUILD |^Build-Nummer" "$LOG" || true
    rm -f "$LOG"
    [ -d "$BUILT" ] || { echo "Build fehlgeschlagen: $BUILT fehlt." >&2; exit 1; }
fi
codesign --verify --deep --strict "$BUILT"

if pgrep -x pdf-dodo >/dev/null; then
    echo "pdf-dodo läuft noch – bitte beenden und das Skript erneut starten." >&2
    exit 1
fi

# Erst daneben kopieren, dann tauschen: Bricht das Kopieren ab, bleibt die bisherige App erhalten.
NEW="$TARGET.neu"
rm -rf "$NEW"
ditto "$BUILT" "$NEW"
codesign --verify --deep --strict "$NEW"
rm -rf "$TARGET"
mv "$NEW" "$TARGET"
touch "$TARGET"
"$LSREGISTER" -f "$TARGET"

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$TARGET/Contents/Info.plist")
BUILD=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" "$TARGET/Contents/Info.plist")
codesign --verify --deep --strict "$TARGET"
echo "Installiert: $TARGET – Version $VERSION (Build $BUILD), $(lipo -archs "$TARGET/Contents/MacOS/pdf-dodo")"
