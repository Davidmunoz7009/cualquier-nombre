import ActivityKit
import Foundation

struct GameActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var score: Int
        var coins: Int
        var combo: Int
        var lines: Int
        var helpers: Int
    }
    var gameName: String
}
