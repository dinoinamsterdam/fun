import Foundation
import SwiftUI
import AVKit
import Quartz
import AppKit
import Combine
import UniformTypeIdentifiers

enum WallpaperType {
    case image
    case video
}

enum ImageLayout: String, CaseIterable, Identifiable {
    case center, stretch, fit, tile, floating
    var id: String { self.rawValue }
}

struct WallpaperItem: Identifiable {
    let id = UUID()
    var url: URL
    var type: WallpaperType
    var layout: ImageLayout = .fit
    var audioEnabled: Bool = false
    var loopInterval: Double = 10
}

