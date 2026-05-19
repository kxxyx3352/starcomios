#!/bin/bash

# STARCom iOS 构建脚本
# 使用 iOS 18.2 SDK 构建 IPA 文件

echo "🚀 开始构建 STARCom iOS 应用..."

# 清理之前的构建
echo "🧹 清理之前的构建..."
xcodebuild clean -project STARCom.xcodeproj -scheme STARCom -configuration Release

# 创建归档
echo "📦 创建归档..."
xcodebuild archive \
  -project STARCom.xcodeproj \
  -scheme STARCom \
  -configuration Release \
  -archivePath ./build/STARCom.xcarchive \
  -sdk iphoneos \
  CODE_SIGN_IDENTITY="iPhone Distribution" \
  DEVELOPMENT_TEAM="Z8W2B3D6QR"

# 检查归档是否成功
if [ $? -ne 0 ]; then
    echo "❌ 归档失败！"
    exit 1
fi

echo "✅ 归档成功！"

# 导出 IPA
echo "📤 导出 IPA 文件..."

# 创建 ExportOptions.plist
cat > ./build/ExportOptions.plist << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>app-store</string>
    <key>teamID</key>
    <string>Z8W2B3D6QR</string>
    <key>uploadBitcode</key>
    <false/>
    <key>uploadSymbols</key>
    <true/>
    <key>compileBitcode</key>
    <false/>
</dict>
</plist>
EOF

xcodebuild -exportArchive \
  -archivePath ./build/STARCom.xcarchive \
  -exportPath ./build \
  -exportOptionsPlist ./build/ExportOptions.plist

# 检查导出是否成功
if [ $? -ne 0 ]; then
    echo "❌ 导出 IPA 失败！"
    exit 1
fi

echo "✅ 构建完成！"
echo "📍 IPA 文件位置: ./build/STARCom.ipa"
echo ""
echo "SDK 信息："
xcodebuild -showBuildSettings -project STARCom.xcodeproj -scheme STARCom -configuration Release | grep SDKROOT

echo ""
echo "现在可以使用 appuploader 上传 IPA 文件了！"
