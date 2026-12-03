//
//  ContextMenu.swift
//  MarkupEditor
//

#if os(macOS)
import AppKit
import MarkupEditor
import Testing
#if SWIFT_PACKAGE
import SharedTest
#endif

/// The MarkupDelegate can change the context menu of a MarkupWKWebView on macOS. The behavior is specific
/// to the Swift MarkupEditor.
@MainActor
@Suite
struct ContextMenu {

    final class Delegate: MarkupDelegate {
        var view: MarkupWKWebView?
        var event: NSEvent?

        func markupWillOpenContextMenu(_ view: MarkupWKWebView, menu: NSMenu, event: NSEvent) {
            self.view = view
            self.event = event
            menu.addItem(withTitle: "From delegate", action: nil, keyEquivalent: "")
        }
    }

    @Test("The delegate can change the context menu before it opens")
    func delegateChangesMenu() throws {
        let delegate = Delegate()
        let webView = MarkupWKWebView(markupDelegate: delegate)
        let menu = NSMenu()
        menu.addItem(withTitle: "Existing", action: nil, keyEquivalent: "")
        let event = try #require(NSEvent.mouseEvent(
            with: .rightMouseDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
            context: nil, eventNumber: 0, clickCount: 1, pressure: 1))

        webView.willOpenMenu(menu, with: event)

        #expect(menu.items.map(\.title) == ["Existing", "From delegate"])
        #expect(delegate.view === webView)
        #expect(delegate.event === event)
    }
}

/// Menu items are enabled from the commands `MU.getSelectionState` reports as not applying at the selection.
@MainActor
@Suite
final class MenuValidation: MarkupDelegate {
    var webView: MarkupWKWebView!
    var coordinator: MarkupCoordinator!
    var continuation: CheckedContinuation<Bool, Never>?

    init() async {
        _ = await withCheckedContinuation { continuation in
            self.continuation = continuation
            webView = MarkupWKWebView(markupDelegate: self)
            coordinator = MarkupCoordinator(markupDelegate: self, webView: webView)
            webView.setCoordinatorConfiguration(coordinator)
        }
    }

    func markupDidLoad(_ view: MarkupWKWebView, handler: (()->Void)?) {
        continuation?.resume(returning: true)
        continuation = nil
    }

    private func isEnabled(_ action: Selector) -> Bool {
        webView.validateMenuItem(NSMenuItem(title: "", action: action, keyEquivalent: ""))
    }

    /// Select at the `|` in `html` and cache the selection state the menu validates against.
    private func select(_ html: String) async {
        _ = await webView.setTestHtml(html, sel: "|")
        _ = await webView.getSelectionState()
    }

    @Test("Outdent is disabled until the text is indented", .timeLimit(.minutes(HtmlTest.timeLimit)))
    func outdent() async {
        await select("<p>hel|lo</p>")
        #expect(!isEnabled(#selector(MarkupWKWebView.outdentFromMenu)))
        #expect(isEnabled(#selector(MarkupWKWebView.indentFromMenu)))
        await select("<blockquote><p>hel|lo</p></blockquote>")
        #expect(isEnabled(#selector(MarkupWKWebView.outdentFromMenu)))
    }

    @Test("Marks and links are disabled in a code block", .timeLimit(.minutes(HtmlTest.timeLimit)))
    func codeBlock() async {
        await select("<p>hel|lo</p>")
        #expect(isEnabled(NSSelectorFromString("bold")))
        #expect(isEnabled(#selector(MarkupWKWebView.openLinkDialogFromMenu)))
        await select("<pre><code>le|t x</code></pre>")
        #expect(!isEnabled(NSSelectorFromString("bold")))
        #expect(!isEnabled(NSSelectorFromString("code")))
        #expect(!isEnabled(#selector(MarkupWKWebView.openLinkDialogFromMenu)))
    }

    @Test("Undo and redo follow the reported state", .timeLimit(.minutes(HtmlTest.timeLimit)))
    func undoRedo() async throws {
        await select("<p>h|el|lo</p>")
        #expect(!isEnabled(#selector(MarkupWKWebView.undoFromMenu(_:))))
        #expect(!isEnabled(#selector(MarkupWKWebView.redoFromMenu(_:))))
        try await webView.bold()
        _ = await webView.getSelectionState()
        #expect(isEnabled(#selector(MarkupWKWebView.undoFromMenu(_:))))
        await webView.undo()
        _ = await webView.getSelectionState()
        #expect(isEnabled(#selector(MarkupWKWebView.redoFromMenu(_:))))
    }

    @Test("An item with no reported command stays enabled", .timeLimit(.minutes(HtmlTest.timeLimit)))
    func unreportedItem() async {
        await select("<pre><code>le|t x</code></pre>")
        #expect(isEnabled(#selector(MarkupWKWebView.zoomIn(_:))))
    }

    @Test("Menu actions are named as the editor names their commands")
    func commandNames() {
        #expect(MarkupWKWebView.commandName(for: NSSelectorFromString("bold")) == "bold")
        #expect(MarkupWKWebView.commandName(for: NSSelectorFromString("outdentFromMenu")) == "outdent")
        #expect(MarkupWKWebView.commandName(for: #selector(MarkupWKWebView.zoomIn(_:))) == nil)
        #expect(MarkupWKWebView.commandName(for: nil) == nil)
    }
}
#endif
