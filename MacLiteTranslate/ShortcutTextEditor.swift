import AppKit
import SwiftUI

struct ShortcutTextEditor: NSViewRepresentable {
    @Binding var text: String
    /// 内容标识。变化时面板恢复该内容保存的滚动位置。
    var contentKey: UUID
    var scrollStore: EditorScrollStore
    var panel: WritableKeyPath<EditorScrollOffsets, CGFloat>
    var onSubmit: (() -> Void)?
    var textInset = NSSize(width: 12, height: 12)

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false

        let textView = SubmitTextView()
        textView.delegate = context.coordinator
        textView.onSubmit = onSubmit
        textView.string = text
        textView.font = .systemFont(ofSize: 15)
        textView.isRichText = false
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(width: scrollView.contentSize.width, height: .greatestFiniteMagnitude)
        textView.textContainerInset = textInset
        textView.backgroundColor = .clear

        scrollView.documentView = textView

        let clipView = scrollView.contentView
        clipView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.clipViewBoundsDidChange(_:)),
            name: NSView.boundsDidChangeNotification,
            object: clipView
        )

        context.coordinator.attach(scrollView: scrollView, contentKey: contentKey)
        return scrollView
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? SubmitTextView else { return }

        let coordinator = context.coordinator
        // 先刷新 parent 和 key：之后替换文本引起的滚动通知都记到新内容名下。
        coordinator.parent = self
        let keyChanged = coordinator.updateKey(contentKey)
        textView.onSubmit = onSubmit

        if textView.string != text {
            coordinator.replaceText(with: text, in: textView)
        }

        if keyChanged {
            coordinator.restoreScrollOffset(for: contentKey)
        }
    }

    static func dismantleNSView(_ nsView: NSScrollView, coordinator: Coordinator) {
        NotificationCenter.default.removeObserver(coordinator)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: ShortcutTextEditor
        private(set) var appliedKey: UUID?

        private weak var scrollView: NSScrollView?
        private var restoreToken = 0
        private var isRestoring = false

        init(parent: ShortcutTextEditor) {
            self.parent = parent
        }

        func attach(scrollView: NSScrollView, contentKey: UUID) {
            self.scrollView = scrollView
            appliedKey = contentKey
            restoreScrollOffset(for: contentKey)
        }

        /// 记下当前内容标识，返回它是否变了。
        func updateKey(_ key: UUID) -> Bool {
            let changed = appliedKey != key
            appliedKey = key
            return changed
        }

        func replaceText(with newText: String, in textView: NSTextView) {
            let undoManager = textView.undoManager
            undoManager?.disableUndoRegistration()
            textView.string = newText
            undoManager?.enableUndoRegistration()
            undoManager?.removeAllActions()
            textView.setSelectedRange(NSRange(location: 0, length: 0))
        }

        func restoreScrollOffset(for key: UUID) {
            let offset = parent.scrollStore.offset(for: key, panel: parent.panel)
            restoreToken += 1
            let token = restoreToken
            isRestoring = true
            apply(offset)

            // 文本视图的布局可能晚一步完成，下一轮再夹一次，防止位置被顶掉。
            DispatchQueue.main.async { [weak self] in
                guard let self, self.restoreToken == token else { return }
                self.apply(offset)
                self.isRestoring = false
            }
        }

        private func apply(_ offset: CGFloat) {
            guard let scrollView else { return }

            let clipView = scrollView.contentView
            scrollView.layoutSubtreeIfNeeded()
            scrollView.documentView?.layoutSubtreeIfNeeded()

            let documentHeight = scrollView.documentView?.bounds.height ?? 0
            let maxOffset = max(0, documentHeight - clipView.bounds.height)
            let target = min(max(0, offset), maxOffset)
            guard abs(clipView.bounds.origin.y - target) > 0.5 else { return }

            clipView.scroll(to: NSPoint(x: clipView.bounds.origin.x, y: target))
            scrollView.reflectScrolledClipView(clipView)
        }

        @objc func clipViewBoundsDidChange(_ notification: Notification) {
            guard !isRestoring else { return }
            guard let clipView = notification.object as? NSClipView else { return }
            guard let key = appliedKey else { return }

            parent.scrollStore.record(clipView.bounds.origin.y, for: key, panel: parent.panel)
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            guard textView.string != parent.text else { return }
            parent.text = textView.string
        }
    }
}

private final class SubmitTextView: NSTextView {
    var onSubmit: (() -> Void)?

    override func keyDown(with event: NSEvent) {
        guard let onSubmit else {
            super.keyDown(with: event)
            return
        }

        let isReturn = event.keyCode == 36 || event.keyCode == 76

        if isReturn {
            if hasMarkedText() {
                super.keyDown(with: event)
                return
            }

            if event.modifierFlags.contains(.shift) {
                insertNewline(nil)
                return
            }

            onSubmit()
            return
        }

        super.keyDown(with: event)
    }
}
