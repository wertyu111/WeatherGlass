import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var baseURL = UserDefaults.standard.string(forKey: "aiBaseURL") ?? "https://api.deepseek.com/v1"
    @State private var model = UserDefaults.standard.string(forKey: "aiModel") ?? "deepseek-chat"
    @State private var apiKey = Keychain.read("aiKey") ?? ""

    var body: some View {
        NavigationStack {
            ZStack {
                Backdrop(seed: 1)
                ScrollView {
                    VStack(spacing: 16) {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("AI 接口").font(.headline)
                                Text("兼容 OpenAI /chat/completions 的服务都行，比如 DeepSeek、通用网关。").font(.caption).opacity(0.7)
                                TextField("Base URL", text: $baseURL)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .padding(12)
                                    .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                                TextField("Model", text: $model)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .padding(12)
                                    .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                                SecureField("API Key", text: $apiKey)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .padding(12)
                                    .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                                Text("Key 只存在这台设备的钥匙串里，不会写进代码。").font(.caption2).opacity(0.6)
                            }
                            .foregroundStyle(.white)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        UserDefaults.standard.set(baseURL.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "aiBaseURL")
                        UserDefaults.standard.set(model.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "aiModel")
                        Keychain.save(apiKey.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "aiKey")
                        dismiss()
                    }
                    .tint(.white)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
