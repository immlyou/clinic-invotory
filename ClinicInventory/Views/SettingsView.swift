import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: InventoryStore
    @AppStorage(AppConfig.operatorNameKey) private var operatorName = ""
    @AppStorage(AppConfig.supabaseURLKey) private var supabaseURL = ""
    @AppStorage(AppConfig.supabaseKeyKey) private var supabaseKey = ""

    @State private var testResult: String?
    @State private var isTesting = false

    var body: some View {
        NavigationStack {
            Form {
                Section("操作人員") {
                    TextField("預設操作人員姓名", text: $operatorName)
                    Text("出入庫時會自動帶入此姓名。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("目前連線") {
                    LabeledContent("網址", value: AppConfig.supabaseURL)
                    LabeledContent("金鑰", value: maskedKey)
                    if let last = store.lastSyncAt {
                        LabeledContent("上次同步", value: DateCoding.displayDateTimeFormatter.string(from: last))
                    }
                    Button {
                        Task { await testConnection() }
                    } label: {
                        if isTesting {
                            ProgressView()
                        } else {
                            Text("測試 Supabase 連線")
                        }
                    }
                    .disabled(isTesting)
                    if let testResult {
                        Text(testResult)
                            .font(.footnote)
                            .foregroundStyle(testResult.contains("成功") ? Color.green : Color.red)
                    }
                }

                Section("覆寫連線設定") {
                    TextField("Supabase URL", text: $supabaseURL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Publishable Key", text: $supabaseKey)
                    Button("還原預設值") {
                        supabaseURL = ""
                        supabaseKey = ""
                        AppConfig.resetConnectionOverrides()
                        testResult = "已還原預設連線，請重新測試。"
                    }
                    Button("套用並重新同步") {
                        Task { await store.refreshAll() }
                    }
                }

                Section("分院") {
                    ForEach(store.clinics) { clinic in
                        HStack {
                            Text(clinic.name)
                            Spacer()
                            Text(clinic.code)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("設定")
        }
    }

    private var maskedKey: String {
        let key = AppConfig.publishableKey
        guard key.count > 10 else { return key }
        return "\(key.prefix(16))…"
    }

    private func testConnection() async {
        isTesting = true
        defer { isTesting = false }
        do {
            let count = try await store.testConnection()
            testResult = "連線成功，讀到 \(count) 間診所。"
            await store.refreshAll()
        } catch {
            testResult = "連線失敗：\(error.localizedDescription)"
        }
    }
}
