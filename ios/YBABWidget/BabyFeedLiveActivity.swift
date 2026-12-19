import ActivityKit
import SwiftUI
import WidgetKit

struct BabyFeedLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BabyFeedActivityAttributes.self) { context in
            LockScreenBanner(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.state.babyName).font(.headline).foregroundStyle(YBABTheme.ivory)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    timerText(context.state).font(.title3.monospacedDigit()).foregroundStyle(YBABTheme.lavender)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(subtitle(context.state)).font(.caption).foregroundStyle(YBABTheme.mist)
                }
            } compactLeading: {
                Image(systemName: context.state.isActiveFeed ? "timer" : "drop.fill")
                    .foregroundStyle(YBABTheme.lavender)
            } compactTrailing: {
                timerText(context.state).font(.caption.monospacedDigit()).foregroundStyle(YBABTheme.ivory)
            } minimal: {
                Image(systemName: "drop.fill").foregroundStyle(YBABTheme.lavender)
            }
        }
    }
}

private struct LockScreenBanner: View {
    let context: ActivityViewContext<BabyFeedActivityAttributes>

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(context.state.isActiveFeed ? "Feeding \(context.state.babyName)" : "Since last feed")
                    .font(.caption)
                    .foregroundStyle(YBABTheme.mist)
                timerText(context.state)
                    .font(.title.monospacedDigit().weight(.bold))
                    .foregroundStyle(YBABTheme.ivory)
                Text(subtitle(context.state))
                    .font(.caption)
                    .foregroundStyle(YBABTheme.lavender)
            }
            Spacer()
            Image(systemName: "moon.stars.fill").foregroundStyle(YBABTheme.honey)
        }
        .padding()
        .liquidGlassCard(radius: 20)
        .activityBackgroundTint(YBABTheme.night.opacity(0.55))
        .activitySystemActionForegroundColor(YBABTheme.ivory)
    }
}

@ViewBuilder
private func timerText(_ state: BabyFeedActivityAttributes.ContentState) -> some View {
    if state.isActiveFeed, let start = state.activeFeedStartedAt {
        Text(start, style: .timer)
    } else if let last = state.lastFeedDate {
        Text(last, style: .timer)
    } else {
        Text("—")
    }
}

private func subtitle(_ state: BabyFeedActivityAttributes.ContentState) -> String {
    if state.isActiveFeed { return state.activeFeedLabel }
    return "\(state.lastFeedType) · \(state.lastFeedDetail)"
}
