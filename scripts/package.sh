#!/usr/bin/env bash
# Package the plasmoid as a .plasmoid file (zip archive).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR/.."
PACKAGE_DIR="$PROJECT_DIR/package"
OUTPUT="$PROJECT_DIR/workflowy-widget.plasmoid"

cd "$PACKAGE_DIR"
rm -f "$OUTPUT"
zip -r "$OUTPUT" . -x '*.git*' -x '__pycache__/*'

echo "Packaged: $OUTPUT"
echo ""
echo "Install with:  plasmapkg2 -i $OUTPUT"
echo "  or (Plasma 6): kpackagetool6 -t Plasma/Applet -i $OUTPUT"
