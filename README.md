# STARCom iOS 版本

## 项目说明

这是 STARCom Android 版本的 iOS 移植版本，使用 Swift + SwiftUI 开发，功能完全一致。

## 主要功能

1. **蓝牙连接**：通过蓝牙 SPP 连接设备
2. **终端模拟**：模拟串口终端，支持命令输入输出
3. **自动登录**：连接后自动登录设备
4. **快捷命令**：
   - SHOW RUN：查看运行配置
   - RESET：恢复出厂设置
   - SAVE：保存配置
   - REBOOT：重启设备
   - SEND GPS：自动获取并配置 GPS 坐标

## 项目结构

```
STARCom-iOS/
├── STARCom/
│   ├── STARComApp.swift          # 应用入口
│   ├── ContentView.swift         # 主界面
│   ├── BluetoothManager.swift    # 蓝牙管理
│   ├── TerminalManager.swift     # 终端管理
│   ├── LocationManager.swift     # 位置管理
│   ├── DeviceListView.swift      # 设备列表
│   └── Info.plist                # 配置文件
├── STARCom.xcodeproj/            # Xcode 项目文件
└── README.md                     # 说明文档
```

## 开发环境要求

- macOS 13.0+
- Xcode 14.0+
- iOS 15.0+ (目标设备)
- Swift 5.7+

## 如何使用

### 1. 在 Xcode 中打开项目

```bash
cd STARCom-iOS
open STARCom.xcodeproj
```

### 2. 配置权限

在 `Info.plist` 中已经配置了必要的权限：
- 蓝牙使用权限
- 位置服务权限

### 3. 编译运行

1. 选择目标设备（真机或模拟器）
2. 点击 Run 按钮或按 Cmd+R
3. 首次运行会请求蓝牙和位置权限，请允许

### 4. 使用步骤

1. **连接蓝牙**：
   - 点击右上角蓝牙图标
   - 选择 BT578_SPP 开头的设备
   - 等待连接成功

2. **登录设备**：
   - 连接成功后会自动发送回车尝试登录
   - 如需手动登录，输入用户名密码后点击 LOGIN

3. **使用功能**：
   - 登录成功后，所有按钮会自动启用
   - 可以使用快捷按钮或输入自定义命令

## 与 Android 版本的差异

### 相同点
- 界面布局完全一致
- 功能逻辑完全一致
- 命令和协议完全一致

### 不同点
1. **蓝牙实现**：
   - Android 使用 BluetoothSocket (SPP)
   - iOS 使用 CoreBluetooth (BLE)
   - 需要确保设备支持 BLE

2. **位置服务**：
   - Android 使用 LocationManager / HMS
   - iOS 使用 CoreLocation
   - iOS 的位置服务更稳定

3. **UI 框架**：
   - Android 使用 XML + Java
   - iOS 使用 SwiftUI
   - 视觉效果略有差异但功能一致

## 注意事项

1. **蓝牙兼容性**：
   - iOS 不支持传统蓝牙 SPP
   - 设备必须支持 BLE (Bluetooth Low Energy)
   - 如果设备只支持 SPP，需要使用 MFi 认证的外部配件框架

2. **权限管理**：
   - iOS 对权限管理更严格
   - 首次使用必须授予蓝牙和位置权限
   - 可以在设置中随时修改权限

3. **后台运行**：
   - iOS 限制后台蓝牙操作
   - APP 进入后台可能断开连接
   - 需要在 Info.plist 中配置后台模式

## 故障排除

### 无法发现设备
- 确保设备已开启并处于可发现状态
- 确保已授予蓝牙权限
- 尝试重启蓝牙或重启 APP

### 无法连接
- 确保设备支持 BLE
- 检查设备是否已与其他设备配对
- 尝试忘记设备后重新连接

### GPS 无法获取
- 确保已授予位置权限（"使用期间"或"始终"）
- 确保定位服务已开启
- 到户外或窗边以获得更好的 GPS 信号

## 下一步开发

如果需要支持传统 SPP 蓝牙：
1. 申请 Apple MFi 认证
2. 使用 ExternalAccessory 框架
3. 需要硬件厂商配合

## 联系方式

如有问题，请查看 Android 版本的文档或联系开发团队。
