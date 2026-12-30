import SwiftUI

/// Keeps decoded posters in memory, so cards never flash while swiping.
/// URLSession's cache keeps the files on disk.
final class ImageStore {
    static let shared = ImageStore()

    private let cache = NSCache<NSURL, UIImage>()
    private var loading: [URL: Task<UIImage?, Never>] = [:]

    init() {
        cache.countLimit = 120
    }

    func cached(_ url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func load(_ url: URL) async -> UIImage? {
        if let image = cached(url) { return image }
        if let task = loading[url] { return await task.value }
        let task = Task { () -> UIImage? in
            guard let (data, _) = try? await URLSession.shared.data(from: url) else { return nil }
            return await UIImage(data: data)?.byPreparingForDisplay()
        }
        loading[url] = task
        let image = await task.value
        loading[url] = nil
        if let image { cache.setObject(image, forKey: url as NSURL) }
        return image
    }
}

/// Fills its frame with an image, or a placeholder until there is one.
struct RemoteImage: View {
    let url: URL?
    var alignment = Alignment.center
    @State private var loaded: (url: URL, image: UIImage)?
    @State private var failed: URL?

    private var image: UIImage? {
        guard let url else { return nil }
        return loaded?.url == url ? loaded?.image : ImageStore.shared.cached(url)
    }

    var body: some View {
        Color(.secondarySystemFill)
            .overlay(alignment: alignment) {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill().transition(.opacity)
                } else if url == nil || failed == url {
                    Image(systemName: "film").resizable().scaledToFit().frame(maxWidth: 36).padding(6)
                        .foregroundStyle(.tertiary)
                } else {
                    Color(.secondarySystemFill).skeleton()
                }
            }
            .clipped()
            .task(id: url) {
                guard let url, image == nil else { return }
                guard let new = await ImageStore.shared.load(url) else {
                    if !Task.isCancelled { failed = url }
                    return
                }
                withAnimation(.easeOut(duration: 0.25)) { loaded = (url, new) }
            }
            .accessibilityHidden(true)
    }
}
