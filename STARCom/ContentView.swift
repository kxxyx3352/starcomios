import SwiftUI
import CoreLocation
import CoreBluetooth

struct ContentView: View {
    @StateObject private var bluetoothManager = BluetoothManager()
    @StateObject private var terminalManager = TerminalManager()
    @StateObject private var locationManager = LocationManager()
    
    @State private var username = ""
    @State private var password = ""
    @State private var command = ""
    @State private var showDeviceList = false
    @State private var showAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var alertAction: (() -> Void)?
    @State private var hasVerified = false
    @State private var showSfpDialog = false
    @State private var sfpPortList: [TerminalManager.PortPowerData] = []
    @State private var sfpRawOutput = ""

    var body: some View {
        VStack(spacing: 10) {
            connectionArea
            if !terminalManager.isLoggedIn {
                loginArea
            }
            terminalArea
            commandInputArea
            quickActionButtons
        }
        .padding(10)
        .background(Color(hex: "0f0f1e"))
        .sheet(isPresented: $showDeviceList) {
            DeviceListView(bluetoothManager: bluetoothManager)
        }
        .sheet(isPresented: $showSfpDialog) {
            SfpPowerDialog(portList: sfpPortList, rawOutput: sfpRawOutput, isPresented: $showSfpDialog)
        }
        .alert(alertTitle, isPresented: $showAlert) {
            if let action = alertAction {
                Button("Yes", role: .destructive, action: action)
                Button("Cancel", role: .cancel) {}
            } else {
                Button("OK", role: .cancel) {}
            }
        } message: {
            Text(alertMessage)
        }
        .onReceive(bluetoothManager.$lastReceivedChunk) { data in
            guard !data.isEmpty else { return }
            // Detect login failure - only show warning, don't block login flow
            let lower = data.lowercased()
            if lower.contains("wrong user") || lower.contains("wrong password")
                || lower.contains("incorrect password") || lower.contains("login incorrect")
                || lower.contains("login invalid") || lower.contains("bad password")
                || lower.contains("authentication failed") {
                terminalManager.addOutput("\n[ERROR] ❌ Wrong username or password, please try again.")
            }

            // SFP 分页处理：检测 -- more -- 自动发 g，检测 # 提示符弹窗
            if terminalManager.isSfpPending {
                // 调试：打印原始数据
                let preview = String(data.prefix(100))
                print("[SFP_DEBUG] Received: \(preview.replacingOccurrences(of: "\n", with: "\\n"))")
                
                // 检测到分页提示，自动发 'g' 继续
                // 只在明确看到 "-- more --" 或 "next page" 时才发送 g，避免过度发送
                if (lower.contains("-- more") || lower.contains("--more") 
                    || lower.contains("next page") || lower.contains("continue: g"))
                    && !lower.contains("invalid") {  // 排除错误消息
                    print("[SFP_DEBUG] Pager detected! Sending 'g'")
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        if terminalManager.isSfpPending {
                            bluetoothManager.sendData("g")
                        }
                    }
                }
                
                // 检测到 # 提示符（命令结束），弹窗显示
                let lines = data.components(separatedBy: "\n")
                for line in lines {
                    let trimmed = line.replacingOccurrences(of: "\r", with: "").trimmingCharacters(in: .whitespaces)
                    // 检测包含 # 的行（可能后面跟着多余的 g）
                    if trimmed.contains("#") && trimmed.count < 50 && !lower.contains("invalid") {
                        print("[SFP_DEBUG] Prompt detected! Showing dialog")
                        terminalManager.isSfpPending = false
                        // 延迟800ms确保最后一点数据到达
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                            let raw = terminalManager.sfpBuffer
                            sfpPortList = terminalManager.parseSfpData(raw)
                            print("[SFP_DEBUG] Parsed \(sfpPortList.count) ports")
                            sfpRawOutput = raw
                            showSfpDialog = true
                        }
                        break
                    }
                }
            }

            let state = terminalManager.processData(data)
            terminalManager.addOutput(data)
            handleLoginState(state)
        }
        .onChange(of: bluetoothManager.isConnected) { connected in
            if !connected {
                terminalManager.reset()
                hasVerified = false
            }
        }
    }
    
    // MARK: - Connection Area
    private var connectionArea: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("Bluetooth terminal")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Text(bluetoothManager.connectedDeviceName ?? "Not Connected")
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "3282b8"))
            }
            Spacer()
            Button(action: { showDeviceList = true }) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 20))
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(Color(hex: "3282b8"))
                    .clipShape(Circle())
            }
        }
        .padding(15)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: "1a1a2e")))
    }
    
    // MARK: - Login Area
    private var loginArea: some View {
        HStack(spacing: 10) {
            TextField("", text: $username)
                .textFieldStyle(CustomTextFieldStyle())
                .autocapitalization(.none)
            SecureField("", text: $password)
                .textFieldStyle(CustomTextFieldStyle())
            Button("LOGIN") { login() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: "1a1a2e")))
    }
    
    // MARK: - Terminal Area
    private var terminalArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                Text(terminalManager.terminalOutput)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id("terminal")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(10)
            .background(Color.black)
            .cornerRadius(5)
            .onChange(of: terminalManager.terminalOutput) { _ in
                withAnimation { proxy.scrollTo("terminal", anchor: .bottom) }
            }
        }
    }
    
    // MARK: - Command Input Area
    private var commandInputArea: some View {
        HStack(spacing: 10) {
            TextField("Enter command here", text: $command)
                .textFieldStyle(CustomTextFieldStyle())
                .onSubmit { sendCommand() }
            Button("SEND") { sendCommand() }
                .buttonStyle(PrimaryButtonStyle())
        }
    }
    
    // MARK: - Quick Action Buttons
    private var quickActionButtons: some View {
        HStack(spacing: 2) {
            ImageActionButton(imageName: "btn_show_run", action: {
                sendQuickCommand("show running-config")
            })
            ImageActionButton(imageName: "btn_reset", action: {
                showConfirmAlert(title: "Reset Device",
                    message: "This will reset the device to factory defaults. Continue?",
                    action: {
                        sendQuickCommand(TerminalManager.CMD_RESET)
                        // 发送确认
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { bluetoothManager.sendData("\r\n") }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { bluetoothManager.sendData("y\r\n") }
                    })
            })
            ImageActionButton(imageName: "btn_save", action: {
                sendQuickCommand("copy running-config startup-config")
            })
            ImageActionButton(imageName: "btn_reboot", action: {
                showConfirmAlert(title: "Reboot Device",
                    message: "This will reboot the device. Continue?",
                    action: {
                        sendQuickCommand(TerminalManager.CMD_REBOOT)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { bluetoothManager.sendData("\r\n") }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { bluetoothManager.sendData("y\r\n") }
                    })
            })
            ImageActionButton(imageName: "btn_send_gps", action: { sendGPSCommand() })
            ImageActionButton(imageName: "btn_sfp_power", action: { sendSfpPowerCommand() })
        }
        .frame(height: 55)
        .disabled(!canUseCommands())
    }
    
    // MARK: - Login state handler
    private func handleLoginState(_ state: TerminalManager.LoginState) {
        // 不再自动登录，等待用户手动点击登录按钮
        switch state {
        case .waitingUsername:
            // 等待用户输入用户名
            break
        case .waitingPassword:
            // 等待用户输入密码
            break
        case .loggedInUser:
            // 用户已登录到普通模式，等待用户手动点击登录按钮进入特权模式
            break
        case .loggedInPrivileged:
            // 特权模式登录成功
            if !hasVerified {
                hasVerified = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    verifyDevice()
                }
            }
        default:
            break
        }
    }
    
    // MARK: - Device Verification
    private func verifyDevice() {
        terminalManager.clearReceiveBuffer()
        terminalManager.addOutput("\n========================================")
        terminalManager.addOutput("\n[INFO] Auto-verifying device...")
        terminalManager.addOutput("\n[INFO] Sending 'show version' command...")
        terminalManager.addOutput("\n========================================")
        bluetoothManager.sendData("\(TerminalManager.CMD_SHOW_VERSION)\r\n")
        
        // After 3s send space to flush any pager (-- more --)
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            bluetoothManager.sendData(" ")
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) {
            let buffer = terminalManager.getReceiveBuffer()
            let mac = terminalManager.extractMacAddress(buffer)
            terminalManager.addOutput("\n[INFO] Extracted MAC: \(mac)")
            
            if terminalManager.verifyMacAddress(buffer) {
                terminalManager.isVerified = true
                terminalManager.addOutput("\n[SUCCESS] ✓ MAC verified - Company device!")
                terminalManager.addOutput("\n========================================")
            } else {
                terminalManager.addOutput("\n[WARNING] MAC verification failed, trying debug...")
                verifyDebugMode()
            }
        }
    }
    
    private func verifyDebugMode() {
        terminalManager.clearReceiveBuffer()
        terminalManager.addOutput("\n[INFO] Sending debug command...")
        // Step 1: exit pager with 'q', then clear prompt
        bluetoothManager.sendData("q")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            bluetoothManager.sendData("\r\n")
        }
        // Step 2: wait for prompt, then send actual command
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            terminalManager.clearReceiveBuffer()
            bluetoothManager.sendData("\(TerminalManager.CMD_DEBUG_MODE)\r\n")
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            let buffer = terminalManager.getReceiveBuffer()
            if terminalManager.verifyDebugMode(buffer) {
                terminalManager.isVerified = true
                terminalManager.addOutput("\n[SUCCESS] ✓ Debug verified - Company device!")
            } else {
                terminalManager.isVerified = false
                terminalManager.addOutput("\n[WARNING] ✗ Verification failed - Not a company device!")
                terminalManager.addOutput("\n[INFO] All operations are disabled.")
            }
            terminalManager.addOutput("\n========================================")
        }
    }
    
    // MARK: - Actions
    private func login() {
        guard bluetoothManager.isConnected else {
            terminalManager.addOutput("[ERROR] Not connected")
            return
        }
        if terminalManager.isWaitingPassword {
            guard !password.isEmpty else {
                terminalManager.addOutput("[ERROR] Please enter password")
                return
            }
            bluetoothManager.sendData("\(password)\r\n")
        } else if terminalManager.isWaitingUsername {
            guard !username.isEmpty else {
                terminalManager.addOutput("[ERROR] Please enter username")
                return
            }
            bluetoothManager.sendData("\(username)\r\n")
        } else {
            // 状态未知：先发回车唤醒，再依次发用户名和密码
            bluetoothManager.sendData("\r\n")
            if !username.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    bluetoothManager.sendData("\(username)\r\n")
                }
            }
            if !password.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    bluetoothManager.sendData("\(password)\r\n")
                }
            }
        }
    }
    
    private func sendCommand() {
        guard !command.isEmpty else { return }
        guard bluetoothManager.isConnected else { terminalManager.addOutput("[ERROR] Not connected"); return }
        guard canUseCommands() else { terminalManager.addOutput("[ERROR] Please login first"); return }
        terminalManager.addOutput("\n[\(currentTime())] << \(command)")
        bluetoothManager.sendData("\(command)\r\n")
        command = ""
    }
    
    private func sendQuickCommand(_ cmd: String) {
        guard canUseCommands() else { terminalManager.addOutput("[ERROR] Please login first"); return }
        terminalManager.addOutput("\n[\(currentTime())] << \(cmd)")
        bluetoothManager.sendData("\(cmd)\r\n")
    }
    
    private func sendSfpPowerCommand() {
        guard canUseCommands() else { terminalManager.addOutput("[ERROR] Please login first"); return }
        
        // 强制重置状态（防止上次未完成的状态干扰）
        terminalManager.isSfpPending = false
        terminalManager.sfpBuffer = ""
        
        // 先清空当前命令行（Ctrl+U 清空行 + 回车）
        bluetoothManager.sendData("\u{0015}\r\n")
        
        // 延迟 300ms 后再发送实际命令
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            terminalManager.addOutput("\n[\(currentTime())] << \(TerminalManager.CMD_SHOW_INTER)")
            terminalManager.clearReceiveBuffer()
            terminalManager.isSfpPending = true
            terminalManager.sfpBuffer = ""
            bluetoothManager.sendData("\(TerminalManager.CMD_SHOW_INTER)\r\n")
            // 超时保护：15秒后强制弹窗
            DispatchQueue.main.asyncAfter(deadline: .now() + 15.0) {
                guard terminalManager.isSfpPending else { return }
                terminalManager.isSfpPending = false
                let raw = terminalManager.sfpBuffer
                sfpPortList = terminalManager.parseSfpData(raw)
                sfpRawOutput = raw
                showSfpDialog = true
            }
        }
    }
    
    private func sendGPSCommand() {
        guard canUseCommands() else { terminalManager.addOutput("[ERROR] Please login first"); return }
        terminalManager.addOutput("\n[\(currentTime())] << Getting GPS location...")
        
        locationManager.requestLocation { result in
            switch result {
            case .success(let location):
                let lat = location.coordinate.latitude
                let lon = location.coordinate.longitude
                terminalManager.addOutput("\n[SUCCESS] GPS: \(String(format: "%.6f", lat)), \(String(format: "%.6f", lon))")
                let commands = terminalManager.generateGPSCommands(latitude: lat, longitude: lon)
                sendCommandsSequentially(commands)
            case .failure(let error):
                terminalManager.addOutput("\n[ERROR] GPS: \(error.localizedDescription)")
            }
        }
    }
    
    private func sendCommandsSequentially(_ commands: [String]) {
        var index = 0
        func sendNext() {
            guard index < commands.count else {
                terminalManager.addOutput("\n[INFO] GPS configuration completed")
                return
            }
            let cmd = commands[index]
            terminalManager.addOutput("\n[\(currentTime())] << \(cmd)")
            bluetoothManager.sendData("\(cmd)\r\n")
            index += 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { sendNext() }
        }
        sendNext()
    }
    
    private func showConfirmAlert(title: String, message: String, action: @escaping () -> Void) {
        alertTitle = title
        alertMessage = message
        alertAction = action
        showAlert = true
    }
    
    private func canUseCommands() -> Bool {
        return bluetoothManager.isConnected && terminalManager.isLoggedIn && terminalManager.isVerified
    }
    
    private func currentTime() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: Date())
    }
}

// MARK: - Custom Styles
struct CustomTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(10)
            .background(Color(hex: "2a2a3e"))
            .foregroundColor(.white)
            .cornerRadius(5)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(Color(hex: "3282b8"))
            .foregroundColor(.white)
            .cornerRadius(5)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
    }
}

struct ImageActionButton: View {
    let imageName: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // 背景色
                Color(hex: "3282b8")
                // 图片（原始颜色，不受背景影响）
                Image(imageName)
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 43)
            }
            .frame(maxWidth: .infinity, maxHeight: 55)
            .cornerRadius(5)
        }
        .buttonStyle(PlainButtonStyle())  // 防止按钮样式影响图片
    }
}

struct ActionButton: View {
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(hex: "3282b8"))
                .cornerRadius(5)
        }
    }
}

// MARK: - Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - SFP Power Dialog (精致弹窗，真正的表格 UI)
struct SfpPowerDialog: View {
    let portList: [TerminalManager.PortPowerData]
    let rawOutput: String
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(0.7).ignoresSafeArea()
            VStack(spacing: 0) {
                // Card
                VStack(spacing: 0) {
                    // ── Title ──
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("⚡ SFP Optical Power")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(.white)
                            Text("show inter * only")
                                .font(.system(size: 11))
                                .foregroundColor(Color(hex: "3282b8"))
                        }
                        Spacer()
                        // Port count badge
                        Text("\(portList.count) Port\(portList.count != 1 ? "s" : "")")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Color(hex: "FFD700"))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color(hex: "2a2000"))
                                    .overlay(RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color(hex: "FFD700"), lineWidth: 1))
                            )
                            .padding(.trailing, 10)
                        Button(action: { isPresented = false }) {
                            Text("✕").font(.system(size: 18)).foregroundColor(.gray)
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                    .padding(.bottom, 12)

                    Divider().background(Color(hex: "3282b8"))

                    if portList.isEmpty {
                        // 无数据时显示原始输出
                        ScrollView {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("No SFP data found", systemImage: "exclamationmark.triangle")
                                    .foregroundColor(.orange)
                                    .font(.system(size: 13, weight: .medium))
                                Text("Raw output:")
                                    .font(.system(size: 11)).foregroundColor(.gray)
                                Text(rawOutput.trimmingCharacters(in: .whitespacesAndNewlines))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(Color(hex: "aaaaaa"))
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: 300)
                    } else {
                        // ── Table header ──
                        HStack(spacing: 0) {
                            Text("Port")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: "3282b8"))
                            Text("TX (dBm)")
                                .frame(width: 100, alignment: .center)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: "00d4ff"))
                            Text("RX (dBm)")
                                .frame(width: 100, alignment: .center)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(Color(hex: "00ff88"))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(hex: "1e3a5f"))

                        Divider().background(Color(hex: "2a3a5a"))

                        // ── Table rows (scrollable) ──
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(portList.enumerated()), id: \.offset) { idx, data in
                                    SfpPortRow(data: data, isEven: idx % 2 == 0)
                                    Divider().background(Color(hex: "1e2a3a"))
                                }
                            }
                        }
                        .frame(maxHeight: UIScreen.main.bounds.height * 0.65)
                    }

                    Divider().background(Color(hex: "333355"))

                    // ── Close button ──
                    Button(action: { isPresented = false }) {
                        Text("CLOSE")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: "3282b8")))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(LinearGradient(
                            colors: [Color(hex: "1a1a2e"), Color(hex: "0d1b3e")],
                            startPoint: .top, endPoint: .bottom))
                        .overlay(RoundedRectangle(cornerRadius: 20)
                            .stroke(Color(hex: "3282b8"), lineWidth: 1))
                )
                .padding(.horizontal, 16)
            }
        }
    }
}

// MARK: - Single port row
struct SfpPortRow: View {
    let data: TerminalManager.PortPowerData
    let isEven: Bool

    private func signalPct(_ value: String) -> Double {
        guard let dBm = Double(value) else { return 0.05 }
        // 范围 -40~0 dBm，映射到 5%~100%
        let pct = (dBm - (-40.0)) / (0.0 - (-40.0))
        return max(0.05, min(1.0, pct))
    }
    private func signalColor(_ pct: Double) -> Color {
        if pct > 0.7 { return Color(hex: "2ecc71") }
        if pct > 0.4 { return Color(hex: "f39c12") }
        return Color(hex: "e74c3c")
    }

    var body: some View {
        VStack(spacing: 0) {
            // Port name header
            HStack {
                Text("◈  \(data.port)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Color(hex: "FFD700"))
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 6)

            // TX row
            HStack(spacing: 0) {
                // TX label
                Text("TX")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color(hex: "00d4ff"))
                    .frame(width: 34)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color(hex: "00d4ff").opacity(0.12))
                            .overlay(RoundedRectangle(cornerRadius: 4)
                                .stroke(Color(hex: "00d4ff"), lineWidth: 1))
                    )
                    .padding(.leading, 14)

                // Value
                Text("\(data.txPower) dBm")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .center)

                // Signal bar
                SignalBar(pct: signalPct(data.txPower), color: signalColor(signalPct(data.txPower)))
                    .padding(.trailing, 14)
            }
            .padding(.bottom, 6)

            // RX row
            HStack(spacing: 0) {
                Text("RX")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color(hex: "00ff88"))
                    .frame(width: 34)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color(hex: "00ff88").opacity(0.12))
                            .overlay(RoundedRectangle(cornerRadius: 4)
                                .stroke(Color(hex: "00ff88"), lineWidth: 1))
                    )
                    .padding(.leading, 14)

                Text("\(data.rxPower) dBm")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .center)

                SignalBar(pct: signalPct(data.rxPower), color: signalColor(signalPct(data.rxPower)))
                    .padding(.trailing, 14)
            }
            .padding(.bottom, 10)
        }
        .background(isEven ? Color(hex: "0e0e22") : Color(hex: "12122a"))
    }
}

// MARK: - Signal strength bar
struct SignalBar: View {
    let pct: Double
    let color: Color
    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color(hex: "1a1a3a"))
                .frame(width: 36, height: 10)
            RoundedRectangle(cornerRadius: 4)
                .fill(color)
                .frame(width: max(3, 36 * pct), height: 10)
        }
    }
}
