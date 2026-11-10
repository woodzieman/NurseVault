import SwiftUI
import WebKit

struct ClinicalCalculatorWebView: UIViewRepresentable {
    let fileName: String

    @MainActor
    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.scrollView.isScrollEnabled = true
        webView.allowsBackForwardNavigationGestures = true

        let baseName = fileName.replacingOccurrences(of: ".htm", with: "")
        
        // Primary bundle location after ClinicalCalculators is a bundle resource
        var url = Bundle.main.url(forResource: baseName, withExtension: "htm", subdirectory: "ClinicalCalculators/Data")
        if url == nil {
            url = Bundle.main.url(forResource: baseName, withExtension: "htm", subdirectory: "Resources/ClinicalCalculators/Data")
        }
        if url == nil {
            url = Bundle.main.url(forResource: baseName, withExtension: "html", subdirectory: nil)
        }

        if let url {
            let readAccess = url.deletingLastPathComponent()
            webView.loadFileURL(url, allowingReadAccessTo: readAccess)
        } else {
            let html = "<html><body><h2>Calculator file not found</h2><p>\(fileName)</p></body></html>"
            webView.loadHTMLString(html, baseURL: nil)
        }
        
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
