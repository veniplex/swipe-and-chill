import Foundation
import Testing
import UIKit
@testable import SwipeAndChill

struct ImageStoreTests {
    @Test func loadsAndRemembersAnImage() async throws {
        let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).png")
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 20, height: 30)).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 20, height: 30))
        }
        try #require(picture.pngData()).write(to: file)

        let store = ImageStore()
        #expect(await store.load(file) != nil)
        #expect(store.cached(file) != nil)
    }
}
