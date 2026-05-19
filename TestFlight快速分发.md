# TestFlight 快速分发（给别人测试）

## 总共 3 步，15 分钟搞定

---

## 第一步：创建应用（只需要做一次，3 分钟）

1. **打开网站**
   - 访问 [https://appstoreconnect.apple.com](https://appstoreconnect.apple.com)
   - 用你的 Apple ID 登录（购买开发者账号的那个）

2. **创建应用**
   - 点击 `我的 App`
   - 点击左上角的 `+` 号
   - 选择 `新建 App`
   
3. **填写信息**（只填这几项）
   - **平台**：iOS
   - **名称**：STARCom（随便填，可以改）
   - **主要语言**：简体中文
   - **Bundle ID**：选择 `com.huafei.bluetooth`
   - **SKU**：`STARCOM001`（随便填，唯一就行）
   
4. **点击创建**

✅ **第一步完成！**

---

## 第二步：打包上传（5 分钟）

### 1. 打开 Xcode
- 双击 `STARCom.xcodeproj` 文件

### 2. 配置项目（只需要做一次）

**配置 Bundle ID**：
- 点击左侧项目名称（蓝色图标）
- 选择 `TARGETS` → `STARCom`
- 在 `General` 标签：
  - Bundle Identifier：`com.huafei.bluetooth`
  - Version：`1.0.0`
  - Build：`1`（每次上传要递增：1, 2, 3...）

**配置签名**：
- 切换到 `Signing & Capabilities` 标签
- ✅ 勾选 `Automatically manage signing`
- Team：选择你的开发者账号（应该会自动显示）

### 3. 选择设备
- 在 Xcode 顶部工具栏
- 点击设备选择器
- 选择 `Any iOS Device (arm64)`
- ⚠️ **不要选择模拟器！**

### 4. 打包
- 菜单栏：`Product` → `Archive`
- 等待编译（1-2 分钟，第一次可能更久）
- 编译完成后会自动弹出 Organizer 窗口

### 5. 上传
在 Organizer 窗口中：
1. 点击右侧的 `Distribute App` 按钮
2. 选择 `App Store Connect`
3. 点击 `Next`
4. 选择 `Upload`
5. 点击 `Next`
6. 保持默认，点击 `Next`
7. 保持默认（Automatically manage signing），点击 `Next`
8. 点击 `Upload`
9. 等待上传完成（1-2 分钟）
10. 看到 `Upload Successful`，点击 `Done`

✅ **第二步完成！**

---

## 第三步：添加测试人员（2 分钟 + 等待处理）

### 1. 等待构建版本处理
- 回到 [App Store Connect](https://appstoreconnect.apple.com)
- 进入你的应用 `STARCom`
- 点击 `TestFlight` 标签
- 等待构建版本出现（通常 5-30 分钟）
- 状态从 `正在处理` 变为 `可供测试`

💡 **这段时间可以去做其他事情，会收到邮件通知**

### 2. 添加内部测试人员

**方法 A：添加单个测试人员**
1. 在 `TestFlight` 页面
2. 点击左侧的 `内部测试`（或创建一个测试组）
3. 点击 `测试员` 旁边的 `+`
4. 输入测试人员的 **邮箱地址**
5. 点击 `添加`

**方法 B：创建测试组（推荐）**
1. 点击 `内部测试` 旁边的 `+`
2. 输入组名：例如 `测试组`
3. 点击 `创建`
4. 选择构建版本（刚才上传的）
5. 点击 `测试员` 旁边的 `+`
6. 输入测试人员的邮箱（可以一次添加多个）
7. 点击 `添加`

### 3. 测试人员安装应用

测试人员会收到邮件邀请，步骤：

1. **在 iPhone 上安装 TestFlight**
   - 打开 App Store
   - 搜索 `TestFlight`
   - 下载并安装（免费）

2. **接受邀请**
   - 打开邮件
   - 点击 `在 TestFlight 中查看`
   - 或者直接打开 TestFlight App，会自动显示邀请

3. **安装应用**
   - 在 TestFlight 中找到 `STARCom`
   - 点击 `安装`
   - 等待下载完成
   - 点击 `打开`

✅ **第三步完成！测试人员可以使用了！**

---

## 更新应用（给测试人员推送新版本）

当你修改了代码，想让测试人员更新：

1. **修改构建号**
   - 在 Xcode 中：Build 从 `1` 改为 `2`（每次递增）

2. **重新打包上传**
   - `Product` → `Archive`
   - `Distribute App` → `Upload`

3. **测试人员自动收到更新**
   - TestFlight 会通知测试人员有新版本
   - 测试人员在 TestFlight 中点击 `更新`

---

## 添加外部测试人员（可选，最多 10,000 人）

如果内部测试人员不够用（最多 100 人），可以添加外部测试人员：

1. **在 TestFlight 页面**
   - 点击左侧的 `外部测试`
   - 点击 `+` 创建新组
   - 输入组名和测试说明

2. **提交审核**
   - 外部测试需要 Apple 审核（通常 1-2 天）
   - 审核通过后，测试人员可以安装

3. **分享公开链接**
   - 审核通过后，会生成一个公开链接
   - 任何人通过这个链接都可以安装
   - 最多 10,000 人

---

## 常见问题

### 1. 构建版本一直不出现
**原因**：处理时间较长或有错误

**解决**：
- 等待 30 分钟
- 检查邮件，看是否有错误通知
- 在 App Store Connect 中点击 `Activity` 标签查看状态

### 2. 测试人员收不到邮件
**原因**：邮箱地址错误或在垃圾邮件中

**解决**：
- 检查邮箱地址是否正确
- 让测试人员检查垃圾邮件
- 或者直接在 TestFlight App 中查看（不需要邮件）

### 3. 测试人员无法安装
**原因**：设备不兼容或 iOS 版本太低

**解决**：
- 确保测试人员的 iOS 版本符合要求（在项目中设置的最低版本）
- 确保设备类型正确（iPhone/iPad）

### 4. 上传时提示签名错误
**原因**：签名配置不正确

**解决**：
- 在 `Signing & Capabilities` 中
- 勾选 `Automatically manage signing`
- 选择正确的 Team

### 5. 构建版本无法选择
**原因**：Bundle ID 不匹配

**解决**：
- 确保 Xcode 中的 Bundle ID 与 App Store Connect 中的一致
- 都是 `com.huafei.bluetooth`

---

## 快速检查清单

**上传前**：
- [ ] 已在 App Store Connect 创建应用
- [ ] Bundle ID 设置为 `com.huafei.bluetooth`
- [ ] 签名配置正确（Automatically manage signing）
- [ ] 选择了 `Any iOS Device (arm64)`

**添加测试人员前**：
- [ ] 构建版本已处理完成（状态为 `可供测试`）
- [ ] 已创建测试组或准备添加测试人员
- [ ] 已准备好测试人员的邮箱地址

**测试人员安装前**：
- [ ] 测试人员已安装 TestFlight App
- [ ] 测试人员已收到邮件邀请
- [ ] 测试人员的 iOS 版本符合要求

---

## 总结

### 完整流程（只需要做一次）：
1. ✅ 创建应用（3 分钟）
2. ✅ 打包上传（5 分钟）
3. ✅ 等待处理（5-30 分钟，自动）
4. ✅ 添加测试人员（2 分钟）
5. ✅ 测试人员安装（2 分钟）

### 更新流程（以后每次）：
1. ✅ 修改构建号（10 秒）
2. ✅ 打包上传（5 分钟）
3. ✅ 测试人员自动收到更新通知

### 优点：
- ✅ 官方推荐，免费
- ✅ 最多 10,000 个测试用户
- ✅ 自动更新通知
- ✅ 有效期 90 天
- ✅ 不需要设备 UDID
- ✅ 测试人员安装简单

现在就开始吧！🚀

---

## 需要帮助？

如果遇到问题：
1. 查看 Apple 的 [TestFlight 官方文档](https://developer.apple.com/testflight/)
2. 检查邮件通知
3. 查看 App Store Connect 中的 `Activity` 标签
