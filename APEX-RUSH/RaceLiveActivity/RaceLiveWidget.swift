import ActivityKit
import SwiftUI
import WidgetKit

struct RaceLiveWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RaceActivityAttributes.self) { context in
            HStack(spacing: 12) {
                Image(systemName: "flag.checkered").font(.title2).foregroundStyle(.cyan)
                VStack(alignment: .leading, spacing: 3) {
                    Text("APEX RUSH").font(.system(size: 11, weight: .black, design: .rounded))
                    Text(context.state.status).font(.system(size: 9, weight: .bold)).foregroundStyle(.white.opacity(0.6))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("P\(context.state.position)").font(.system(size: 16, weight: .black, design: .rounded))
                    Text("\(context.state.speed) KM/H · V\(context.state.lap)/3").font(.system(size: 9, weight: .bold, design: .rounded)).foregroundStyle(.cyan)
                }
            }
            .padding(14)
            .activityBackgroundTint(Color(red: 0.025, green: 0.04, blue: 0.075))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 3) {
                        Image(systemName: "flag.checkered").foregroundStyle(.cyan)
                        Text("APEX RUSH").font(.system(size: 9, weight: .black, design: .rounded))
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("P\(context.state.position)/8").font(.system(size: 15, weight: .black, design: .rounded))
                        Text("\(context.state.speed) KM/H").font(.system(size: 10, weight: .bold)).foregroundStyle(.cyan)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text("VUELTA \(context.state.lap)/3")
                        Spacer()
                        Text("NITRO \(context.state.nitro)%")
                    }.font(.system(size: 9, weight: .black, design: .rounded)).foregroundStyle(.white.opacity(0.75))
                }
            } compactLeading: {
                Image(systemName: "flag.checkered").foregroundStyle(.cyan)
            } compactTrailing: {
                Text("P\(context.state.position)").font(.system(size: 11, weight: .black, design: .rounded))
            } minimal: {
                Image(systemName: "flag.checkered").foregroundStyle(.cyan)
            }
            .keylineTint(.cyan)
        }
    }
}

@main
struct RaceLiveWidgetBundle: WidgetBundle {
    var body: some Widget { RaceLiveWidget() }
}
