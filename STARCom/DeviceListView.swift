import SwiftUI
import CoreBluetooth

struct DeviceListView: View {
    @ObservedObject var bluetoothManager: BluetoothManager
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    @State private var selectedIndex: Int? = nil

    var filteredDevices: [CBPeripheral] {
        let sorted = bluetoothManager.discoveredDevices.sorted {
            let aIsSpp = $0.name?.contains("BT578") == true
            let bIsSpp = $1.name?.contains("BT578") == true
            if aIsSpp != bIsSpp { return aIsSpp }
            return ($0.name ?? "") < ($1.name ?? "")
        }
        if searchText.isEmpty { return sorted }
        return sorted.filter {
            ($0.name ?? "").localizedCaseInsensitiveContains(searchText) ||
            $0.identifier.uuidString.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ZStack {
            Color(hex: "0f0f1e").ignoresSafeArea()
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 4) {
                    HStack {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .foregroundColor(Color(hex: "3282b8"))
                            .font(.system(size: 18))
                        Text("Select Bluetooth Device")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                        Spacer()
                        Button("Cancel") { dismiss() }
                            .foregroundColor(Color(hex: "3282b8"))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)

                    // Scan status
                    HStack(spacing: 6) {
                        if bluetoothManager.isScanning {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: Color(hex: "3282b8")))
                                .scaleEffect(0.8)
                            Text("Scanning for devices...")
                                .font(.system(size: 12))
                                .foregroundColor(Color(hex: "3282b8"))
                        } else {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.system(size: 12))
                            Text("Found \(filteredDevices.count) device(s)")
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                        }
                        Spacer()
                        Button(action: {
                            if bluetoothManager.isScanning { bluetoothManager.stopScanning() }
                            else { bluetoothManager.startScanning() }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: bluetoothManager.isScanning ? "stop.circle" : "arrow.clockwise")
                                Text(bluetoothManager.isScanning ? "Stop" : "Scan Again")
                                    .font(.system(size: 12, weight: .medium))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(bluetoothManager.isScanning ? Color(hex: "5a1a1a") : Color(hex: "1e3a5f"))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(
                                        bluetoothManager.isScanning ? Color.red.opacity(0.6) : Color(hex: "3282b8"), lineWidth: 1))
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                }
                .background(Color(hex: "1a1a2e"))

                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass").foregroundColor(.gray)
                    TextField("Search device name or address...", text: $searchText)
                        .foregroundColor(.white)
                        .autocapitalization(.none)
                }
                .padding(10)
                .background(Color(hex: "2a2a3e"))
                .cornerRadius(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: "444466"), lineWidth: 1))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(hex: "1a1a2e"))

                Divider().background(Color(hex: "3282b8").opacity(0.5))

                // Device list
                if filteredDevices.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "antenna.radiowaves.left.and.right.slash")
                            .font(.system(size: 50))
                            .foregroundColor(.gray.opacity(0.5))
                        Text(bluetoothManager.isScanning ? "Scanning..." : "No devices found")
                            .font(.headline).foregroundColor(.gray)
                        if !bluetoothManager.isScanning {
                            Text("Tap 'Scan Again' to search for nearby devices")
                                .font(.caption).foregroundColor(.gray.opacity(0.7))
                                .multilineTextAlignment(.center).padding(.horizontal)
                        }
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 6) {
                            ForEach(Array(filteredDevices.enumerated()), id: \.element.identifier) { index, peripheral in
                                DeviceRowView(
                                    index: index + 1,
                                    peripheral: peripheral,
                                    isSelected: selectedIndex == index
                                )
                                .onTapGesture { selectedIndex = index }
                                .onLongPressGesture {
                                    bluetoothManager.connect(to: peripheral)
                                    dismiss()
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                    }
                }

                Divider().background(Color(hex: "333355"))

                // Connect button
                Button(action: {
                    if let index = selectedIndex, index < filteredDevices.count {
                        bluetoothManager.connect(to: filteredDevices[index])
                        dismiss()
                    }
                }) {
                    HStack {
                        Image(systemName: "link")
                        Text("Connect")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(selectedIndex != nil ? Color(hex: "3282b8") : Color.gray.opacity(0.3))
                    )
                }
                .disabled(selectedIndex == nil)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color(hex: "1a1a2e"))
            }
        }
        .onAppear { bluetoothManager.startScanning() }
        .onDisappear { bluetoothManager.stopScanning() }
    }
}

struct DeviceRowView: View {
    let index: Int
    let peripheral: CBPeripheral
    let isSelected: Bool

    private var isSpp: Bool { peripheral.name?.contains("BT578") == true || peripheral.name?.contains("SPP") == true }

    var body: some View {
        HStack(spacing: 12) {
            // Index badge
            ZStack {
                Circle()
                    .fill(isSelected ? Color(hex: "3282b8") : Color(hex: "2a2a4a"))
                    .frame(width: 30, height: 30)
                Text("\(index)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(isSelected ? Color(hex: "FFD700") : .white)
            }

            // Device info
            VStack(alignment: .leading, spacing: 3) {
                Text(peripheral.name ?? "Unknown Device")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(isSelected ? Color(hex: "FFD700") : .white)
                Text(peripheral.identifier.uuidString)
                    .font(.system(size: 10))
                    .foregroundColor(.gray)
                    .lineLimit(1)
            }

            Spacer()

            // Tags
            VStack(alignment: .trailing, spacing: 3) {
                if isSpp {
                    TagBadge(text: "SPP", color: Color(hex: "3282b8"))
                }
            }

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(Color(hex: "FFD700"))
                    .font(.system(size: 18))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color(hex: "1e3a5f") : Color(hex: "12122a"))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(
                    isSelected ? Color(hex: "3282b8") : Color(hex: "2a2a4a"), lineWidth: 1))
        )
    }
}

struct TagBadge: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(RoundedRectangle(cornerRadius: 5).fill(color.opacity(0.15))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(color, lineWidth: 1)))
    }
}
