import SwiftUI

struct ScanView: View {
    @EnvironmentObject private var store: InventoryStore
    @StateObject private var scanner = BarcodeScannerController()
    @State private var manualBarcode = ""
    @State private var lookupMessage: String?
    @State private var matchedItem: InventoryItem?
    @State private var addBarcode: String?
    @State private var showQuick = false
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                scannerPane
                fallbackPane
            }
            .background(ClinicTheme.groupedBackground)
            .navigationTitle("條碼掃描")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        scanner.toggleTorch()
                    } label: {
                        Image(systemName: scanner.torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                    }
                    .disabled(!scanner.isRunning)
                    .accessibilityIdentifier("torchToggle")
                }
            }
            .onAppear {
                scanner.onCode = { code in
                    handleBarcode(code)
                }
                if CameraAvailability.hasCamera {
                    scanner.start()
                }
            }
            .onDisappear { scanner.stop() }
            .sheet(isPresented: $showQuick) {
                if let matchedItem {
                    QuickTransactionSheet(item: matchedItem)
                }
            }
            .sheet(isPresented: $showAdd) {
                ItemEditorView(mode: .create(barcode: addBarcode ?? ""))
            }
        }
    }

    @ViewBuilder
    private var scannerPane: some View {
        ZStack {
            if CameraAvailability.hasCamera && !scanner.permissionDenied {
                CameraPreviewView(session: scanner.session)
                    .ignoresSafeArea(edges: .top)
                reticle
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "barcode.viewfinder")
                        .font(.system(size: 48))
                    Text(CameraAvailability.isSimulator ? "模擬器沒有相機" : "無法使用相機")
                        .font(.headline)
                    Text("請在下方手動輸入條碼，或使用快速測試查詢。")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.86))
                .foregroundStyle(.white)
            }
        }
        .frame(height: 320)
        .clipped()
    }

    private var reticle: some View {
        RoundedRectangle(cornerRadius: 16)
            .stroke(Color.white, lineWidth: 3)
            .frame(width: 240, height: 140)
            .overlay(alignment: .bottom) {
                Text("將條碼對準框內")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.55))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                    .offset(y: 36)
            }
    }

    private var fallbackPane: some View {
        Form {
            Section("手動輸入條碼") {
                TextField("輸入或貼上條碼", text: $manualBarcode)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("manualBarcodeField")
                Button("查詢條碼") {
                    handleBarcode(manualBarcode)
                }
                .disabled(manualBarcode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityIdentifier("lookupBarcodeButton")
            }

            Section("快速測試查詢") {
                if store.items.isEmpty {
                    Text("目前分院尚無品項。可先新增一筆後再測試掃描流程。")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.items.prefix(5)) { item in
                        Button {
                            handleBarcode(item.barcode?.isEmpty == false ? item.barcode! : item.name)
                        } label: {
                            HStack {
                                Text(item.name)
                                Spacer()
                                Text(item.barcode ?? "無條碼")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Button("測試未知條碼") {
                    handleBarcode("TEST-UNKNOWN-000")
                }
            }

            if let lookupMessage {
                Section {
                    Text(lookupMessage)
                }
            }
        }
    }

    private func handleBarcode(_ raw: String) {
        let code = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty else { return }
        manualBarcode = code
        if let item = store.item(barcode: code) {
            lookupMessage = "找到品項：\(item.name)"
            matchedItem = item
            showQuick = true
        } else {
            lookupMessage = "找不到條碼 \(code)，將開啟新增品項。"
            addBarcode = code
            showAdd = true
        }
    }
}
