import SwiftUI
import UIKit

@MainActor
final class MemoriesStore: ObservableObject {
    @Published private(set) var folders: [MemoryFolder] = []
    @Published private(set) var memories: [Memory] = []

    private let fileManager = FileManager.default
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private var documentsURL: URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private var mediaURL: URL { documentsURL.appendingPathComponent("InstantesMedia", isDirectory: true) }
    private var dataURL: URL { documentsURL.appendingPathComponent("instantes-library.json") }

    init() {
        try? fileManager.createDirectory(at: mediaURL, withIntermediateDirectories: true)
        load()
        if folders.isEmpty {
            folders = [
                MemoryFolder(id: UUID(), name: "Personas", symbol: "person.2.fill", tintName: "coral"),
                MemoryFolder(id: UUID(), name: "Paisajes", symbol: "mountain.2.fill", tintName: "green"),
                MemoryFolder(id: UUID(), name: "Viajes", symbol: "airplane", tintName: "blue"),
                MemoryFolder(id: UUID(), name: "Momentos", symbol: "sparkles", tintName: "gold")
            ]
            persist()
        }
    }

    func createFolder(name: String, symbol: String, tintName: String) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        folders.append(MemoryFolder(id: UUID(), name: cleanName, symbol: symbol, tintName: tintName))
        persist()
    }

    func addMemory(image: UIImage, caption: String, place: String, folderID: UUID) {
        let fileName = UUID().uuidString + ".jpg"
        let fileURL = mediaURL.appendingPathComponent(fileName)
        let optimized = optimizedImage(image)
        guard let data = optimized.jpegData(compressionQuality: 0.88) else { return }
        do {
            try data.write(to: fileURL, options: .atomic)
            let memory = Memory(
                id: UUID(),
                folderID: folderID,
                imageFilename: fileName,
                caption: caption.trimmingCharacters(in: .whitespacesAndNewlines),
                place: place.trimmingCharacters(in: .whitespacesAndNewlines),
                date: Date(),
                isFavorite: false
            )
            memories.insert(memory, at: 0)
            persist()
        } catch {
            try? fileManager.removeItem(at: fileURL)
        }
    }

    func updateMemory(_ updated: Memory) {
        guard let index = memories.firstIndex(where: { $0.id == updated.id }) else { return }
        memories[index] = updated
        persist()
    }

    func toggleFavorite(_ memory: Memory) {
        var changed = memory
        changed.isFavorite.toggle()
        updateMemory(changed)
    }

    func deleteMemory(_ memory: Memory) {
        memories.removeAll { $0.id == memory.id }
        try? fileManager.removeItem(at: mediaURL.appendingPathComponent(memory.imageFilename))
        persist()
    }

    func deleteFolder(_ folder: MemoryFolder) {
        let items = memories.filter { $0.folderID == folder.id }
        for item in items {
            try? fileManager.removeItem(at: mediaURL.appendingPathComponent(item.imageFilename))
        }
        memories.removeAll { $0.folderID == folder.id }
        folders.removeAll { $0.id == folder.id }
        persist()
    }

    func memories(in folderID: UUID) -> [Memory] {
        memories.filter { $0.folderID == folderID }.sorted { $0.date > $1.date }
    }

    var favorites: [Memory] {
        memories.filter { $0.isFavorite }.sorted { $0.date > $1.date }
    }

    var recent: [Memory] {
        Array(memories.sorted { $0.date > $1.date }.prefix(8))
    }

    func image(for memory: Memory) -> UIImage? {
        let url = mediaURL.appendingPathComponent(memory.imageFilename)
        return UIImage(contentsOfFile: url.path)
    }

    func folder(with id: UUID) -> MemoryFolder? {
        folders.first { $0.id == id }
    }

    private func load() {
        guard let data = try? Data(contentsOf: dataURL) else { return }
        do {
            let library = try decoder.decode(LibraryData.self, from: data)
            folders = library.folders
            memories = library.memories
        } catch {
            folders = []
            memories = []
        }
    }

    private func persist() {
        do {
            let library = LibraryData(folders: folders, memories: memories)
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(library)
            try data.write(to: dataURL, options: .atomic)
        } catch {
            // The original photos remain untouched if the metadata file cannot be written.
        }
    }

    private func optimizedImage(_ image: UIImage) -> UIImage {
        let maxDimension: CGFloat = 2400
        let longestSide = max(image.size.width, image.size.height)
        guard longestSide > maxDimension else { return image }
        let factor = maxDimension / longestSide
        let targetSize = CGSize(width: image.size.width * factor, height: image.size.height * factor)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: targetSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }

    private struct LibraryData: Codable {
        var folders: [MemoryFolder]
        var memories: [Memory]
    }
}
