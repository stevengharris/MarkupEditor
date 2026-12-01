//
//  ContextMenu.swift
//  MarkupEditor
//

#if os(macOS)
import AppKit
import MarkupEditor
import Testing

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
#endif
