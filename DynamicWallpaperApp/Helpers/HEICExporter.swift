import AVKit
import AppKit
import Quartz

struct HEICExporter {

    static func exportDynamicWallpaper(item: WallpaperItem) async -> URL? {
        let downloadsFolder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first!
        let heicFolder = downloadsFolder.appendingPathComponent("HEICWallpaper", isDirectory: true)

        if !FileManager.default.fileExists(atPath: heicFolder.path) {
            try? FileManager.default.createDirectory(at: heicFolder, withIntermediateDirectories: true)
        }

        let outputURL = heicFolder.appendingPathComponent("DynamicWallpaper_\(UUID().uuidString).heic")

        // Image case
        if item.type == .image, let image = NSImage(contentsOf: item.url) {
            do {
                try image.tiffRepresentation?.write(to: outputURL)
                print("Saved at: \(outputURL.path)")
                return outputURL
            } catch {
                print("Image write error:", error)
                return nil
            }
        }

        // Video case
        let asset = AVURLAsset(url: item.url)

        do {
            let duration = try await asset.load(.duration)
            let totalSeconds = CMTimeGetSeconds(duration)
            let loopInterval = max(item.loopInterval, 1.0)
            let times = stride(from: 0.0, to: totalSeconds, by: loopInterval).map {
                CMTime(seconds: $0, preferredTimescale: 600)
            }

            guard let destination = CGImageDestinationCreateWithURL(outputURL as CFURL, AVFileType.heic as CFString, times.count, nil) else {
                print("Failed to create HEIC destination")
                return nil
            }

            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 1920, height: 1080)

            for time in times {
                let cgImage = try await generator.generateCGImage(for: time)
                CGImageDestinationAddImage(destination, cgImage, nil)
            }

            if !CGImageDestinationFinalize(destination) {
                print("Failed to finalize HEIC destination")
                return nil
            }

            print("Saved at: \(outputURL.path)")
            return outputURL

        } catch {
            print("Failed to export video HEIC:", error)
            return nil
        }
    }
}

extension AVAssetImageGenerator {
    // Async wrapper for generateCGImage
    func generateCGImage(for time: CMTime) async throws -> CGImage {
        try await withCheckedThrowingContinuation { continuation in
            self.generateCGImagesAsynchronously(forTimes: [NSValue(time: time)]) { requestedTime, cgImage, actualTime, result, error in
                if let cgImage = cgImage {
                    continuation.resume(returning: cgImage)
                } else if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(throwing: NSError(domain: "HEICExporter", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unknown error generating frame"]))
                }
            }
        }
    }
}
