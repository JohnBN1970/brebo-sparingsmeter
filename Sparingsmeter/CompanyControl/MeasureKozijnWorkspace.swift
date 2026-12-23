import SwiftUI
import WebKit

struct MeasureKozijnWorkspace: View {
    @State private var loading = true
    @State private var failed = false
    @State private var reloadID = UUID()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Kozijnopname")
                        .font(.headline)

                    Text("CompanyControl")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button {
                    failed = false
                    loading = true
                    reloadID = UUID()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.title3)
                }
                .accessibilityLabel("Opnieuw laden")
            }
            .padding()

            Divider()

            if loading {
                ProgressView()
                    .padding(8)
            }

            if failed {
                VStack(spacing: 8) {
                    Image(systemName: "wifi.slash")
                        .font(.title2)

                    Text("CompanyControl niet bereikbaar")
                        .font(.headline)

                    Text("Controleer de verbinding. Lokaal opgeslagen invoer wordt niet automatisch verwijderd.")
                        .font(.caption)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }

            MeasureKozijnWebView(
                loading: $loading,
                failed: $failed
            )
            .id(reloadID)
        }
    }
}

struct MeasureKozijnWebView: UIViewRepresentable {
    @Binding var loading: Bool
    @Binding var failed: Bool

    static let allowedHost = "office-test.brebobv.nl"

    static let entryURL = URL(
        string: "https://office-test.brebobv.nl/office-test/gebouwen"
    )!

    static func permits(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "https",
              url.host?.lowercased() == allowedHost,
              url.user == nil,
              url.password == nil,
              url.port == nil || url.port == 443
        else {
            return false
        }

        return true
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()

        configuration.websiteDataStore = .default()
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        configuration.allowsInlineMediaPlayback = true

        let webView = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator

        webView.allowsBackForwardNavigationGestures = true

        webView.load(
            URLRequest(
                url: Self.entryURL,
                cachePolicy: .reloadIgnoringLocalCacheData,
                timeoutInterval: 30
            )
        )

        return webView
    }

    func updateUIView(
        _ webView: WKWebView,
        context: Context
    ) {
        context.coordinator.parent = self
    }

    final class Coordinator:
        NSObject,
        WKNavigationDelegate,
        WKUIDelegate {

        var parent: MeasureKozijnWebView

        init(_ parent: MeasureKozijnWebView) {
            self.parent = parent
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url,
                  MeasureKozijnWebView.permits(url)
            else {
                decisionHandler(.cancel)
                return
            }

            decisionHandler(.allow)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationResponse: WKNavigationResponse,
            decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
        ) {
            guard let url = navigationResponse.response.url,
                  MeasureKozijnWebView.permits(url)
            else {
                decisionHandler(.cancel)
                return
            }

            decisionHandler(.allow)
        }

        func webView(
            _ webView: WKWebView,
            didStartProvisionalNavigation navigation: WKNavigation!
        ) {
            DispatchQueue.main.async {
                self.parent.loading = true
                self.parent.failed = false
            }
        }

        func webView(
            _ webView: WKWebView,
            didFinish navigation: WKNavigation!
        ) {
            DispatchQueue.main.async {
                self.parent.loading = false
                self.parent.failed = false
            }
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation!,
            withError error: Error
        ) {
            reportFailure(error)
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation!,
            withError error: Error
        ) {
            reportFailure(error)
        }

        private func reportFailure(_ error: Error) {
            let nsError = error as NSError

            if nsError.domain == NSURLErrorDomain,
               nsError.code == NSURLErrorCancelled {
                return
            }

            DispatchQueue.main.async {
                self.parent.loading = false
                self.parent.failed = true
            }
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            guard navigationAction.targetFrame == nil,
                  let url = navigationAction.request.url,
                  MeasureKozijnWebView.permits(url)
            else {
                return nil
            }

            webView.load(navigationAction.request)

            return nil
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptAlertPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping () -> Void
        ) {
            guard let controller = presenter(webView) else {
                completionHandler()
                return
            }

            let alert = UIAlertController(
                title: "Measure",
                message: message,
                preferredStyle: .alert
            )

            alert.addAction(
                UIAlertAction(title: "OK", style: .default) { _ in
                    completionHandler()
                }
            )

            controller.present(alert, animated: true)
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptConfirmPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (Bool) -> Void
        ) {
            guard let controller = presenter(webView) else {
                completionHandler(false)
                return
            }

            let alert = UIAlertController(
                title: "Measure",
                message: message,
                preferredStyle: .alert
            )

            alert.addAction(
                UIAlertAction(title: "Annuleren", style: .cancel) { _ in
                    completionHandler(false)
                }
            )

            alert.addAction(
                UIAlertAction(title: "Doorgaan", style: .default) { _ in
                    completionHandler(true)
                }
            )

            controller.present(alert, animated: true)
        }

        private func presenter(
            _ webView: WKWebView
        ) -> UIViewController? {
            var controller = webView.window?.rootViewController

            while let presented = controller?.presentedViewController {
                controller = presented
            }

            return controller
        }
    }
}
