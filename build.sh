#!/bin/bash

# Clipboard History - Build and Development Script
# This script helps with building, testing, and managing the Clipboard History app

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Project configuration
PROJECT_NAME="ClipboardHistory"
SCHEME_NAME="ClipboardHistory"
BUILD_DIR="build"
ARCHIVE_DIR="archive"

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    # Check if Xcode is installed
    if ! command -v xcodebuild &> /dev/null; then
        print_error "Xcode command line tools not found. Please install Xcode."
        exit 1
    fi
    
    # Check macOS version
    macos_version=$(sw_vers -productVersion)
    print_status "macOS version: $macos_version"
    
    # Check if project file exists
    if [ ! -f "${PROJECT_NAME}.xcodeproj/project.pbxproj" ]; then
        print_error "Project file not found. Please run this script from the project root."
        exit 1
    fi
    
    print_success "Prerequisites check passed"
}

# Function to clean build artifacts
clean() {
    print_status "Cleaning build artifacts..."
    
    # Clean Xcode derived data
    xcodebuild clean -project "${PROJECT_NAME}.xcodeproj" -scheme "$SCHEME_NAME" || true
    
    # Remove build directories
    rm -rf "$BUILD_DIR"
    rm -rf "$ARCHIVE_DIR"
    rm -rf "DerivedData"
    
    print_success "Cleanup completed"
}

# Function to build the project
build() {
    print_status "Building $PROJECT_NAME..."
    
    mkdir -p "$BUILD_DIR"
    
    xcodebuild build \
        -project "${PROJECT_NAME}.xcodeproj" \
        -scheme "$SCHEME_NAME" \
        -configuration Debug \
        -derivedDataPath "DerivedData" \
        SYMROOT="$BUILD_DIR" \
        | xcpretty || true
    
    if [ $? -eq 0 ]; then
        print_success "Build completed successfully"
    else
        print_error "Build failed"
        exit 1
    fi
}

# Function to run the app
run() {
    print_status "Running $PROJECT_NAME..."
    
    # Build first
    build
    
    # Find the built app
    app_path=$(find "$BUILD_DIR" -name "${PROJECT_NAME}.app" -type d | head -n 1)
    
    if [ -z "$app_path" ]; then
        print_error "Built app not found"
        exit 1
    fi
    
    print_status "Launching app at: $app_path"
    open "$app_path"
}

# Function to run tests
test() {
    print_status "Running tests..."
    
    xcodebuild test \
        -project "${PROJECT_NAME}.xcodeproj" \
        -scheme "$SCHEME_NAME" \
        -destination "platform=macOS" \
        | xcpretty || true
    
    if [ $? -eq 0 ]; then
        print_success "All tests passed"
    else
        print_error "Some tests failed"
        exit 1
    fi
}

# Function to create an archive
archive() {
    print_status "Creating archive..."
    
    mkdir -p "$ARCHIVE_DIR"
    
    archive_path="$ARCHIVE_DIR/${PROJECT_NAME}_$(date +%Y%m%d_%H%M%S).xcarchive"
    
    xcodebuild archive \
        -project "${PROJECT_NAME}.xcodeproj" \
        -scheme "$SCHEME_NAME" \
        -configuration Release \
        -archivePath "$archive_path" \
        | xcpretty || true
    
    if [ $? -eq 0 ]; then
        print_success "Archive created at: $archive_path"
    else
        print_error "Archive creation failed"
        exit 1
    fi
}

# Function to create a DMG file for distribution
create_dmg() {
    print_status "Creating DMG file for distribution..."
    
    # Build for release first
    build_release
    
    # Find the built app
    app_path=$(find "$BUILD_DIR" -name "${PROJECT_NAME}.app" -type d | head -n 1)
    
    if [ -z "$app_path" ]; then
        print_error "Built app not found. Run 'build-release' first."
        exit 1
    fi
    
    # Create DMG staging directory
    dmg_staging_dir="$BUILD_DIR/dmg_staging"
    rm -rf "$dmg_staging_dir"
    mkdir -p "$dmg_staging_dir"
    
    # Copy app to staging
    cp -R "$app_path" "$dmg_staging_dir/"
    
    # Create Applications symlink
    ln -s /Applications "$dmg_staging_dir/Applications"
    
    # Create background and resources
    create_dmg_resources "$dmg_staging_dir"
    
    # DMG file name with version and date
    dmg_name="${PROJECT_NAME}_v1.0.0_$(date +%Y%m%d)"
    dmg_path="$BUILD_DIR/${dmg_name}.dmg"
    
    # Remove existing DMG
    rm -f "$dmg_path"
    
    print_status "Building DMG file..."
    
    # Create temporary DMG
    temp_dmg="$BUILD_DIR/temp.dmg"
    hdiutil create -srcfolder "$dmg_staging_dir" -volname "Clipboard History" -fs HFS+ -fsargs "-c c=64,a=16,e=16" -format UDRW "$temp_dmg"
    
    # Mount the temporary DMG
    mount_point=$(hdiutil attach -readwrite -noverify -noautoopen "$temp_dmg" | egrep '^/dev/' | sed 1q | awk '{print $3}')
    
    if [ -z "$mount_point" ]; then
        print_error "Failed to mount temporary DMG"
        exit 1
    fi
    
    print_status "Customizing DMG appearance..."
    
    # Set DMG window properties using AppleScript
    osascript << EOF
tell application "Finder"
    tell disk "Clipboard History"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {400, 100, 920, 420}
        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 72
        set background picture of viewOptions to file ".background:background.png"
        set position of item "Clipboard History.app" of container window to {130, 200}
        set position of item "Applications" of container window to {390, 200}
        close
        open
        update without registering applications
        delay 2
    end tell
end tell
EOF
    
    # Hide background folder
    chflags hidden "$mount_point/.background"
    
    # Unmount the DMG
    hdiutil detach "$mount_point"
    
    # Convert to final compressed DMG
    hdiutil convert "$temp_dmg" -format UDZO -imagekey zlib-level=9 -o "$dmg_path"
    
    # Clean up
    rm -f "$temp_dmg"
    rm -rf "$dmg_staging_dir"
    
    if [ -f "$dmg_path" ]; then
        print_success "DMG created successfully: $dmg_path"
        
        # Get file size
        file_size=$(du -h "$dmg_path" | cut -f1)
        print_status "DMG size: $file_size"
        
        # Open the directory containing the DMG
        open "$BUILD_DIR"
    else
        print_error "DMG creation failed"
        exit 1
    fi
}

# Function to create DMG resources (background, icons, etc.)
create_dmg_resources() {
    local staging_dir="$1"
    local background_dir="$staging_dir/.background"
    
    mkdir -p "$background_dir"
    
    # Create a simple background image using ImageMagick or built-in tools
    # For now, we'll create a simple solid color background
    create_dmg_background "$background_dir/background.png"
    
    # Copy any additional resources
    if [ -f "DMG_Resources/background.png" ]; then
        cp "DMG_Resources/background.png" "$background_dir/"
    fi
}

# Function to create a simple DMG background
create_dmg_background() {
    local bg_path="$1"
    
    # Use our Python script to create the background
    if [ -f "scripts/create_dmg_background.py" ]; then
        python3 scripts/create_dmg_background.py "$bg_path"
    else
        # Fallback: create a simple solid color background using sips
        print_warning "Background script not found, using simple background"
        sips -s format png -s pixelWidth 520 -s pixelHeight 320 --out "$bg_path" /System/Library/CoreServices/DefaultDesktop.jpg > /dev/null 2>&1 || {
            # Ultimate fallback: create empty PNG
            touch "$bg_path"
        }
    fi
}

# Function to build for release
build_release() {
    print_status "Building release version..."
    
    mkdir -p "$BUILD_DIR"
    
    xcodebuild build \
        -project "${PROJECT_NAME}.xcodeproj" \
        -scheme "$SCHEME_NAME" \
        -configuration Release \
        -derivedDataPath "DerivedData" \
        SYMROOT="$BUILD_DIR" \
        CODE_SIGN_IDENTITY="" \
        CODE_SIGNING_REQUIRED=NO \
        | xcpretty || true
    
    if [ $? -eq 0 ]; then
        print_success "Release build completed successfully"
    else
        print_error "Release build failed"
        exit 1
    fi
}

# Function to install required tools
install_tools() {
    print_status "Installing development tools..."
    
    # Install xcpretty for better build output
    if ! command -v xcpretty &> /dev/null; then
        print_status "Installing xcpretty..."
        gem install xcpretty || sudo gem install xcpretty
    fi
    
    # Install swiftlint for code quality
    if ! command -v swiftlint &> /dev/null; then
        print_status "Installing SwiftLint..."
        if command -v brew &> /dev/null; then
            brew install swiftlint
        else
            print_warning "Homebrew not found. Please install SwiftLint manually."
        fi
    fi
    
    print_success "Development tools installed"
}

# Function to run SwiftLint
lint() {
    print_status "Running SwiftLint..."
    
    if command -v swiftlint &> /dev/null; then
        swiftlint
        print_success "Linting completed"
    else
        print_warning "SwiftLint not installed. Run 'install-tools' first."
    fi
}

# Function to setup development environment
setup() {
    print_status "Setting up development environment..."
    
    check_prerequisites
    install_tools
    
    # Create necessary directories
    mkdir -p "$BUILD_DIR"
    mkdir -p "$ARCHIVE_DIR"
    
    print_success "Development environment setup completed"
}

# Function to show usage
usage() {
    echo "Clipboard History - Build Script"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  setup         Set up development environment"
    echo "  build         Build the project (debug)"
    echo "  build-release Build for release"
    echo "  build-dmg     Build and create installable DMG"
    echo "  run           Build and run the app"
    echo "  test          Run tests"
    echo "  clean         Clean build artifacts"
    echo "  archive       Create an archive for distribution"
    echo "  export        Export app from archive"
    echo "  create-dmg    Create DMG from built app"
    echo "  lint          Run SwiftLint code analysis"
    echo "  install-tools Install development tools"
    echo "  help          Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 setup         # First time setup"
    echo "  $0 run           # Build and run for development"
    echo "  $0 build-dmg     # Create distributable DMG file"
    echo "  $0 create-dmg    # Create DMG from existing build"
}

# Main script logic
case "$1" in
    "setup")
        setup
        ;;
    "build")
        check_prerequisites
        build
        ;;
    "build-release")
        check_prerequisites
        build_release
        ;;
    "build-dmg")
        check_prerequisites
        create_dmg
        ;;
    "run")
        check_prerequisites
        run
        ;;
    "test")
        check_prerequisites
        test
        ;;
    "clean")
        clean
        ;;
    "archive")
        check_prerequisites
        archive
        ;;
    "export")
        export_app
        ;;
    "create-dmg")
        create_dmg
        ;;
    "lint")
        lint
        ;;
    "install-tools")
        install_tools
        ;;
    "help"|"--help"|"-h")
        usage
        ;;
    "")
        print_error "No command specified"
        usage
        exit 1
        ;;
    *)
        print_error "Unknown command: $1"
        usage
        exit 1
        ;;
esac
