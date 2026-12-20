import Foundation
import UIKit

struct MemoryFolder: Identifiable, Codable, Hashable {
    var id: UUID
    var name: String
    var symbol: String
    var tintName: String
}

struct Memory: Identifiable, Codable, Hashable {
    var id: UUID
    var folderID: UUID
    var imageFilename: String
    var caption: String
    var place: String
    var date: Date
    var isFavorite: Bool
}

struct DraftPhoto: Identifiable {
    let id = UUID()
    let image: UIImage
}

extension MemoryFolder {
    var tint: ColorToken { ColorToken(name: tintName) }
}

struct ColorToken {
    let name: String
    var hex: UInt32 {
        switch name {
        case "coral": return 0xD97768
        case "violet": return 0x8976B5
        case "green": return 0x718B73
        case "blue": return 0x6E91AE
        case "gold": return 0xC19A5B
        default: return 0xB28A72
        }
    }
}
