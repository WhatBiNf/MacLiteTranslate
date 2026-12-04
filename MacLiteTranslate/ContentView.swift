import AppKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var viewModel = TranslationViewModel()
    @StateObject private var historyStore = HistoryStore()
    @State private var selectedHistoryID: UUID?
    @State private var isClearConfirmationPresented = false

    var body: some View {
        NavigationSplitView {
            historySidebar
        } detail: {
            VStack(spacing: 16) {
                toolbar
                editorArea
                statusArea
            }
            .padding(18)
            .navigationTitle("Mac Lite Translate")
        }
    }

    private var toolbar: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                toolbarPickers
                Spacer(minLength: 12)
                toolbarActions
            }

            VStack(alignment: .leading, spacing: 10) {
                toolbarPickers
                HStack(spacing: 12) {
                    Spacer(minLength: 0)
                    toolbarActions
                }
            }
        }
    }

    private var toolbarPickers: some View {
        HStack(spacing: 12) {
            Picker("接口", selection: $settings.selectedProviderID) {
                ForEach(ProviderKind.allCases) { provider in
                    Text(provider.title).tag(provider.rawValue)
                }

                ForEach(settings.customProviders) { provider in
                    Text(provider.displayName).tag(ProviderSelection.customID(provider.id))
                }
            }
            .frame(minWidth: 170, idealWidth: 210, maxWidth: 240)

            Picker("方向", selection: $settings.selectedDirection) {
                ForEach(LanguageDirection.allCases) { direction in
                    Text(direction.title).tag(direction)
                }
            }
            .frame(minWidth: 150, idealWidth: 180, maxWidth: 220)
        }
    }

    private var toolbarActions: some View {
        HStack(spacing: 10) {
            SettingsLink {
                Label("设置", systemImage: "gearshape")
            }
            .fixedSize(horizontal: true, vertical: false)

            Button {
                startTranslation()
            } label: {
                if viewModel.isTranslating {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Label("翻译", systemImage: "arrow.right.circle.fill")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isTranslating)
            .keyboardShortcut(.return, modifiers: [.command])
            .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var editorArea: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 14) {
                inputPanel
                outputPanel
            }

            VStack(spacing: 14) {
                inputPanel
                    .frame(minHeight: 240)
                outputPanel
                    .frame(minHeight: 240)
            }
        }
    }

    private var inputPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("原文")
                    .font(.headline)
                Spacer()
                Text("Enter 翻译，Shift+Enter 换行")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ZStack(alignment: .topLeading) {
                ShortcutTextEditor(
                    text: $viewModel.sourceText,
                    contentKey: viewModel.contentKey,
                    scrollStore: viewModel.scrollStore,
                    panel: \.source,
                    onSubmit: startTranslation
                )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.22))
                    )

                if viewModel.sourceText.isEmpty {
                    Text("粘贴或输入要翻译的文本")
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 15)
                        .allowsHitTesting(false)
                } else {
                    Button {
                        viewModel.sourceText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("清空原文")
                    .padding(6)
                    .background(.regularMaterial, in: Circle())
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(.top, 8)
                    .padding(.trailing, 8)
                }
            }
        }
        .frame(minWidth: 320, maxWidth: .infinity)
    }

    private var outputPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("译文")
                    .font(.headline)
                Spacer()
                Button("复制") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(viewModel.translatedText, forType: .string)
                }
                .disabled(viewModel.translatedText.isEmpty)
            }

            ShortcutTextEditor(
                text: $viewModel.translatedText,
                contentKey: viewModel.contentKey,
                scrollStore: viewModel.scrollStore,
                panel: \.translated,
                onSubmit: nil,
                textInset: NSSize(width: 8, height: 8)
            )
            .padding(8)
            .background(Color.secondary.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.secondary.opacity(0.22))
            )
        }
        .frame(minWidth: 320, maxWidth: .infinity)
    }

    private var statusArea: some View {
        HStack {
            if let error = viewModel.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            } else if viewModel.isTranslating {
                Text("正在翻译...")
                    .foregroundStyle(.secondary)
            } else {
                Text("API Key 在设置里填写。阿里百炼固定 qwen-mt-plus，其他服务用自定义接口。")
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .font(.footnote)
    }

    private var historySidebar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("历史记录")
                    .font(.headline)
                Spacer()
                Button("清空") {
                    isClearConfirmationPresented = true
                }
                .disabled(historyStore.items.isEmpty)
            }
            .padding([.horizontal, .top], 12)

            if historyStore.items.isEmpty {
                ContentUnavailableView("暂无历史", systemImage: "clock.arrow.circlepath", description: Text("翻译成功后会自动保存。"))
                    .padding(.horizontal, 8)
            } else {
                List(selection: $selectedHistoryID) {
                    ForEach(historyStore.items) { item in
                        historyRow(item)
                            .tag(item.id)
                    }
                }
                .onDeleteCommand {
                    guard let selectedHistoryID else { return }
                    deleteHistory(id: selectedHistoryID)
                }
            }
        }
        .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 360)
        .alert("清空全部历史记录？", isPresented: $isClearConfirmationPresented) {
            Button("清空", role: .destructive) {
                clearHistory()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("此操作不能撤销。")
        }
    }

    private func historyRow(_ item: TranslationHistory) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                Text(item.sourceText)
                    .font(.body)
                    .lineLimit(2)
                Text("\(item.providerName) · \(item.targetLanguage) · \(item.createdAt.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture {
                selectedHistoryID = item.id
                viewModel.load(history: item)
            }

            Button(role: .destructive) {
                deleteHistory(id: item.id)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help("删除这条")
        }
        .padding(.vertical, 4)
        .contextMenu {
            Button("删除这条", role: .destructive) {
                deleteHistory(id: item.id)
            }
        }
    }

    private func startTranslation() {
        guard !viewModel.isTranslating else { return }

        Task {
            guard let draft = await viewModel.translate(settings: settings) else { return }
            let item = historyStore.add(draft)
            viewModel.adopt(history: item)
        }
    }

    private func deleteHistory(id: UUID) {
        historyStore.delete(id: id)
        viewModel.forgetScrollOffsets(for: id)
        if selectedHistoryID == id {
            selectedHistoryID = nil
        }
    }

    private func clearHistory() {
        historyStore.clear()
        viewModel.forgetAllScrollOffsets()
    }
}
