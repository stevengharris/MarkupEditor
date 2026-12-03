//
//  FileDrop.swift
//  MarkupEditor
//

#if os(macOS)
import AppKit
import WebKit
import MarkupEditor
import Testing

/// Files dragged onto a MarkupWKWebView on macOS are offered to the MarkupDelegate. The behavior is specific
/// to the Swift MarkupEditor.
@MainActor
@Suite
struct FileDrop {

    final class Delegate: MarkupDelegate {
        var accepts: (URL) -> Bool = { _ in true }
        var dropped: [(url: URL, point: CGPoint)] = []

        func markupCanDrop(_ view: MarkupWKWebView, fileURL: URL) -> Bool { accepts(fileURL) }

        func markupDrop(_ view: MarkupWKWebView, fileURL: URL, at point: CGPoint) -> Bool {
            dropped.append((fileURL, point))
            return true
        }
    }

    private let first = URL(fileURLWithPath: "/tmp/a.md")
    private let second = URL(fileURLWithPath: "/tmp/b.png")

    @Test("Only the first dropped file reaches the delegate, at the drop point")
    func firstFileOnly() {
        let delegate = Delegate()
        let webView = MarkupWKWebView(markupDelegate: delegate)
        let handled = webView.handleFileDrop(urls: [first, second], at: CGPoint(x: 10, y: 20))
        #expect(handled)
        #expect(delegate.dropped.count == 1)
        #expect(delegate.dropped.first?.url == first)
        #expect(delegate.dropped.first?.point == CGPoint(x: 10, y: 20))
    }

    @Test("A drop with no files is not handled")
    func noFiles() {
        let delegate = Delegate()
        let webView = MarkupWKWebView(markupDelegate: delegate)
        #expect(!webView.handleFileDrop(urls: [], at: .zero))
        #expect(delegate.dropped.isEmpty)
    }

    @Test("A file the delegate cannot drop is not offered")
    func rejectedFile() {
        let delegate = Delegate()
        delegate.accepts = { _ in false }
        let webView = MarkupWKWebView(markupDelegate: delegate)
        #expect(!webView.handleFileDrop(urls: [first], at: .zero))
        #expect(delegate.dropped.isEmpty)
        #expect(!webView.canDropFiles(urls: [first]))
    }

    @Test("The drag operation is copy when the delegate accepts the file and none when it does not")
    func dragOperation() {
        let delegate = Delegate()
        let webView = MarkupWKWebView(markupDelegate: delegate)
        #expect(webView.fileDragOperation(urls: [first]) == .copy)
        delegate.accepts = { _ in false }
        #expect(webView.fileDragOperation(urls: [first]).isEmpty)
        #expect(webView.fileDragOperation(urls: []).isEmpty)
    }

    @Test("The default delegate drops nothing")
    func defaultDelegate() {
        final class Plain: MarkupDelegate {}
        let webView = MarkupWKWebView(markupDelegate: Plain())
        #expect(!webView.canDropFiles(urls: [first]))
        #expect(!webView.handleFileDrop(urls: [first], at: .zero))
    }

    @Test("The point passed to JavaScript is in CSS pixels, so page zoom is divided out")
    func pointIsZoomed() {
        let webView = MarkupWKWebView(markupDelegate: Delegate())
        webView.pageZoom = 2
        #expect(webView.cssPoint(forViewPoint: CGPoint(x: 100, y: 40)) == CGPoint(x: 50, y: 20))
    }
}
#endif
