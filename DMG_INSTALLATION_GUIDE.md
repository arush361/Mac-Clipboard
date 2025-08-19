# DMG Installation Guide

## Creating a Distribution DMG

This guide explains how to create a distributable `.dmg` file for the Clipboard History app.

### Quick Start

```bash
cd "/Users/sharmar/Documents/Mac Clipboard"
./build.sh build-dmg
```

This single command will:
1. Build the app in release mode
2. Create a professional DMG installer
3. Open the build directory with the finished DMG

### Manual Steps

If you prefer to do it step by step:

```bash
# 1. Setup development environment (first time only)
./build.sh setup

# 2. Build the release version
./build.sh build-release

# 3. Create the DMG file
./build.sh create-dmg
```

### What the DMG Contains

The generated DMG file includes:
- ✅ **Clipboard History.app** - The main application
- ✅ **Applications folder shortcut** - For easy drag-and-drop installation
- ✅ **Custom background** - Professional installer appearance
- ✅ **Proper window layout** - Positioned for optimal user experience

### DMG Features

- **Drag & Drop Installation**: Users simply drag the app to Applications
- **Custom Background**: Professional appearance with installation instructions
- **Optimized Size**: Compressed for faster download
- **Version Naming**: Includes version and build date in filename
- **macOS Native**: Uses standard macOS installation patterns

### Installation Instructions for End Users

1. **Download** the `ClipboardHistory_v1.0.0_YYYYMMDD.dmg` file
2. **Double-click** the DMG file to mount it
3. **Drag** "Clipboard History" to the "Applications" folder
4. **Eject** the DMG file
5. **Launch** the app from Applications folder
6. **Grant accessibility permission** when prompted

### Troubleshooting DMG Creation

#### Requirements
- macOS with Xcode command line tools
- Python 3 (for background image creation)
- Sufficient disk space (≈100MB)

#### Common Issues

**Build fails:**
```bash
# Clean and retry
./build.sh clean
./build.sh build-dmg
```

**Background image not created:**
```bash
# Install Pillow for better image generation
pip3 install Pillow
./build.sh create-dmg
```

**DMG not mounting properly:**
```bash
# Check the created DMG
hdiutil verify build/ClipboardHistory_v*.dmg
```

### Distribution Checklist

Before distributing the DMG:

- [ ] Test the app runs on a clean macOS system
- [ ] Verify accessibility permissions prompt works
- [ ] Test drag-and-drop installation from DMG
- [ ] Check app functionality after installation
- [ ] Verify menu bar integration works
- [ ] Test keyboard shortcuts
- [ ] Confirm clipboard monitoring activates

### Code Signing (Optional)

For public distribution, you may want to code sign the app:

1. **Get a Developer ID certificate** from Apple
2. **Update build script** with your team ID
3. **Sign the app** before creating DMG:

```bash
codesign --force --deep --sign "Developer ID Application: Your Name" "build/Release/Clipboard History.app"
./build.sh create-dmg
```

### Advanced Customization

#### Custom DMG Background

To use a custom background image:

1. Create a 520x320 PNG image
2. Save it as `DMG_Resources/background.png`
3. Run `./build.sh create-dmg`

#### DMG Window Settings

Modify the AppleScript in `build.sh` to customize:
- Window size and position
- Icon sizes and arrangement
- Background and appearance

### File Sizes

Typical sizes:
- **App Bundle**: ~5-10 MB
- **Uncompressed DMG**: ~15-20 MB  
- **Compressed DMG**: ~5-8 MB

The final DMG is optimized for distribution and download.
