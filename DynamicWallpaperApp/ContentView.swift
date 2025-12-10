import SwiftUI
import AVKit
import Quartz
import AppKit
import Combine
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject var manager = WallpaperManager()
    @State private var showFilePicker = false
    
    var body: some View {
        VStack {
            HStack {
                Button("Add Image/Video") { showFilePicker = true }
                Button("Apply to All Screens") {
                    if let item = manager.currentPreview { manager.applyWallpaper(item) }
                }
                Button("Apply Selected Wallpaper") {
                    if let selected = manager.currentPreview {
                        manager.applyWallpaper(selected)
                    }
                }
                Button("Export as Dynamic HEIC") {
                    Task {
                        if let url = await manager.exportCurrentWallpaper() {
                            print("Saved at:", url.path)
                        } else {
                            print("Saved at: Error")
                        }
                    }
                }
                Button("Start Auto Switch") { manager.startAutoSwitch(interval: 60) }
                Button("Stop Auto Switch") { manager.stopAutoSwitch() }
            }
            .padding()
            
            List {
                ForEach(manager.wallpapers) { item in
                    HStack {
                        Text(item.url.lastPathComponent)
                        Spacer()
                        Picker("Layout", selection: Binding(
                            get: { item.layout },
                            set: { newValue in
                                if let index = manager.wallpapers.firstIndex(where: {$0.id == item.id}) {
                                    manager.wallpapers[index].layout = newValue
                                }
                            })) { ForEach(ImageLayout.allCases) { Text($0.rawValue).tag($0) } }
                        Toggle("Audio", isOn: Binding(
                            get: { item.audioEnabled },
                            set: { newValue in
                                if let index = manager.wallpapers.firstIndex(where: {$0.id == item.id}) {
                                    manager.wallpapers[index].audioEnabled = newValue
                                }
                            }))
                            .frame(width: 60)
                    }
                    .onTapGesture { manager.currentPreview = item }
                }
            }
            .frame(minHeight: 300)
            
            if let preview = manager.currentPreview {
                VStack {
                    Text("Preview: \(preview.url.lastPathComponent)")
                    if preview.type == .video {
                        VideoPlayer(player: AVPlayer(url: preview.url))
                            .frame(height: 200)
                    } else if let nsImage = NSImage(contentsOf: preview.url) {
                        Image(nsImage: nsImage)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 200)
                    }
                }
            }
        }
        .fileImporter(isPresented: $showFilePicker, allowedContentTypes: [.movie, .image]) { result in
            switch result {
            case .success(let url): manager.addWallpaper(url: url)
            case .failure(let error): print(error)
            }
        }
    }
}
