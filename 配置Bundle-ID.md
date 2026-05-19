# 配置 Bundle Identifier 为 com.huafei.bluetooth

## 方法 1：在 Xcode 中配置（推荐）

### 步骤：

1. **打开项目**
   - 双击 `STARCom.xcodeproj` 文件打开 Xcode

2. **选择项目**
   - 在左侧项目导航器中，点击最顶部的 `STARCom` 项目（蓝色图标）

3. **选择 Target**
   - 在中间区域，选择 `TARGETS` 下的 `STARCom`

4. **修改 Bundle Identifier**
   - 在 `General` 标签页中
   - 找到 `Identity` 部分
   - 将 `Bundle Identifier` 改为：
     ```
     com.huafei.bluetooth
     ```

5. **配置签名**
   - 切换到 `Signing & Capabilities` 标签页
   - 勾选 `Automatically manage signing`
   - 选择你的 `Team`（开发者账号）
   - Xcode 会自动创建证书和配置文件

6. **保存**
   - 按 `Cmd + S` 保存
   - 或者直接关闭，Xcode 会自动保存

---

## 方法 2：手动编辑配置文件

如果你想手动编辑，可以创建或修改 `STARCom.xcodeproj/project.pbxproj` 文件中的配置。

但是**不推荐**手动编辑，因为：
- 容易出错
- Xcode 可能会覆盖你的修改
- 格式复杂，难以维护

---

## 验证配置

### 1. 检查 Bundle Identifier
在 Xcode 中：
- 选择项目 → Target → General
- 确认 `Bundle Identifier` 显示为 `com.huafei.bluetooth`

### 2. 检查签名
在 `Signing & Capabilities` 标签页：
- 确认 `Team` 已选择
- 确认 `Signing Certificate` 显示为有效证书
- 确认 `Provisioning Profile` 显示为有效配置文件

### 3. 测试构建
- 连接 iPhone/iPad 到 Mac
- 在 Xcode 顶部选择你的设备
- 点击 ▶️ 按钮运行
- 如果成功运行，说明配置正确

---

## 常见问题

### 1. Bundle Identifier 已被使用
**问题**：提示 `An App ID with Identifier 'com.huafei.bluetooth' is not available`

**解决方案 A**：如果这是你的 Bundle ID
- 登录 [Apple Developer](https://developer.apple.com)
- 进入 `Certificates, Identifiers & Profiles`
- 选择 `Identifiers`
- 找到 `com.huafei.bluetooth`
- 确认它属于你的账号
- 在 Xcode 中重新选择 Team

**解决方案 B**：如果不是你的 Bundle ID
- 修改为其他唯一的标识符，例如：
  - `com.huafei.bluetooth.starcom`
  - `com.huafei.starcom`
  - `com.yourcompany.starcom`

---

### 2. 签名失败
**问题**：`Signing for "STARCom" requires a development team`

**解决**：
1. 在 Xcode 中添加 Apple ID：
   - `Xcode` → `Preferences` → `Accounts`
   - 点击 `+` 添加 Apple ID
   - 登录你的开发者账号

2. 选择 Team：
   - 回到项目设置
   - 在 `Signing & Capabilities` 中选择你的 Team

---

### 3. 证书过期
**问题**：`The certificate used to sign "STARCom" has expired`

**解决**：
1. 删除过期证书：
   - 打开 `钥匙串访问` 应用
   - 在 `我的证书` 中找到过期的证书
   - 右键删除

2. 重新创建证书：
   - 在 Xcode 中勾选 `Automatically manage signing`
   - Xcode 会自动创建新证书

---

## Apple Developer 网站配置（可选）

如果你想手动管理证书和配置文件：

### 1. 创建 App ID
1. 登录 [Apple Developer](https://developer.apple.com)
2. 进入 `Certificates, Identifiers & Profiles`
3. 选择 `Identifiers` → 点击 `+`
4. 选择 `App IDs` → 点击 `Continue`
5. 选择 `App` → 点击 `Continue`
6. 填写信息：
   - Description: `STARCom Bluetooth Terminal`
   - Bundle ID: `com.huafei.bluetooth`
   - Capabilities: 勾选 `Bluetooth` 和 `Location`
7. 点击 `Continue` → `Register`

### 2. 创建证书
1. 在 `Certificates` 中点击 `+`
2. 选择证书类型：
   - 开发：`iOS App Development`
   - 发布：`iOS Distribution`
3. 按照提示创建 CSR 文件
4. 上传 CSR 文件
5. 下载证书并双击安装

### 3. 创建配置文件
1. 在 `Profiles` 中点击 `+`
2. 选择类型：
   - 开发：`iOS App Development`
   - Ad Hoc：`Ad Hoc`
   - App Store：`App Store`
3. 选择 App ID: `com.huafei.bluetooth`
4. 选择证书
5. 选择设备（Development 和 Ad Hoc 需要）
6. 下载配置文件并双击安装

---

## 推荐配置

### 开发阶段
```
Bundle Identifier: com.huafei.bluetooth
Team: 你的开发者账号
Signing: Automatically manage signing ✓
```

### 发布阶段
```
Bundle Identifier: com.huafei.bluetooth
Team: 你的开发者账号
Signing: Automatically manage signing ✓
或者手动选择 Distribution 证书和配置文件
```

---

## 总结

1. **最简单的方法**：在 Xcode 中直接修改 Bundle Identifier 为 `com.huafei.bluetooth`
2. **推荐使用**：`Automatically manage signing`，让 Xcode 自动管理证书
3. **如果遇到问题**：检查开发者账号是否有效，Team 是否选择正确

配置完成后，就可以按照 `打包指南.md` 中的步骤进行打包了！
