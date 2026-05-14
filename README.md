# Unreal Tournament macOS Installers

Automated installation scripts for classic Unreal Engine games on macOS, with native Apple Silicon support.

## Currently Supported

- **Unreal Tournament 99 (UT99)** - Game of the Year Edition
  - Native Apple Silicon (M1/M2/M3) support via OldUnreal v469e Metal renderer
  - Intel Mac support
  - Automated game data download from archive.org
  - Patch-only mode for updating without re-downloading game data

## Planned Support

- Unreal Gold
- Unreal Tournament 2004

## Unreal Tournament 99 Installation

### Prerequisites

- macOS 10.15 (Catalina) or later
- ~2 GB free disk space
- Internet connection

### Quick Start

```bash
# Clone the repository
git clone https://github.com/yourusername/unrealtournament.git
cd unrealtournament

# Make the script executable
chmod +x install_ut99_macos.sh

# Run full installation
./install_ut99_macos.sh
```

### Installation Modes

```bash
# Full installation (downloads game data + patch)
./install_ut99_macos.sh

# Patch-only mode (skips ISO download if assets verified)
./install_ut99_macos.sh -p
./install_ut99_macos.sh --patch-only

# Skip .uz decompression (game may handle compressed maps natively)
./install_ut99_macos.sh -s
./install_ut99_macos.sh --skip-decompress

# Combine modes
./install_ut99_macos.sh -p -s
```

### What Gets Installed

1. **UnrealTournament.app** - Installed to `/Applications/`
   - Native Apple Silicon binary (v469e)
   - New Metal renderer for modern macOS
   - Updated OpenGL and audio drivers

2. **Game Assets** - Installed to `~/Library/Application Support/Unreal Tournament/`
   - Maps (including compressed .uz files)
   - Textures
   - Sounds
   - Music
   - System (configuration files and binaries)

### Launching the Game

```bash
# From Finder
# Double-click UnrealTournament.app in Applications

# From Terminal
open /Applications/UnrealTournament.app
```

### Updating the Patch

To update to a newer version of the OldUnreal patch without re-downloading game data:

```bash
./install_ut99_macos.sh -p
```

This will:
- Verify existing game assets
- Download the latest patch
- Update the app bundle
- Skip the 2GB+ ISO download

### Troubleshooting

#### Game won't launch

- Ensure you have the System directory from the macOS patch (the script handles this automatically)
- Check that `~/Library/Application Support/Unreal Tournament/` exists and contains the required directories

#### Missing maps or textures

- Re-run the script with full installation mode
- Use `./install_ut99_macos.sh -s` to skip decompression if UCC fails

#### Decompression errors

If you encounter errors during .uz file decompression, use the skip flag:

```bash
./install_ut99_macos.sh -s
```

Modern UT v469e can handle compressed maps natively.

### Uninstalling

```bash
# Remove the app
rm -rf /Applications/UnrealTournament.app

# Remove game assets
rm -rf "$HOME/Library/Application Support/Unreal Tournament"
```

## Sources and References

### Official Sources

- **OldUnreal Project** - https://www.oldunreal.com/
  - Maintains the official UT99 patches
  - Provides native macOS builds with Apple Silicon support
  - GitHub: https://github.com/OldUnreal/UnrealTournamentPatches

- **Archive.org** - https://archive.org/details/ut-goty
  - Hosts the legally free Unreal Tournament GOTY ISO images
  - Officially sanctioned by OldUnreal with Epic Games' permission

### Documentation

- **OldUnreal README** - https://github.com/OldUnreal/UnrealTournamentPatches/blob/master/README.md
  - Official installation instructions
  - macOS-specific setup guide

- **Mac Source Ports** - https://www.macsourceports.com/game/unrealtournament/
  - Information about Apple Silicon support
  - Installation guidance for macOS

### Community Resources

- **UT99.org** - https://ut99.org/
  - Active UT99 community forum
  - Mods, maps, and community content

- **r/unrealtournament** - https://reddit.com/r/unrealtournament/
  - Reddit community for UT99 discussion
  - Guides and troubleshooting help

## Legal Information

Unreal Tournament GOTY is legally available for free from archive.org with permission from Epic Games. The OldUnreal project maintains the game with official approval from Epic Games.

## Contributing

Contributions are welcome! Areas for improvement:

- Installation scripts for Unreal Gold
- Installation scripts for Unreal Tournament 2004
- Additional verification checks
- Better error handling and user feedback
- Support for bonus packs and community content

## License

This installer script is provided as-is for educational and personal use. Unreal Tournament is property of Epic Games.

## Acknowledgments

- **OldUnreal Team** - For maintaining UT99 and providing native macOS builds
- **Epic Games** - For making UT99 legally available
- **Archive.org** - For hosting the game files
- **Mac Source Ports** - For Apple Silicon documentation and guidance
