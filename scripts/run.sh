#!/usr/bin/env bash
# Run the plasmoid in plasmoidviewer for development/testing.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_DIR="$SCRIPT_DIR/../package"

if command -v plasmoidviewer &>/dev/null; then
    echo "Launching in plasmoidviewer..."
    plasmoidviewer -a "$PACKAGE_DIR"
else
    echo "Error: plasmoidviewer not found."
    echo "Install plasma-sdk (Plasma 5) or plasma-sdk6 (Plasma 6)."
    exit 1
fi
