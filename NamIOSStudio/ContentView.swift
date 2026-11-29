import SwiftUI
import WebKit
import UniformTypeIdentifiers

struct ContentView: View {
    var body: some View {
        WebViewContainer()
            .edgesIgnoringSafeArea(.all)
            .background(Color(red: 5/255, green: 5/255, blue: 7/255))
    }
}

struct WebViewContainer: UIViewRepresentable {
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: "fileDownloader")
        
        // Inject JS hook to intercept blob/data URL downloads and pass them to native iOS Share Sheet / Files
        let downloadHookJS = """
        (function() {
            const origClick = HTMLAnchorElement.prototype.click;
            HTMLAnchorElement.prototype.click = function() {
                if (this.hasAttribute('download') && this.href && this.href.startsWith('blob:')) {
                    const fileName = this.getAttribute('download') || 'modified_bundle';
                    fetch(this.href)
                        .then(res => res.blob())
                        .then(blob => {
                            const reader = new FileReader();
                            reader.onloadend = function() {
                                const base64data = reader.result.split(',')[1];
                                window.webkit.messageHandlers.fileDownloader.postMessage({
                                    filename: fileName,
                                    data: base64data
                                });
                            };
                            reader.readAsDataURL(blob);
                        });
                    return;
                }
                return origClick.apply(this, arguments);
            };
        })();
        """
        let script = WKUserScript(source: downloadHookJS, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        contentController.addUserScript(script)
        config.userContentController = contentController

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 5/255, green: 5/255, blue: 7/255, alpha: 1.0)
        webView.scrollView.backgroundColor = UIColor(red: 5/255, green: 5/255, blue: 7/255, alpha: 1.0)
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = true

        if let htmlURL = Bundle.main.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(htmlURL, allowingReadAccessTo: htmlURL.deletingLastPathComponent())
        }

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "fileDownloader",
                  let body = message.body as? [String: Any],
                  let filename = body["filename"] as? String,
                  let base64String = body["data"] as? String,
                  let data = Data(base64Encoded: base64String) else {
                return
            }

            let tempDir = FileManager.default.temporaryDirectory
            let fileURL = tempDir.appendingPathComponent(filename)
            do {
                try data.write(to: fileURL, options: .atomic)
                DispatchQueue.main.async {
                    self.presentShareSheet(for: fileURL)
                }
            } catch {
                print("Error saving file: \(error)")
            }
        }

        private func presentShareSheet(for url: URL) {
            guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let rootVC = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
                return
            }

            let activityVC = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            if let popover = activityVC.popoverPresentationController {
                popover.sourceView = rootVC.view
                popover.sourceRect = CGRect(x: rootVC.view.bounds.midX, y: rootVC.view.bounds.midY, width: 0, height: 0)
                popover.permittedArrowDirections = []
            }
            rootVC.present(activityVC, animated: true)
        }
    }
}
