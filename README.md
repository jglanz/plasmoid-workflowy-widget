# WorkFlowy Plasmoid Widget

A KDE Plasma desktop widget that displays your WorkFlowy nodes filtered by tag. Works as a native plasmoid that can be added to your desktop, panel, or run standalone with `plasmoidviewer`.

## Features

- **Tag-based filtering** - Show nodes matching any tag (default: `#in-progress`)
- **Auto-refresh** - Configurable interval from 1 to 60 minutes (default: 5)
- **Manual refresh** - Click the refresh button any time
- **Pin on top** - Keep the widget above other windows
- **Completed nodes** - Optionally show or hide completed items
- **Compact panel mode** - Shows an icon with a badge count in panel mode
- **Node preview** - Displays node name and the first 120 characters of the note
- **Click to open** - Click any node to open WorkFlowy filtered to your tag
- **HTML stripping** - Cleanly displays WorkFlowy's HTML-formatted content
- **Settings dialog** - Configure API key, tag, refresh interval, and more

## Requirements

- KDE Plasma 5 (also compatible with Plasma 6)
- `plasma-sdk` package (for `plasmoidviewer` standalone testing)

## Getting Your API Key

1. Go to [workflowy.com/api-key](https://workflowy.com/api-key)
2. Copy the generated API key
3. Paste it into the widget's settings

## Installation

### From source

```bash
./scripts/install.sh
```

This auto-detects your Plasma version and installs using the appropriate tool (`kpackagetool5`, `kpackagetool6`, or `plasmapkg2`).

### From .plasmoid package

```bash
# Build the package
./scripts/package.sh

# Install
plasmapkg2 -i workflowy-widget.plasmoid        # Plasma 5
kpackagetool6 -t Plasma/Applet -i workflowy-widget.plasmoid  # Plasma 6
```

## Running Standalone

```bash
# Using the run script
./scripts/run.sh

# Or directly with plasmoidviewer
plasmoidviewer -a ./package
```

## Uninstallation

```bash
./scripts/uninstall.sh
```

## Configuration

Open the widget settings (gear icon) to configure:

| Setting | Default | Description |
|---------|---------|-------------|
| API Key | *(empty)* | Your WorkFlowy API key (stored locally, masked in UI) |
| Tag filter | `#in-progress` | Tag to filter nodes by (case-insensitive) |
| Refresh interval | 5 min | Auto-refresh period (1-60 minutes) |
| Show completed | Off | Include completed nodes in the list |
| Pin on top | Off | Keep widget above other windows |

## Testing

The JavaScript logic can be tested with Node.js:

```bash
node tests/test_workflowy.js
```

## Project Structure

```
plasmoid-workflowy-widget/
├── package/
│   ├── metadata.desktop        # Plasma 5 metadata
│   ├── metadata.json           # Plasma 6 metadata
│   └── contents/
│       ├── config/
│       │   ├── main.xml        # Configuration schema (kcfg)
│       │   └── config.qml      # Configuration model
│       ├── js/
│       │   └── workflowy.js    # WorkFlowy API client
│       └── ui/
│           ├── main.qml        # Main widget UI
│           └── ConfigGeneral.qml  # Settings dialog
├── scripts/
│   ├── install.sh              # Install plasmoid
│   ├── uninstall.sh            # Remove plasmoid
│   ├── package.sh              # Build .plasmoid file
│   └── run.sh                  # Launch in plasmoidviewer
├── tests/
│   └── test_workflowy.js       # Unit tests (Node.js)
├── .gitignore
└── README.md
```

## API Notes

- Uses the WorkFlowy export API (`GET /api/v1/nodes-export`)
- Rate limited to 1 request per minute by WorkFlowy
- Authentication via Bearer token
- All filtering is done client-side after export

## License

GPL-3.0
