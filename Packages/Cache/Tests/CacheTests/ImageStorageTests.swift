#if canImport(UIKit)
    import Cache
    import Testing
    import UIKit

    @Suite("ImageStorage")
    struct ImageStorageTests {
        private func makeImage() -> UIImage {
            UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
                UIColor.red.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
            }
        }

        @Test("Round-trips a stored image (same instance)")
        func roundTrip() {
            let storage = ImageStorage()
            let image = makeImage()

            storage.insert(image, forKey: "logo")

            #expect(storage.value(forKey: "logo") as? UIImage === image)
        }

        @Test("Ignores non-image values")
        func ignoresNonImage() {
            let storage = ImageStorage()

            storage.insert(42, forKey: "answer")

            #expect(storage.value(forKey: "answer") == nil)
            #expect(storage.isEmpty())
        }

        @Test("Starts empty and tracks emptiness")
        func emptiness() {
            let storage = ImageStorage()
            #expect(storage.isEmpty())

            storage.insert(makeImage(), forKey: "k")

            #expect(storage.isEmpty() == false)
        }

        @Test("removeValue drops one key")
        func removeValue() {
            let storage = ImageStorage()
            storage.insert(makeImage(), forKey: "a")
            storage.insert(makeImage(), forKey: "b")

            storage.removeValue(forKey: "a")

            #expect(storage.value(forKey: "a") == nil)
            #expect(storage.value(forKey: "b") != nil)
        }

        @Test("removeAll clears everything")
        func removeAll() {
            let storage = ImageStorage()
            storage.insert(makeImage(), forKey: "a")

            storage.removeAll()

            #expect(storage.isEmpty())
            #expect(storage.value(forKey: "a") == nil)
        }
    }
#endif
