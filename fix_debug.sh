#!/bin/bash

echo "🔧 STARCom iOS 调试修复脚本"
echo "================================"

# 1. 强制关闭所有相关进程
echo "1️⃣ 关闭 Xcode 和模拟器..."
killall -9 Xcode 2>/dev/null
killall -9 Simulator 2>/dev/null
killall -9 com.apple.CoreSimulator.CoreSimulatorService 2>/dev/null
killall -9 debugserver 2>/dev/null
sleep 3

# 2. 关闭所有模拟器
echo "2️⃣ 关闭所有模拟器..."
xcrun simctl shutdown all

# 3. 清理缓存
echo "3️⃣ 清理 Xcode 缓存..."
rm -rf ~/Library/Developer/Xcode/DerivedData
rm -rf ~/Library/Caches/com.apple.dt.Xcode
rm -rf ~/Library/Developer/Xcode/iOS\ DeviceSupport/*

# 4. 清理项目缓存
echo "4️⃣ 清理项目构建缓存..."
cd /Users/tuguowei/IdeaProjects/STARCom-iOS
xcodebuild clean -project STARCom.xcodeproj -scheme STARCom -quiet

# 5. 重置模拟器
echo "5️⃣ 重置 iPhone 16 模拟器..."
xcrun simctl erase A8E0BA4F-6691-4F70-99EC-DE5AFD49A6AB 2>/dev/null || echo "   模拟器已重置或不存在"

# 6. 清理不可用的模拟器
echo "6️⃣ 清理不可用的模拟器..."
xcrun simctl delete unavailable 2>/dev/null

# 7. 重启 CoreSimulator 服务
echo "7️⃣ 重启 CoreSimulator 服务..."
launchctl remove com.apple.CoreSimulator.CoreSimulatorService 2>/dev/null
sleep 2

# 8. 启用开发者模式
echo "8️⃣ 启用开发者模式..."
sudo DevToolsSecurity -enable 2>/dev/null || echo "   需要管理员权限"

echo ""
echo "✅ 修复完成！"
echo ""
echo "📱 下一步操作："
echo "   1. 打开 Xcode: open STARCom.xcodeproj"
echo "   2. 选择模拟器: iPhone 15 或 iPhone 16 Pro"
echo "   3. 运行项目: Cmd + R"
echo ""
echo "💡 如果仍然无法调试，请尝试："
echo "   - 重启 Mac"
echo "   - 使用真机调试"
echo "   - 或运行: ./fix_debug.sh"
