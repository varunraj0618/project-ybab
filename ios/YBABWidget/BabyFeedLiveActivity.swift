import ActivityKit
import AppIntents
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
                    timerText(context.state).font(.title3.monospacedDigit()).foregroundStyle(context.state.isActiveSleep ? YBABTheme.sleep : YBABTheme.lavender)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(subtitle(context.state)).font(.caption).foregroundStyle(YBABTheme.mist)
                        if !context.state.confirmationText.isEmpty {
                            Text(context.state.confirmationText)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(YBABTheme.mint)
                        }
                        LiveActivityActionRow(state: context.state)
                    }
                }
            } compactLeading: {
                Image(systemName: context.state.isActiveSleep ? "moon.zzz.fill" : (context.state.isActiveFeed ? "timer" : "drop.fill"))
                    .foregroundStyle(context.state.isActiveSleep ? YBABTheme.sleep : YBABTheme.lavender)
            } compactTrailing: {
                timerText(context.state).font(.caption.monospacedDigit()).foregroundStyle(YBABTheme.ivory)
            } minimal: {
                Image(systemName: context.state.isActiveSleep ? "moon.zzz.fill" : "drop.fill")
                    .foregroundStyle(context.state.isActiveSleep ? YBABTheme.sleep : YBABTheme.lavender)
            }
        }
    }
}

private struct LockScreenBanner: View {
    let context: ActivityViewContext<BabyFeedActivityAttributes>

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(context.state.isActiveSleep ? "Sleeping \(context.state.babyName)" : (context.state.isActiveFeed ? "Feeding \(context.state.babyName)" : "Since last feed"))
                        .font(.caption)
                        .foregroundStyle(YBABTheme.mist)
                    timerText(context.state)
                        .font(.title.monospacedDigit().weight(.bold))
                        .foregroundStyle(YBABTheme.ivory)
                    Text(subtitle(context.state))
                        .font(.caption)
                        .foregroundStyle(YBABTheme.lavender)
                    if !context.state.confirmationText.isEmpty {
                        Text(context.state.confirmationText)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(YBABTheme.mint)
                    }
                }
                Spacer()
                Image(systemName: context.state.isActiveSleep ? "moon.zzz.fill" : "moon.stars.fill")
                    .foregroundStyle(context.state.isActiveSleep ? YBABTheme.sleep : YBABTheme.honey)
            }
            LiveActivityActionRow(state: context.state)
        }
        .padding()
        .liquidGlassCard(radius: 20)
        .activityBackgroundTint(YBABTheme.night.opacity(0.55))
        .activitySystemActionForegroundColor(YBABTheme.ivory)
    }
}

private struct LiveActivityActionRow: View {
    let state: BabyFeedActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ForEach(Array(state.presetAmountsMl.enumerated()), id: \.offset) { _, amount in
                    Button(intent: LogPresetFeedIntent(amountMl: amount)) {
                        Text("+\(TrackerMath.compactQuantity(amount, unit: state.unit))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(YBABTheme.ivory)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .liquidGlassPill(tint: YBABTheme.bottle)
                }
            }
            HStack(spacing: 6) {
                Button(intent: ToggleBottleMilkIntent()) {
                    Text(state.milkKind.shortLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(YBABTheme.ivory)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .liquidGlassPill(tint: YBABTheme.lavender)

                Button(intent: ToggleNursingIntent()) {
                    Text(state.isActiveFeed ? "Stop feed" : "Nurse")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(YBABTheme.ivory)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .liquidGlassPill(tint: YBABTheme.mint)

                if state.isActiveSleep {
                    Button(intent: EndSleepLiveIntent()) {
                        Text("End sleep")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(YBABTheme.ivory)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .liquidGlassPill(tint: YBABTheme.sleep)
                } else {
                    Button(intent: StartSleepLiveIntent()) {
                        Text("Start nap")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(YBABTheme.ivory)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .liquidGlassPill(tint: YBABTheme.sleep)
                }
            }
        }
    }
}

@ViewBuilder
private func timerText(_ state: BabyFeedActivityAttributes.ContentState) -> some View {
    if state.isActiveSleep, let start = state.activeSleepStartedAt {
        Text(start, style: .timer)
    } else if state.isActiveFeed, let start = state.activeFeedStartedAt {
        Text(start, style: .timer)
    } else if let last = state.lastFeedDate {
        Text(last, style: .timer)
    } else {
        Text("—")
    }
}

private func subtitle(_ state: BabyFeedActivityAttributes.ContentState) -> String {
    if state.isActiveSleep { return state.activeSleepLabel.isEmpty ? "Sleep" : state.activeSleepLabel }
    if state.isActiveFeed { return state.activeFeedLabel }
    return "\(state.lastFeedType) · \(state.lastFeedDetail)"
}
