#!/bin/bash
set -euo pipefail

# Unreal Tournament 99 macOS Installer for Apple Silicon
# Downloads game assets from archive.org and OldUnreal patch
# Installs to /Applications and ~/Library/Application Support/Unreal Tournament

VERSION="469e"
OLD_UNREAL_PATCH_URL="https://github.com/OldUnreal/UnrealTournamentPatches/releases/download/v${VERSION}/OldUnreal-UTPatch${VERSION}-macOS.dmg"
ARCHIVE_CD1_URL="https://archive.org/download/ut-goty/UT_GOTY_CD1.iso"
ARCHIVE_CD2_URL="https://archive.org/download/ut-goty/UT_GOTY_CD2.iso"

APP_PATH="/Applications/UnrealTournament.app"
ASSETS_DIR="$HOME/Library/Application Support/Unreal Tournament"
TEMP_DIR=$(mktemp -d)

# Terminal colors
_use_color() { [[ -t 1 ]] && tput colors 2>/dev/null | grep -qE '^[1-9]'; }
if _use_color; then
    _R=$'\033[0;31m'  _G=$'\033[0;32m'  _Y=$'\033[1;33m'
    _C=$'\033[0;36m'  _B=$'\033[1m'      _N=$'\033[0m'
else
    _R='' _G='' _Y='' _C='' _B='' _N=''
fi

info()  { printf "${_G}  ✓ %s${_N}\n" "$*"; }
warn()  { printf "${_Y}  ⚠ %s${_N}\n" "$*"; }
err()   { printf "${_R}  ✗ %s${_N}\n" "$*" >&2; }
step()  { printf "\n${_B}${_C}━━━ %s ━━━${_N}\n" "$*"; }

step "Unreal Tournament 99 macOS Installer"
step "For Apple Silicon (M1/M2/M3) Macs"

# Check we're on a mac
if [ "$(uname)" != "Darwin" ]; then
    err "This script is for macOS only"
    exit 1
fi

# Check for Apple Silicon
MAC_ARM=false
case "$(uname -m)" in
    arm64)  MAC_ARM=true; info "Apple Silicon (arm64) detected - UT99 v${VERSION} runs natively" ;;
    x86_64) info "Intel Mac (x86_64) detected" ;;
    *)      err "Unsupported architecture: $(uname -m)"; exit 1 ;;
esac

# Check for patch-only mode
PATCH_ONLY=false
SKIP_DECOMPRESS=false
if [[ "${1:-}" == "--patch-only" ]] || [[ "${1:-}" == "-p" ]]; then
    PATCH_ONLY=true
    info "Patch-only mode: will only update the app, skip game data download"
fi
if [[ "${1:-}" == "--skip-decompress" ]] || [[ "${1:-}" == "-s" ]]; then
    SKIP_DECOMPRESS=true
    info "Skip decompression: will leave .uz files as-is (game may handle them)"
fi

echo ""
echo "Usage:"
echo "  ./install_ut99_macos.sh          # Full installation"
echo "  ./install_ut99_macos.sh -p      # Patch-only mode (skip ISO if assets verified)"
echo "  ./install_ut99_macos.sh --patch-only  # Same as -p"
echo "  ./install_ut99_macos.sh -s      # Skip .uz decompression (game may handle them)"
echo "  ./install_ut99_macos.sh --skip-decompress  # Same as -s"
echo ""
echo "This script will:"
echo "1. Download Unreal Tournament GOTY ISO from archive.org (unless patch-only mode)"
echo "2. Download OldUnreal patch v${VERSION} for macOS"
echo "3. Extract game assets from the ISO (unless patch-only mode)"
echo "4. Install UnrealTournament.app to /Applications"
echo "5. Copy game assets to ~/Library/Application Support/Unreal Tournament (unless patch-only mode)"
echo "6. Decompress .uz map files (unless patch-only mode or --skip-decompress)"
echo ""
echo "Press Enter to continue or Ctrl+C to cancel"
read

# Function to ask about skipping existing files
ask_skip() {
    local item="$1"
    echo ""
    echo "$item already exists."
    echo "Skip download and use existing? (y/n)"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        return 0
    else
        return 1
    fi
}

# Function to verify existing game assets
verify_assets() {
    local assets_dir="$1"
    local errors=0
    
    if [ ! -d "$assets_dir" ]; then
        return 1
    fi
    
    # Check for required directories
    for dir in Maps Textures Music Sounds System; do
        if [ ! -d "$assets_dir/$dir" ]; then
            warn "Missing directory: $dir"
            ((errors++))
        fi
    done
    
    # Check for .u files in System (should have at least 20)
    if [ -d "$assets_dir/System" ]; then
        u_count=$(find "$assets_dir/System" -name '*.u' -type f 2>/dev/null | wc -l | tr -d ' ')
        if [ "$u_count" -lt 20 ]; then
            warn "Only $u_count .u files in System/ (expected 20+)"
            ((errors++))
        else
            info "Found $u_count .u files in System/"
        fi
    fi
    
    # Check for map files
    if [ -d "$assets_dir/Maps" ]; then
        map_count=$(find "$assets_dir/Maps" -name '*.unr' -type f 2>/dev/null | wc -l | tr -d ' ')
        if [ "$map_count" -lt 10 ]; then
            warn "Only $map_count .unr files in Maps/ (expected 10+)"
            ((errors++))
        else
            info "Found $map_count .unr files in Maps/"
        fi
    fi
    
    return $errors
}

# Function to download with progress
download_file() {
    local url="$1"
    local output="$2"
    local name="$3"
    
    if [ -f "$output" ]; then
        if ask_skip "$name"; then
            info "Using existing $name"
            return 0
        fi
        rm -f "$output"
    fi
    
    echo "Downloading $name..."
    curl -fSL --connect-timeout 15 --retry 3 --retry-delay 2 \
         --retry-all-errors --progress-bar \
         --max-filesize 3221225472 -o "$output" "$url"
    echo ""
    info "Downloaded $name"
}

# Download the macOS patch
PATCH_FILE="$TEMP_DIR/OldUnreal-UTPatch${VERSION}-macOS.dmg"
download_file "$OLD_UNREAL_PATCH_URL" "$PATCH_FILE" "OldUnreal patch v${VERSION}"

# Check if we can skip ISO download (patch-only mode or verified assets)
SKIP_ISO=false
if $PATCH_ONLY; then
    if verify_assets "$ASSETS_DIR"; then
        info "Game assets verified - skipping ISO download"
        SKIP_ISO=true
    else
        warn "Game assets verification failed - will download ISO"
        SKIP_ISO=false
    fi
elif [ -d "$ASSETS_DIR" ]; then
    if verify_assets "$ASSETS_DIR"; then
        echo ""
        echo "Valid game assets already exist at: $ASSETS_DIR"
        echo "Skip ISO download and use existing assets? (y/n)"
        read -r response
        if [[ "$response" =~ ^[Yy]$ ]]; then
            info "Skipping ISO download - using existing assets"
            SKIP_ISO=true
        fi
    fi
fi

# Download ISOs only if needed
if [ "$SKIP_ISO" = false ]; then
    # Download CD1 ISO
    CD1_FILE="$TEMP_DIR/UT_GOTY_CD1.iso"
    download_file "$ARCHIVE_CD1_URL" "$CD1_FILE" "UT GOTY CD1"

    # Download CD2 ISO
    CD2_FILE="$TEMP_DIR/UT_GOTY_CD2.iso"
    download_file "$ARCHIVE_CD2_URL" "$CD2_FILE" "UT GOTY CD2"
else
    info "Skipping ISO download (patch-only mode)"
fi

# Mount the macOS patch DMG
echo ""
echo "Mounting OldUnreal patch DMG..."
hdiutil attach "$PATCH_FILE" -mountpoint "$TEMP_DIR/patch" -quiet -nobrowse

# Check if app already exists
if [ -d "$APP_PATH" ]; then
    echo ""
    echo "UnrealTournament.app already exists in /Applications"
    echo "Overwrite? (y/n)"
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        echo "Skipping app installation"
        hdiutil detach "$TEMP_DIR/patch" -quiet
    else
        echo "Removing existing app..."
        rm -rf "$APP_PATH"
        echo "Copying UnrealTournament.app to /Applications..."
        cp -R "$TEMP_DIR/patch/UnrealTournament.app" /Applications
        
        # Copy System directory from macOS patch (contains ini files and updated binaries)
        if [ -d "$TEMP_DIR/patch/System" ]; then
            echo "Copying System directory from macOS patch..."
            mkdir -p "$ASSETS_DIR"
            cp -R "$TEMP_DIR/patch/System" "$ASSETS_DIR/"
        fi
        
        hdiutil detach "$TEMP_DIR/patch" -quiet
    fi
else
    echo "Copying UnrealTournament.app to /Applications..."
    cp -R "$TEMP_DIR/patch/UnrealTournament.app" /Applications
    
    # Copy System directory from macOS patch (contains ini files and updated binaries)
    if [ -d "$TEMP_DIR/patch/System" ]; then
        echo "Copying System directory from macOS patch..."
        mkdir -p "$ASSETS_DIR"
        cp -R "$TEMP_DIR/patch/System" "$ASSETS_DIR/"
    fi
    
    hdiutil detach "$TEMP_DIR/patch" -quiet
fi

# Mount CD1 ISO and extract assets (only if not skipped)
if [ "$SKIP_ISO" = false ]; then
    # Mount CD1 ISO
    echo ""
    echo "Mounting CD1 ISO..."
    hdiutil attach "$CD1_FILE" -mountpoint "$TEMP_DIR/cd1" -quiet -nobrowse

    # Check if assets directory exists
    if [ -d "$ASSETS_DIR" ]; then
        echo ""
        echo "Assets directory already exists: $ASSETS_DIR"
        echo "Overwrite existing assets? (y/n)"
        read -r response
        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            echo "Skipping assets extraction"
            hdiutil detach "$TEMP_DIR/cd1" -quiet
            SKIP_ASSETS=true
        else
            echo "Removing existing assets..."
            rm -rf "$ASSETS_DIR"
            mkdir -p "$ASSETS_DIR"
            SKIP_ASSETS=false
        fi
    else
        mkdir -p "$ASSETS_DIR"
        SKIP_ASSETS=false
    fi

    if [ "$SKIP_ASSETS" = false ]; then
        echo "Extracting game assets from CD1..."
        
        # Find the Unreal Tournament directory on the CD
        CD_ROOT="$TEMP_DIR/cd1"
        if [ -d "$CD_ROOT/UnrealTournament" ]; then
            UT_ROOT="$CD_ROOT/UnrealTournament"
        elif [ -d "$CD_ROOT/System" ]; then
            UT_ROOT="$CD_ROOT"
        else
            echo "Error: Could not find Unreal Tournament directory on CD"
            hdiutil detach "$TEMP_DIR/cd1" -quiet
            exit 1
        fi
        
        # Copy required folders
        echo "Copying Maps..."
        if [ -d "$UT_ROOT/Maps" ]; then
            cp -R "$UT_ROOT/Maps" "$ASSETS_DIR/"
        else
            echo "Warning: Maps directory not found on CD"
        fi
        
        echo "Copying Textures..."
        if [ -d "$UT_ROOT/Textures" ]; then
            cp -R "$UT_ROOT/Textures" "$ASSETS_DIR/"
        else
            echo "Warning: Textures directory not found on CD"
        fi
        
        echo "Copying Sounds..."
        if [ -d "$UT_ROOT/Sounds" ]; then
            cp -R "$UT_ROOT/Sounds" "$ASSETS_DIR/"
        else
            echo "Warning: Sounds directory not found on CD"
        fi
        
        echo "Copying Music..."
        if [ -d "$UT_ROOT/Music" ]; then
            cp -R "$UT_ROOT/Music" "$ASSETS_DIR/"
        else
            echo "Warning: Music directory not found on CD"
        fi
        
        hdiutil detach "$TEMP_DIR/cd1" -quiet
        
        # Delete unneeded textures
        echo ""
        echo "Removing unneeded texture files..."
        if [ -f "$ASSETS_DIR/Textures/LadderFonts.utx" ]; then
            rm "$ASSETS_DIR/Textures/LadderFonts.utx"
        fi
        if [ -f "$ASSETS_DIR/Textures/UWindowFonts.utx" ]; then
            rm "$ASSETS_DIR/Textures/UWindowFonts.utx"
        fi
        
        # Decompress .uz files
        echo ""
        echo "Decompressing .uz map files..."
        if $SKIP_DECOMPRESS; then
            UZ_COUNT=$(find "$ASSETS_DIR/Maps" -name "*.uz" 2>/dev/null | wc -l)
            if [ "$UZ_COUNT" -gt 0 ]; then
                info "Skipping decompression - leaving $UZ_COUNT .uz files as-is"
                info "Modern UT should handle compressed maps natively"
            else
                info "No compressed map files found"
            fi
        elif [ -d "$ASSETS_DIR/Maps" ] && [ -f "$APP_PATH/Contents/MacOS/UCC" ]; then
            UCC_PATH="$APP_PATH/Contents/MacOS/UCC"
            
            # Count .uz files
            UZ_COUNT=$(find "$ASSETS_DIR/Maps" -name "*.uz" 2>/dev/null | wc -l)
            
            if [ "$UZ_COUNT" -gt 0 ]; then
                echo "Found $UZ_COUNT compressed map files"
                
                # Create System directory for UCC to write decompressed files
                mkdir -p "$ASSETS_DIR/System"
                
                # Decompress each .uz file using full paths (per OldUnreal README)
                for file in "$ASSETS_DIR/Maps"/*.uz; do
                    if [ -f "$file" ]; then
                        echo "Decompressing: $(basename "$file")"
                        "$UCC_PATH" decompress "$file" 2>&1 | grep -v "WARNING:" || true
                    fi
                done
                
                # Move decompressed .unr files to Maps
                if [ -d "$ASSETS_DIR/System" ]; then
                    mv "$ASSETS_DIR/System"/*.unr "$ASSETS_DIR/Maps/" 2>/dev/null || true
                fi
                
                # Remove .uz files
                rm -f "$ASSETS_DIR/Maps"/*.uz
                
                echo "Decompression complete"
            else
                echo "No compressed map files found"
            fi
        else
            echo "Warning: Could not decompress .uz files (Maps directory or UCC not found)"
        fi
    else
        info "Skipping asset extraction (using existing or patch-only mode)"
    fi
fi

# The .app bundle can be launched directly from Finder or via open command
# No separate launch script needed - the app handles asset location automatically

# Cleanup
echo ""
echo "Cleaning up temporary files..."
rm -rf "$TEMP_DIR"

echo ""
step "Installation complete!"
echo ""
echo "You can now launch Unreal Tournament from:"
echo "  /Applications/UnrealTournament.app"
echo ""
echo "Or from terminal:"
echo "  open /Applications/UnrealTournament.app"
echo ""
echo "Game assets are located at:"
echo "  $ASSETS_DIR"
echo ""
echo "For more information, visit:"
echo "  https://www.oldunreal.com"
echo ""

if $MAC_ARM; then
    echo "Apple Silicon Note:"
    echo "UT99 v${VERSION} runs natively on Apple Silicon with the new Metal renderer."
    echo ""
fi
