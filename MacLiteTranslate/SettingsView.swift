import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Form {
            Section("内置接口") {
                SecureField("DeepSeek API Key", text: $settings.deepSeekAPIKey)
                Text("DeepSeek 固定使用 deepseek-v4-flash，不启用思考模式。")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                SecureField("阿里百炼 DASHSCOPE API Key", text: $settings.dashScopeAPIKey)
                Text("阿里百炼固定使用 qwen-mt-plus 和 translation_options。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("自定义 OpenAI 兼容接口") {
                TextField("显示名称", text: $settings.customName)
                TextField("Base URL，例如 https://api.example.com/v1", text: $settings.customBaseURL)
                TextField("模型名，例如 gpt-4.1-mini", text: $settings.customModel)
                SecureField("API Key", text: $settings.customAPIKey)

                VStack(alignment: .leading, spacing: 6) {
                    Text("自定义 Prompt，可选")
                    TextEditor(text: $settings.customPrompt)
                        .font(.system(size: 13))
                        .frame(minHeight: 86)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.secondary.opacity(0.22))
                        )
                    Text("支持 {{source}}、{{target}}、{{text}}。留空则使用默认翻译提示词。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .padding(18)
    }
}
