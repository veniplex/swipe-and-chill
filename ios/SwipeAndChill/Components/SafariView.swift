import SafariServices
import SwiftUI

struct WebPage: Identifiable {
    let url: URL
    var id: URL { url }
}

/// A web page without leaving the app. Only for http and https.
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
