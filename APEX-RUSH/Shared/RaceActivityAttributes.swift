import ActivityKit
import Foundation

struct RaceActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var speed: Int
        var position: Int
        var lap: Int
        var nitro: Int
        var status: String
    }
    var raceName: String
}
