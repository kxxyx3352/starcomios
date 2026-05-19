#!/bin/bash

# Build and export IPA for App Store submission
# This uses Xcode's official tools instead of third-party uploaders

set -e

PROJECT_PATH="STARCom.xcodeproj"
SCHEME="STARCom"
ARCHIVE_PATH="build/STARCom.xcarchive"
EXPORT_PATH="build/AppStore"

echo "🏗️  Building archive for App Store..."
echo "Using Xcode: $(xcodebuild -version | head -n 1)"
echo "Using SDK: $(xcodebuild -showsdks | grep 'iOS ' | head -n 1)"
echo ""

# Clean build folder
rm -rf build
mkdir -p build

# Archive the app
echo "📦 Creating archive..."
xcodebuild archive \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME" \
    -configuration Release \
    -archivePath "$ARCHIVE_PATH" \
    -destination "generic/platform=iOS" \
    DEVELOPMENT_TEAM=Z8W2B3D6QR \
    CODE_SIGN_STYLE=Automatic

if [ $? -ne 0 ]; then
    echo "❌ Archive failed!"
    exit 1
fi

echo "✅ Archive created successfully!"
echo ""

# Create export options plist
cat > build/ExportOptions.plist << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>app-store</string>
    <key>teamID</key>
    <string>Z8W2B3D6QR</string>
    <key>uploadSymbols</key>
    <true/>
    <key>uploadBitcode</key>
    <false/>
</dict>
</plist>
EOF

# Export IPA
echo "📤 Exporting IPA for App Store..."
xcodebuild -exportArchive \
    -archivePath "$ARCHIVE_PATH" \
    -exportPath "$EXPORT_PATH" \
    -exportOptionsPlist build/ExportOptions.plist

if [ $? -ne 0 ]; then
    echo "❌ Export failed!"
    exit 1
fi

echo ""
echo "✅ IPA exported successfully!"
echo "📍 Location: $EXPORT_PATH/STARCom.ipa"
echo ""
echo "📊 IPA Info:"
ls -lh "$EXPORT_PATH/STARCom.ipa"
echo ""
echo "🚀 Next steps:"
echo "1. Use Apple's Transporter app to upload the IPA"
echo "2. Or use: xcrun altool --upload-app -f $EXPORT_PATH/STARCom.ipa -t ios -u YOUR_APPLE_ID -p YOUR_APP_SPECIFIC_PASSWORD"
echo ""
echo "⚠️  Do NOT use appuploader.exe - it shows incorrect error messages"
