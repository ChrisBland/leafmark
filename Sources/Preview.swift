import AppKit
import WebKit
import UniformTypeIdentifiers

final class Preview: NSObject, WKNavigationDelegate, WKScriptMessageHandler, WKURLSchemeHandler {
    private var document: MarkdownFile
    private var ready = false
    private var generation = 0
    var onOutline: (([[String: Any]]) -> Void)?
    private let openMarkdown: (URL) -> Void
    private let entry = Bundle.main.url(forResource: "reader", withExtension: "html")!
    // The web view retains its handlers. The window owns the web view.
    private weak var webView: WKWebView?

    init(_ document: MarkdownFile, open: @escaping (URL) -> Void) {
        self.document = document
        self.openMarkdown = open
    }

    func makeView() -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.setURLSchemeHandler(self, forURLScheme: "leafmark-image")
        config.userContentController.add(self, name: "openLink")
        let view = WKWebView(frame: .zero, configuration: config)
        webView = view
        view.navigationDelegate = self
        view.allowsLinkPreview = false
        view.underPageBackgroundColor = .textBackgroundColor
        view.loadFileURL(entry, allowingReadAccessTo: entry.deletingLastPathComponent())
        return view
    }

    func webView(_ view: WKWebView, didFinish navigation: WKNavigation!) {
        ready = true
        update(document)
    }

    func update(_ file: MarkdownFile) {
        document = file
        generation += 1
        let request = generation
        guard let webView else { return }
        if !ready {
            if !webView.isLoading { webView.loadFileURL(entry, allowingReadAccessTo: entry.deletingLastPathComponent()) }
            return
        }
        webView.callAsyncJavaScript("return await renderDocument(markdown)", arguments: ["markdown": file.text],
                                    in: nil, in: .page) { [weak self] result in
            guard let self, request == self.generation, self.webView?.window != nil else { return }
            switch result {
            case .success(let value): self.onOutline?(value as? [[String: Any]] ?? [])
            case .failure(let error): self.showError(error)
            }
        }
    }

    func jump(to id: String) {
        webView?.callAsyncJavaScript("document.getElementById(id)?.scrollIntoView()", arguments: ["id": id],
                                     in: nil, in: .page, completionHandler: nil)
    }

    private func showError(_ error: Error) {
        guard let window = webView?.window else { return }
        let alert = NSAlert(error: error)
        alert.informativeText += "\nYou can still read this file in Raw."
        alert.beginSheetModal(for: window)
    }

    func webView(_ view: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { showError(error) }
    }

    func webViewWebContentProcessDidTerminate(_ view: WKWebView) {
        ready = false
        showError(ReaderError("The preview process stopped. Reload the file to try again."))
    }

    func webView(_ view: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(action.request.url == entry && action.targetFrame?.isMainFrame == true ? .allow : .cancel)
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, message.webView?.window != nil,
              let href = message.body as? String, !href.hasPrefix("//"),
              let link = URL(string: href, relativeTo: document.url)?.absoluteURL else { return }
        switch link.scheme?.lowercased() {
        case "https", "http", "mailto": NSWorkspace.shared.open(link)
        case "file" where URL(string: href)?.scheme == nil:
            if ReaderApp.extensions.contains(link.pathExtension.lowercased()) {
                openMarkdown(URL(fileURLWithPath: link.path))
            }
        default: break
        }
    }

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        do {
            guard let request = task.request.url, request.host == "document",
                  let relative = URLComponents(url: request, resolvingAgainstBaseURL: false)?.queryItems?.first?.value,
                  let ref = URL(string: relative), ref.scheme == nil, ref.host == nil, !ref.path.hasPrefix("/") else {
                throw URLError(.badURL)
            }
            let folder = document.url.deletingLastPathComponent().resolvingSymlinksInPath()
            let file = folder.appendingPathComponent(ref.path).standardizedFileURL.resolvingSymlinksInPath()
            guard file.pathComponents.starts(with: folder.pathComponents),
                  let type = UTType(filenameExtension: file.pathExtension), type.conforms(to: .image),
                  let mime = type.preferredMIMEType, try file.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true
            else { throw URLError(.noPermissionsToReadFile) }
            let data = try Data(contentsOf: file, options: .mappedIfSafe)
            task.didReceive(URLResponse(url: request, mimeType: mime, expectedContentLength: data.count, textEncodingName: nil))
            task.didReceive(data)
            task.didFinish()
        } catch { task.didFailWithError(error) }
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
