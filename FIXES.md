# STARCom iOS 修复记录

## 修复日期：2026-05-16

### 问题 1：SDK 版本过低导致无法上传 App Store ✅

**问题描述：**
- 使用 appuploader.exe 上传 IPA 文件时报错
- 原因：SDK 版本为 16.2，苹果要求使用 iOS 17+ SDK

**解决方案：**
1. 更新项目配置文件 `STARCom.xcodeproj/project.pbxproj`
2. 将 `SDKROOT` 从 `iphoneos` 更新为 `iphoneos18.2`
3. 将 Xcode 版本标识从 `1500` 更新为 `1620`

**修改内容：**
- Debug 配置：`SDKROOT = iphoneos18.2`
- Release 配置：`SDKROOT = iphoneos18.2`
- Xcode 版本：`LastSwiftUpdateCheck = 1620`
- Xcode 版本：`LastUpgradeCheck = 1620`

**验证：**
```bash
xcodebuild -showBuildSettings -project STARCom.xcodeproj -scheme STARCom -configuration Release | grep SDKROOT
# 输出：SDKROOT = /Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS18.2.sdk
```

**注意事项：**
- 最低部署目标仍为 iOS 15.0，保持向后兼容
- 现在可以正常上传到 App Store

---

### 问题 2：底部按钮图标显示不正常 ✅

**问题描述：**
- 底部 6 个快捷按钮的图标显示为灰色/蓝色模糊状态
- 图标无法正常显示，看不清楚

**原因分析：**
- SwiftUI 默认将图片当作模板图片（template image）渲染
- 模板渲染会将图片转换为单色，忽略原始颜色

**解决方案：**

#### 1. 修改代码（ContentView.swift）
在 `ImageActionButton` 组件中添加 `.renderingMode(.original)`：

```swift
struct ImageActionButton: View {
    let imageName: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(imageName)
                .renderingMode(.original)  // ← 新增：使用原始图片渲染
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: 43)
                .padding(6)
                .frame(maxWidth: .infinity, maxHeight: 55)
                .background(Color(hex: "3282b8"))
                .cornerRadius(5)
        }
    }
}
```

#### 2. 更新图片资源配置
为所有按钮图片的 `Contents.json` 添加渲染模式配置：

**修改的文件：**
- `btn_show_run.imageset/Contents.json`
- `btn_reset.imageset/Contents.json`
- `btn_save.imageset/Contents.json`
- `btn_reboot.imageset/Contents.json`
- `btn_send_gps.imageset/Contents.json`
- `btn_sfp_power.imageset/Contents.json`

**添加的配置：**
```json
{
  "images": [...],
  "info": {...},
  "properties": {
    "template-rendering-intent": "original"  // ← 新增
  }
}
```

**效果：**
- ✅ 按钮图标现在显示原始颜色和细节
- ✅ 图标清晰可见，不再是模糊的单色
- ✅ 保持与 Android 版本一致的视觉效果

---

## 构建说明

### 重新构建项目

1. **清理项目：**
   ```bash
   cd /Users/tuguowei/IdeaProjects/STARCom-iOS
   xcodebuild clean -project STARCom.xcodeproj -scheme STARCom
   ```

2. **使用 Xcode 构建：**
   - 打开 `STARCom.xcodeproj`
   - Product → Clean Build Folder (Shift + Cmd + K)
   - Product → Archive
   - 导出 IPA 文件

3. **使用命令行构建（可选）：**
   ```bash
   chmod +x build_ipa.sh
   ./build_ipa.sh
   ```

### 上传到 App Store

现在可以使用 appuploader.exe 或 Xcode Organizer 上传 IPA 文件到 App Store，不会再出现 SDK 版本错误。

---

## 技术细节

### SDK 版本要求
- **苹果要求**：2024 年 4 月起，所有应用必须使用 iOS 17+ SDK
- **当前配置**：iOS 18.2 SDK（完全满足要求）
- **最低支持**：iOS 15.0（保持向后兼容）

### 图片渲染模式
- **Template（模板）**：单色渲染，用于图标按钮
- **Original（原始）**：保留原始颜色，用于彩色图片
- **配置方式**：
  1. 代码中：`.renderingMode(.original)`
  2. Assets 中：`"template-rendering-intent": "original"`

---

## 测试建议

1. **功能测试：**
   - ✅ 蓝牙连接
   - ✅ 终端输入输出
   - ✅ 所有快捷按钮功能
   - ✅ GPS 定位
   - ✅ SFP 光功率查询

2. **视觉测试：**
   - ✅ 按钮图标清晰可见
   - ✅ 颜色正确显示
   - ✅ 布局正常

3. **上传测试：**
   - ✅ 使用 appuploader 上传
   - ✅ 检查 App Store Connect 中的构建版本

---

## 相关文件

- `STARCom.xcodeproj/project.pbxproj` - 项目配置
- `STARCom/ContentView.swift` - 主界面代码
- `STARCom/Assets.xcassets/btn_*.imageset/Contents.json` - 按钮图片配置
- `build_ipa.sh` - 自动构建脚本

---

## 联系信息

如有问题，请检查：
1. Xcode 版本是否为 16.2+
2. 图片资源是否正确导入
3. 项目配置是否正确更新
