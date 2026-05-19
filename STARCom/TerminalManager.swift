import Foundation
import Combine

class TerminalManager: ObservableObject {
    @Published var terminalOutput: String = ""
    @Published var isLoggedIn: Bool = false
    @Published var isVerified: Bool = false
    @Published var isWaitingUsername: Bool = false
    @Published var isWaitingPassword: Bool = false

    private var receiveBuffer: String = ""
    private var hasVerified: Bool = false

    var sfpBuffer: String = ""
    var isSfpPending: Bool = false

    enum LoginState {
        case unknown
        case waitingUsername
        case waitingPassword
        case loggedInUser
        case loggedInPrivileged
    }

    private var currentState: LoginState = .unknown

    static let CMD_SHOW_RUN    = "show running-config"
    static let CMD_RESET       = "reload default"
    static let CMD_SAVE        = "copy running-config startup-config"
    static let CMD_REBOOT      = "reload cold"
    static let CMD_SHOW_INTER  = "show inter * only"
    static let CMD_SHOW_VERSION = "show version"
    static let CMD_DEBUG_MODE  = "platform debug allow hZcShX68z0kgdaq"

    private let companyMacPrefixes = ["bc:9c:c5", "fc:7d:6c", "BC:9C:C5", "FC:7D:6C"]

    // MARK: - Output

    func addOutput(_ text: String) {
        DispatchQueue.main.async {
            var cleaned = text
            // 彻底清理 ANSI 转义序列
            if let re = try? NSRegularExpression(pattern: "\u{001B}\\[[;\\d]*[A-Za-z]") {
                cleaned = re.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
            }
            if let re = try? NSRegularExpression(pattern: "\u{001B}\\[\\?[\\d]+[hl]") {
                cleaned = re.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
            }
            cleaned = cleaned.replacingOccurrences(of: "\u{001B}[=>]", with: "")
            // 清理所有剩余 ESC+单字符序列（必须在其他 ESC 序列处理之后）
            if let re = try? NSRegularExpression(pattern: "\u{001B}.") {
                cleaned = re.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
            }
            // 退格符及其前一个字符（\u0008 + 任意字符）
            if let re = try? NSRegularExpression(pattern: "\u{0008}.") {
                cleaned = re.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
            }
            // 移除 [D 残留（已由上面 ESC 序列处理覆盖，保留作兜底）
            if let re = try? NSRegularExpression(pattern: "\\[D") {
                cleaned = re.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
            }
            cleaned = cleaned.replacingOccurrences(of: "\r", with: "")
            // 过滤 -- more -- 分页提示行
            let filteredLines = cleaned.components(separatedBy: "\n").filter { line in
                let t = line.trimmingCharacters(in: .whitespaces)
                return !t.hasPrefix("-- more") && !t.hasPrefix("--more") && !t.contains("next page:") && !t.contains("continue: g")
            }
            cleaned = filteredLines.joined(separator: "\n")
            self.terminalOutput += cleaned
        }
    }

    // MARK: - Login state

    func processData(_ data: String) -> LoginState {
        receiveBuffer += data
        if isSfpPending { sfpBuffer += data }

        let lower = data.lowercased()

        if lower.contains("username:") || lower.contains("login:") {
            currentState = .waitingUsername
            DispatchQueue.main.async { self.isWaitingUsername = true; self.isWaitingPassword = false }
            return currentState
        }

        if lower.contains("password:") {
            currentState = .waitingPassword
            DispatchQueue.main.async { self.isWaitingUsername = false; self.isWaitingPassword = true }
            return currentState
        }

        // 严格判断：# / > 必须在行尾且行长 < 40
        for line in data.components(separatedBy: "\n") {
            let t = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if t.hasSuffix("#") && t.count < 40 {
                currentState = .loggedInPrivileged
                DispatchQueue.main.async { self.isLoggedIn = true; self.isWaitingUsername = false; self.isWaitingPassword = false }
                return currentState
            }
            if t.hasSuffix(">") && t.count < 40 {
                currentState = .loggedInUser
                DispatchQueue.main.async { self.isLoggedIn = true; self.isWaitingUsername = false; self.isWaitingPassword = false }
                return currentState
            }
        }

        return .unknown
    }

    // MARK: - SFP

    struct PortPowerData {
        let port: String
        let txPower: String
        let rxPower: String
    }

    func parseSfpData(_ rawOutput: String) -> [PortPowerData] {
        print("SFP_PARSE: ========== 开始解析 SFP 数据 ==========")
        print("SFP_PARSE: 原始数据长度: \(rawOutput.count) 字符")
        
        // 先清理 ANSI 转义序列和残留的光标控制序列
        var cleaned = rawOutput
        if let re = try? NSRegularExpression(pattern: "\u{001B}\\[[;\\d]*[A-Za-z]") {
            cleaned = re.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
        }
        if let re = try? NSRegularExpression(pattern: "\u{001B}\\[\\?[\\d]+[hl]") {
            cleaned = re.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
        }
        cleaned = cleaned.replacingOccurrences(of: "\u{001B}[=>]", with: "")
        if let re = try? NSRegularExpression(pattern: "\u{0008}+") {
            cleaned = re.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
        }
        // 清理残留的 [D [C [A [B 光标控制（直接删除）
        cleaned = cleaned.replacingOccurrences(of: "[D", with: "")
        cleaned = cleaned.replacingOccurrences(of: "[C", with: "")
        cleaned = cleaned.replacingOccurrences(of: "[A", with: "")
        cleaned = cleaned.replacingOccurrences(of: "[B", with: "")
        // 清理 "uit: ^C" 垃圾
        if let re = try? NSRegularExpression(pattern: "uit:\\s*\\^C") {
            cleaned = re.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
        }
        cleaned = cleaned.replacingOccurrences(of: "\r", with: "")
        
        print("SFP_PARSE: 清理后数据长度: \(cleaned.count) 字符")
        
        // 检查清理后的数据是否包含 Port23 和 Port24
        let hasPort23InCleaned = cleaned.contains("Port23")
        let hasPort24InCleaned = cleaned.contains("Port24")
        print("SFP_PARSE: 清理后数据包含 Port23: \(hasPort23InCleaned), Port24: \(hasPort24InCleaned)")
        
        // 如果清理后有 Port23/24，打印它们周围的内容
        if hasPort23InCleaned, let range = cleaned.range(of: "Port23") {
            let pos = cleaned.distance(from: cleaned.startIndex, to: range.lowerBound)
            let start = max(0, pos - 50)
            let end = min(cleaned.count, pos + 100)
            let startIdx = cleaned.index(cleaned.startIndex, offsetBy: start)
            let endIdx = cleaned.index(cleaned.startIndex, offsetBy: end)
            let context = String(cleaned[startIdx..<endIdx]).replacingOccurrences(of: "\n", with: "\\n")
            print("SFP_PARSE: Port23 周围内容: [\(context)]")
        }
        if hasPort24InCleaned, let range = cleaned.range(of: "Port24") {
            let pos = cleaned.distance(from: cleaned.startIndex, to: range.lowerBound)
            let start = max(0, pos - 50)
            let end = min(cleaned.count, pos + 100)
            let startIdx = cleaned.index(cleaned.startIndex, offsetBy: start)
            let endIdx = cleaned.index(cleaned.startIndex, offsetBy: end)
            let context = String(cleaned[startIdx..<endIdx]).replacingOccurrences(of: "\n", with: "\\n")
            print("SFP_PARSE: Port24 周围内容: [\(context)]")
        }

        // 合并所有非空行为一个大字符串
        let lines = cleaned.components(separatedBy: "\n")
        var allText = ""
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }
            
            // 跳过命令回显、提示符行、-- more -- 分页提示
            // 但是！如果行中包含 "Port" 关键字，说明是数据行，不要跳过
            if !trimmed.contains("Port") {
                if trimmed == "#" || trimmed.hasPrefix("sh ") || trimmed.hasPrefix("show ")
                    || trimmed.hasPrefix("-- more") || trimmed.hasPrefix("--more")
                    || trimmed.contains("next page:") || trimmed.contains("continue: g")
                    || trimmed.hasPrefix("--") { continue }
            }
            
            allText += " " + trimmed
        }
        
        // 用 Port 关键字分割（允许前面有空格）
        var fullText = allText
        print("SFP_PARSE: 合并后文本长度: \(fullText.count) 字符")
        let preview = fullText.count > 500 ? String(fullText.prefix(500)) + "..." : fullText
        print("SFP_PARSE: 合并后文本预览: \(preview)")
        
        // 检查是否包含 Port23 和 Port24
        let hasPort23InFull = fullText.contains("Port23")
        let hasPort24InFull = fullText.contains("Port24")
        print("SFP_PARSE: 合并后文本包含 Port23: \(hasPort23InFull), Port24: \(hasPort24InFull)")
        
        // 特殊修复：Port23 和 Port24 经常在分页位置被破坏
        // 查找 Port22 后面是否有缺失的端口
        if let port22Range = fullText.range(of: "Port22") {
            let port22Pos = fullText.distance(from: fullText.startIndex, to: port22Range.lowerBound)
            let port25Range = fullText.range(of: "Port25")
            
            // 确定检查范围：Port22 到 Port25（如果存在）或到文本末尾
            let endPos: Int
            if let p25Range = port25Range {
                endPos = fullText.distance(from: fullText.startIndex, to: p25Range.lowerBound)
            } else {
                endPos = fullText.count
            }
            
            let startIdx = fullText.index(fullText.startIndex, offsetBy: port22Pos)
            let endIdx = fullText.index(fullText.startIndex, offsetBy: endPos)
            let between = String(fullText[startIdx..<endIdx])
            
            print("SFP_PARSE: Port22 后的内容长度: \(between.count) 字符")
            
            // 检查是否缺少 Port23 或 Port24
            let hasPort23 = between.contains("Port23")
            let hasPort24 = between.contains("Port24")
            
            if !hasPort23 || !hasPort24 {
                print("SFP_PARSE: 检测到缺失端口 - Port23: \(hasPort23), Port24: \(hasPort24)")
                
                // 查找所有 Tx(dBm) 模式
                if let txPattern = try? NSRegularExpression(pattern: "Tx\\(dBm\\)\\s+([\\-\\d\\.]+)\\s+Rx\\(dBm\\)\\s+([\\-\\d\\.inf]+)") {
                    let matches = txPattern.matches(in: between, range: NSRange(between.startIndex..., in: between))
                    var txRxPairs: [String] = []
                    
                    for match in matches {
                        if let txRange = Range(match.range(at: 1), in: between),
                           let rxRange = Range(match.range(at: 2), in: between) {
                            let tx = String(between[txRange])
                            let rx = String(between[rxRange])
                            txRxPairs.append("Tx(dBm) \(tx) Rx(dBm) \(rx)")
                        }
                    }
                    
                    print("SFP_PARSE: 在 Port22 后找到 \(txRxPairs.count) 个 Tx/Rx 对")
                    
                    // 第一个是 Port22 本身，后面的是 Port23, Port24...
                    if txRxPairs.count >= 2 {
                        // 重建这部分内容
                        var rebuilt = String(fullText[..<startIdx])
                        
                        // Port22
                        rebuilt += "Port22 \(txRxPairs[0]) "
                        
                        // Port23
                        if txRxPairs.count >= 2 {
                            rebuilt += "Port23 \(txRxPairs[1]) "
                        }
                        
                        // Port24
                        if txRxPairs.count >= 3 {
                            rebuilt += "Port24 \(txRxPairs[2]) "
                        }
                        
                        // 添加剩余内容
                        if let p25Range = port25Range {
                            rebuilt += String(fullText[p25Range.lowerBound...])
                        }
                        // 如果 Port25 不存在，不需要添加任何内容，因为 Port23 和 Port24 已经重建完成
                        
                        fullText = rebuilt
                        print("SFP_PARSE: 已重建 Port22 后的区域")
                    }
                }
            }
        }
        
        // 用 Port 关键字分割（使用单词边界）
        var portBlocks: [String] = []
        let portPattern = try? NSRegularExpression(pattern: "\\b(Port\\d+)")
        
        var matchCount = 0
        if let portPattern = portPattern {
            let matches = portPattern.matches(in: fullText, range: NSRange(fullText.startIndex..., in: fullText))
            matchCount = matches.count
            var lastStart: String.Index?
            var lastPortName: String?
            
            for match in matches {
                if let range1 = Range(match.range(at: 1), in: fullText) {
                    let portName = String(fullText[range1])
                    
                    if let lastPort = lastPortName, let start = lastStart {
                        let blockRange = start..<range1.lowerBound
                        let block = String(fullText[blockRange]).trimmingCharacters(in: .whitespaces)
                        portBlocks.append(lastPort + " " + block)
                    }
                    
                    lastPortName = portName
                    lastStart = range1.upperBound
                }
            }
            
            // 保存最后一个 Port
            if let lastPort = lastPortName, let start = lastStart, start < fullText.endIndex {
                let block = String(fullText[start...]).trimmingCharacters(in: .whitespaces)
                portBlocks.append(lastPort + " " + block)
                let blockPreview = block.count > 100 ? String(block.prefix(100)) : block
                print("SFP_PARSE: 找到端口块: \(lastPort) -> \(blockPreview)")
            }
        }
        
        print("SFP_PARSE: 总共匹配到 \(matchCount) 个 Port 关键字")
        print("SFP_PARSE: 总共生成 \(portBlocks.count) 个端口数据块")
        
        var result: [PortPowerData] = []

        // Pattern: 匹配 Tx 和 Rx 值，允许它们之间有换行
        let pattern = try? NSRegularExpression(pattern:
            "[Tt][xX]\\s*\\([Dd][Bb][Mm]\\)\\s*([\\-\\d\\.]+|\\-inf|inf)\\s+[Rr][xX]\\s*\\([Dd][Bb][Mm]\\)\\s*([\\-\\d\\.]+|\\-inf|inf)")

        for block in portBlocks {
            if block.count < 8 { continue }
            
            // 提取端口名（第一个单词）
            let parts = block.components(separatedBy: " ")
            guard parts.count >= 2 else {
                print("SFP_PARSE: 跳过无效块: \(block)")
                continue
            }
            let portName = parts[0]
            let data = parts.dropFirst().joined(separator: " ")
            
            // 匹配 Tx 和 Rx 值
            if let pattern = pattern, let m = pattern.firstMatch(in: data, range: NSRange(data.startIndex..., in: data)) {
                func g(_ i: Int) -> String {
                    guard let r = Range(m.range(at: i), in: data) else { return "" }
                    return String(data[r]).trimmingCharacters(in: .whitespaces)
                }
                let txPower = g(1)
                let rxPower = g(2)
                result.append(PortPowerData(port: simplifyPortName(portName), txPower: txPower, rxPower: rxPower))
                print("SFP_PARSE: ✓ 解析成功: \(portName) -> Tx=\(txPower), Rx=\(rxPower)")
            } else {
                print("SFP_PARSE: ✗ 未找到 Tx/Rx 数据: \(portName)")
            }
        }
        
        print("SFP_PARSE: ========== 解析完成，共 \(result.count) 个端口 ==========")
        
        // 去重：使用 Dictionary 保留最后一个相同端口的数据
        var uniquePorts: [String: PortPowerData] = [:]
        for port in result {
            uniquePorts[port.port] = port
        }
        
        // 转回数组并排序
        let uniqueResult = Array(uniquePorts.values).sorted { extractPortNumber($0.port) < extractPortNumber($1.port) }
        
        if uniqueResult.count != result.count {
            print("SFP_PARSE: ⚠️ 去重：从 \(result.count) 个减少到 \(uniqueResult.count) 个")
        }
        
        return uniqueResult
    }

    private func simplifyPortName(_ fullName: String) -> String {
        if let re = try? NSRegularExpression(pattern: "(\\d+)/(\\d+)$"),
           let m = re.firstMatch(in: fullName, range: NSRange(fullName.startIndex..., in: fullName)),
           let r = Range(m.range(at: 2), in: fullName) {
            return "Port" + String(fullName[r])
        }
        if let re = try? NSRegularExpression(pattern: "(\\d+)$"),
           let m = re.firstMatch(in: fullName, range: NSRange(fullName.startIndex..., in: fullName)),
           let r = Range(m.range(at: 1), in: fullName) {
            return "Port" + String(fullName[r])
        }
        return fullName.count > 10 ? String(fullName.prefix(10)) : fullName
    }

    private func extractPortNumber(_ portName: String) -> Int {
        if let re = try? NSRegularExpression(pattern: "\\d+"),
           let m = re.firstMatch(in: portName, range: NSRange(portName.startIndex..., in: portName)),
           let r = Range(m.range, in: portName),
           let n = Int(String(portName[r])) { return n }
        return 0
    }

    // MARK: - GPS

    func generateGPSCommands(latitude: Double, longitude: Double) -> [String] {
        let latDir = latitude >= 0 ? "north" : "south"
        let lonDir = longitude >= 0 ? "east" : "west"
        return [
            "configure terminal",
            String(format: "gps latitude %@ %.6f", latDir, abs(latitude)),
            String(format: "gps longitude %@ %.6f", lonDir, abs(longitude)),
            "exit"
        ]
    }

    // MARK: - Verification

    func verifyMacAddress(_ data: String) -> Bool {
        let upper = data.uppercased()
        for prefix in companyMacPrefixes {
            let p = prefix.uppercased()
            if upper.contains(p) { return true }
            if upper.contains(p.replacingOccurrences(of: ":", with: "")) { return true }
            if upper.contains(p.replacingOccurrences(of: ":", with: "-")) { return true }
            if upper.contains(p.replacingOccurrences(of: ":", with: ".")) { return true }
        }
        return false
    }

    func extractMacAddress(_ data: String) -> String {
        let patterns = [
            "([0-9A-Fa-f]{2}[:-]){5}([0-9A-Fa-f]{2})",
            "([0-9A-Fa-f]{4}\\.){2}([0-9A-Fa-f]{4})",
            "([0-9A-Fa-f]{12})"
        ]
        for pattern in patterns {
            if let re = try? NSRegularExpression(pattern: pattern),
               let m = re.firstMatch(in: data, range: NSRange(data.startIndex..., in: data)),
               let r = Range(m.range, in: data) {
                return String(data[r])
            }
        }
        return "No MAC address found"
    }

    func verifyDebugMode(_ data: String) -> Bool {
        return data.contains("NOTE: 'debug' command syntax, semantics and behavior are subject to change")
    }

    // MARK: - Buffer

    func clearReceiveBuffer() { receiveBuffer = "" }
    func getReceiveBuffer() -> String { receiveBuffer }

    func reset() {
        currentState = .unknown
        isLoggedIn = false
        isVerified = false
        hasVerified = false
        isWaitingUsername = false
        isWaitingPassword = false
        receiveBuffer = ""
        sfpBuffer = ""
        isSfpPending = false
    }
}
