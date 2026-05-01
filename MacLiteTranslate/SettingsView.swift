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

            customProviderSection
        }
        .formStyle(.grouped)
        .padding(18)
    }

    private var customProviderSection: some View {
        Section("自定义 OpenAI 兼容接口") {
            HStack(alignment: .center) {
                Text("可添加多个接口，修改后会自动保存。")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    settings.addCustomProvider()
                } label: {
                    Label("新增接口", systemImage: "plus")
                }
                .buttonStyle(.bordered)
            }

            if settings.customProviders.isEmpty {
                Text("暂无自定义接口。")
                    .foregroundStyle(.secondary)
            } else {
                ForEach($settings.customProviders) { provider in
                    customProviderEditor(provider)
                }
            }
        }
    }

    private func customProviderEditor(_ provider: Binding<CustomProviderConfig>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(provider.wrappedValue.displayName)
                    .font(.headline)

                Spacer()

                Button(role: .destructive) {
                    settings.deleteCustomProvider(id: provider.wrappedValue.id)
                } label: {
                    Label("删除", systemImage: "trash")
                }
                .buttonStyle(.bordered)
            }

            TextField("显示名称", text: provider.name)
            TextField("Base URL，例如 https://api.example.com/v1", text: provider.baseURL)
            TextField("模型名，例如 gpt-4.1-mini", text: provider.model)
            SecureField("API Key", text: provider.apiKey)

            VStack(alignment: .leading, spacing: 6) {
                Text("自定义 Prompt，可选")
                TextEditor(text: provider.prompt)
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
        .padding(.vertical, 8)
    }
}
