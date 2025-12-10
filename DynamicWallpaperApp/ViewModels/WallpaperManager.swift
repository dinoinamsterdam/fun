import SwiftUI
import AVKit
import Quartz
import AppKit
import Combine
import UniformTypeIdentifiers

class WallpaperManager: ObservableObject {
    @Published var wallpapers: [WallpaperItem] = []
    @Published var currentPreview: WallpaperItem?
    
    private var timerCancellable: AnyCancellable?
    
    func addWallpaper(url: URL) {
        let type: WallpaperType = ["mov","mp4"].contains(url.pathExtension.lowercased()) ? .video : .image
        let item = WallpaperItem(url: url, type: type)
        wallpapers.append(item)
    }
    
    func applyWallpaper(_ item: WallpaperItem) {
        Task {
            var wallpaperURL: URL?
            
            //try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: wallpaperOptions(item: item))

            if item.type == .video {
                // Export video to HEIC asynchronously
                wallpaperURL = await HEICExporter.exportDynamicWallpaper(item: item)
            } else if item.type == .image {
                wallpaperURL = item.url
            }

            guard let url = wallpaperURL else {
                print("Failed to get wallpaper URL")
                return
            }

            for screen in NSScreen.screens {
                do {
                    try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: wallpaperOptions(item: item))
                } catch {
                    print("Failed to set wallpaper:", error)
                }
            }
        }
    }
    
    func wallpaperOptions(item: WallpaperItem) -> [NSWorkspace.DesktopImageOptionKey: Any] {
        switch item.layout {
        case .center: return [.imageScaling:NSImageScaling.scaleNone.rawValue, .allowClipping:false]
        case .stretch: return [.imageScaling:NSImageScaling.scaleAxesIndependently.rawValue, .allowClipping:false]
        case .fit: return [.imageScaling:NSImageScaling.scaleProportionallyUpOrDown.rawValue, .allowClipping:false]
        case .tile: return [.imageScaling:NSImageScaling.scaleNone.rawValue, .allowClipping:true]
        case .floating: return [.imageScaling:NSImageScaling.scaleNone.rawValue, .allowClipping:false]
        }
    }
    
    // Example method to export wallpaper
    func exportCurrentWallpaper() async -> URL? {
        guard let item = currentPreview else { return nil }
        return await HEICExporter.exportDynamicWallpaper(item: item)
    }

    
    func startAutoSwitch(interval: TimeInterval = 60, fade: Bool = true) {
        var index = 0
        timerCancellable = Timer.publish(every: interval, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in
                guard let self = self, !self.wallpapers.isEmpty else { return }
                let item = self.wallpapers[index % self.wallpapers.count]
                if fade {
                    NSAnimationContext.runAnimationGroup { context in
                        context.duration = 1.0
                        self.applyWallpaper(item)
                    }
                } else {
                    self.applyWallpaper(item)
                }
                index += 1
            }
    }
    
    func stopAutoSwitch() { timerCancellable?.cancel() }
}

