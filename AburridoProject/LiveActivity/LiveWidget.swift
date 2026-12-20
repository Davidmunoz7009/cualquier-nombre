import ActivityKit
import SwiftUI
import WidgetKit

struct AburridoLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GameActivityAttributes.self) { context in
            HStack(spacing:12) {
                Image(systemName:"sparkles").font(.title2).foregroundStyle(.cyan)
                VStack(alignment:.leading,spacing:3) {
                    Text("ABURRIDO??").font(.system(size:12,weight:.black,design:.rounded))
                    Text(context.state.combo > 1 ? "COMBO ×\(context.state.combo) · \(context.state.lines) LÍNEAS" : "SIGUE ROMPIENDO RÉCORDS")
                        .font(.system(size:9,weight:.bold,design:.rounded)).foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                VStack(alignment:.trailing,spacing:4) {
                    Label(context.state.score.formatted(),systemImage:"bolt.fill")
                    Label(context.state.coins.formatted(),systemImage:"circle.grid.3x3.fill").foregroundStyle(.yellow)
                }.font(.system(size:12,weight:.black,design:.rounded).monospacedDigit())
            }.padding(14).activityBackgroundTint(Color(red:0.035,green:0.04,blue:0.09)).activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment:.leading) {
                        Image(systemName:"sparkles").foregroundStyle(.cyan)
                        Text("ABURRIDO??").font(.system(size:9,weight:.black,design:.rounded))
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment:.trailing,spacing:5) {
                        Label(context.state.score.formatted(),systemImage:"bolt.fill")
                        Label(context.state.coins.formatted(),systemImage:"circle.grid.3x3.fill").foregroundStyle(.yellow)
                    }.font(.system(size:13,weight:.black,design:.rounded).monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(context.state.combo > 1 ? "COMBO ×\(context.state.combo)" : "SIGUE JUGANDO").foregroundStyle(.cyan)
                        Spacer()
                        Text("\(context.state.helpers) AYUDAS DISPONIBLES").foregroundStyle(.white.opacity(0.55))
                    }.font(.system(size:9,weight:.black,design:.rounded))
                }
            } compactLeading: {
                Image(systemName:"sparkles").foregroundStyle(.cyan)
            } compactTrailing: {
                Text("\(context.state.coins)").font(.system(size:11,weight:.black,design:.rounded)).foregroundStyle(.yellow)
            } minimal: {
                Image(systemName:"sparkles").foregroundStyle(.cyan)
            }
            .widgetURL(URL(string:"aburrido://game"))
            .keylineTint(.cyan)
        }
    }
}

@main
struct AburridoWidgetBundle: WidgetBundle {
    var body: some Widget { AburridoLiveWidget() }
}
