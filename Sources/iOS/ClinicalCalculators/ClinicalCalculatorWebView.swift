import SwiftUI
import WebKit
import OSLog
#if os(macOS)
import AppKit
#else
import UIKit
#endif

#if os(macOS)
private typealias PlatformViewRepresentable = NSViewRepresentable
#else
private typealias PlatformViewRepresentable = UIViewRepresentable
#endif

struct ClinicalCalculatorWebView: PlatformViewRepresentable {
    let fileName: String

    #if os(macOS)
    @MainActor
    func makeNSView(context: Context) -> WKWebView {
        Self.makeWebView(fileName: fileName, navigationDelegate: context.coordinator)
    }

    @MainActor
    func updateNSView(_ uiView: WKWebView, context: Context) {
        context.coordinator.reloadIfNeeded(fileName: fileName, in: uiView)
    }
    #else
    @MainActor
    func makeUIView(context: Context) -> WKWebView {
        Self.makeWebView(fileName: fileName, navigationDelegate: context.coordinator)
    }

    @MainActor
    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.reloadIfNeeded(fileName: fileName, in: uiView)
    }
    #endif

    @MainActor
    private static func makeWebView(fileName: String, navigationDelegate: Coordinator) -> WKWebView {
        let webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        #if os(iOS)
        webView.scrollView.isScrollEnabled = true
        #endif
        webView.allowsBackForwardNavigationGestures = true
        webView.navigationDelegate = navigationDelegate
        navigationDelegate.reloadIfNeeded(fileName: fileName, in: webView)
        return webView
    }

    /// Resolves a calculator file in the bundle and loads it (or the
    /// fallback page when the file is missing).
    @MainActor
    private static func load(fileName: String, into webView: WKWebView) {
        let baseName = fileName.replacingOccurrences(of: ".htm", with: "")
        
        // Primary bundle location after ClinicalCalculators is a bundle resource
        var url = Bundle.main.url(forResource: baseName, withExtension: "htm", subdirectory: "ClinicalCalculators/Data")
        if url == nil {
            url = Bundle.main.url(forResource: baseName, withExtension: "htm", subdirectory: "Resources/ClinicalCalculators/Data")
        }
        if url == nil {
            url = Bundle.main.url(forResource: baseName, withExtension: "htm", subdirectory: nil)
        }
        if url == nil {
            url = Bundle.main.url(forResource: baseName, withExtension: "html", subdirectory: nil)
        }

        if let url {
            let readAccess = url.deletingLastPathComponent()
            webView.loadFileURL(url, allowingReadAccessTo: readAccess)
        } else {
            Coordinator.log.error("calculator \(fileName): no file found in bundle; showing fallback page")
            let html = "<html><body><h2>Calculator file not found</h2><p>\(fileName)</p></body></html>"
            webView.loadHTMLString(html, baseURL: nil)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(fileName: fileName)
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "ClinicalCalculators")

        let fileName: String
        /// The file most recently loaded into the web view. `update*` only
        /// reloads when it actually changes — otherwise re-renders would
        /// reset a half-filled calculator form.
        private var loadedFileName: String?

        init(fileName: String) {
            self.fileName = fileName
            super.init()
        }

        @MainActor
        func reloadIfNeeded(fileName: String, in webView: WKWebView) {
            guard loadedFileName != fileName else { return }
            loadedFileName = fileName
            ClinicalCalculatorWebView.load(fileName: fileName, into: webView)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            let loaded = webView.url?.absoluteString ?? "(inline fallback page)"
            Self.log.debug("calculator \(self.fileName) loaded: \(loaded)")
            webView.evaluateJavaScript("document.title") { result, _ in
                Self.log.debug("calculator \(self.fileName) page title: \(result as? String ?? "nil")")
                #if DEBUG
                if let value = Self.debugInputValue {
                    self.simulateInput(value, in: webView)
                }
                #endif
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            Self.log.error("calculator \(self.fileName) load failed: \(error.localizedDescription)")
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            Self.log.error("calculator \(self.fileName) provisional load failed: \(error.localizedDescription)")
        }

        #if DEBUG
        /// `-debugCalcInput <value>`: after the page finishes loading, type the
        /// value into the first input field and log every field's resulting
        /// value. Inert in Release builds.
        static var debugInputValue: String? {
            let args = ProcessInfo.processInfo.arguments
            guard let index = args.firstIndex(of: "-debugCalcInput"), index + 1 < args.count else { return nil }
            return args[index + 1]
        }

        private func simulateInput(_ value: String, in webView: WKWebView) {
            // Step 1: type the value and fire the events the page listens for.
            let typeScript = """
            (function(){
              var ins = Array.prototype.slice.call(document.querySelectorAll('input[type="text"]'));
              var h = ins[0];
              if (h) {
                h.focus();
                h.value = "\(value)";
                h.dispatchEvent(new Event('blur'));
                h.dispatchEvent(new Event('change'));
                h.dispatchEvent(new Event('keyup'));
              }
            })();
            """
            webView.evaluateJavaScript(typeScript) { _, error in
                if let error {
                    Self.log.error("calculator \(self.fileName) debug input simulation failed: \(error.localizedDescription)")
                    return
                }
                // Step 2: read the fields back once the page handlers have run.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    let readScript = """
                    JSON.stringify(Array.prototype.slice.call(
                      document.querySelectorAll('input[type="text"]')
                    ).map(function(i){ return i.value; }))
                    """
                    webView.evaluateJavaScript(readScript) { result, readError in
                        if let readError {
                            Self.log.error("calculator \(self.fileName) debug read-back failed: \(readError.localizedDescription)")
                        } else if let result {
                            Self.log.info("calculator \(self.fileName) debug input '\(value)' -> field values: \(result as? String ?? "nil")")
                        }
                    }
                }
            }
        }
        #endif
    }
}

// WKNavigationDelegate policy, in an extension: methods declared in the
// main body of a @MainActor class only "nearly match" this requirement
// (WK_SWIFT_ASYNC handler) and would never be invoked.
extension ClinicalCalculatorWebView.Coordinator {
    @MainActor
    // The SDK requirement takes an async decision handler
    // (WK_SWIFT_ASYNC); a sync-typed handler only "nearly matches"
    // and the policy would never be invoked.
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) async -> Void) {
        let allow = navigationAction.request.url?.scheme == "file"
        Task { await decisionHandler(allow ? .allow : .cancel) }
    }

}
