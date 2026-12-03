import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        Form {
            Section("内置接口") {
                SecureField("阿里百炼 DASHSCOPE API Key", text: $settings.dashScopeAPIKey)
                Text("阿里百炼固定使用 qwen-mt-plus 和 translation_options。模型名不能改。")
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
            VStack(alignment: .leading, spacing: 4) {
                Text("使用 OpenAI Chat Completions。填写服务的 Base URL 和模型名，修改后会自动保存。")
                Text("DeepSeek：https://api.deepseek.com")
                Text("OpenAI：https://api.openai.com/v1")
                Text("OpenRouter：https://openrouter.ai/api/v1")
                Text("Ollama：http://127.0.0.1:11434/v1")
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            Button {
                settings.addCustomProvider()
            } label: {
                Label("新增接口", systemImage: "plus")
            }
            .buttonStyle(.bordered)

            if settings.customProviders.isEmpty {
                Text("暂无自定义接口。")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(settings.customProviders) { provider in
                    customProviderEditor(id: provider.id)
                }
            }
        }
    }

    private func binding(for id: UUID) -> Binding<CustomProviderConfig> {
        Binding(
            get: {
                settings.customProviders.first { $0.id == id } ?? CustomProviderConfig(id: id)
            },
            set: { newValue in
                guard let index = settings.customProviders.firstIndex(where: { $0.id == id }) else { return }
                settings.customProviders[index] = newValue
            }
        )
    }

    private func customProviderEditor(id: UUID) -> some View {
        let provider = binding(for: id)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(provider.wrappedValue.displayName)
                    .font(.headline)

                Spacer()

                Button(role: .destructive) {
                    settings.deleteCustomProvider(id: id)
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
