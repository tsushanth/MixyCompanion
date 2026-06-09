//
//  MixyWidgetBundle.swift
//  MixyCompanionLiveActivity
//
//  - RecentMashWidget    : home/lock screen widget with the last finished mash
//  - MashLiveActivity    : ActivityKit for rendering progress + ready state
//

import WidgetKit
import SwiftUI
import ActivityKit

@main
struct MixyWidgetBundle: WidgetBundle {
    var body: some Widget {
        RecentMashWidget()
        MashLiveActivity()
    }
}

// MARK: - Recent Mash Widget

struct RecentMashEntry: TimelineEntry {
    let date: Date
    let hostTitle: String
    let hostArtist: String
    let partnerTitle: String
    let modeLabel: String
    let renderedMinAgo: Int

    static let preview = RecentMashEntry(
        date: Date(),
        hostTitle: "Solar Run", hostArtist: "K1NETIC",
        partnerTitle: "Tape Hiss",
        modeLabel: "Crossfade",
        renderedMinAgo: 9
    )
}

struct RecentMashProvider: TimelineProvider {
    func placeholder(in context: Context) -> RecentMashEntry { .preview }
    func getSnapshot(in context: Context, completion: @escaping (RecentMashEntry) -> Void) {
        completion(.preview)
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<RecentMashEntry>) -> Void) {
        completion(Timeline(entries: [.preview], policy: .after(Date().addingTimeInterval(900))))
    }
}

struct RecentMashWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RecentMashWidget", provider: RecentMashProvider()) { entry in
            RecentMashView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(
                        colors: [.pink, .purple, .indigo],
                        startPoint: .topLeading, endPoint: .bottomTrailing)
                }
        }
        .configurationDisplayName("Recent mash")
        .description("Your most recent rendered mashup, ready to play.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

struct RecentMashView: View {
    @Environment(\.widgetFamily) private var family
    let entry: RecentMashEntry

    var body: some View {
        switch family {
        case .systemMedium:         medium
        case .accessoryRectangular: rectangular
        default:                    small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "waveform")
                .foregroundStyle(.white)
                .symbolEffect(.variableColor.iterative, isActive: true)
            Text(entry.modeLabel.uppercased())
                .font(.caption2.weight(.heavy))
                .tracking(1.5)
                .foregroundStyle(.white.opacity(0.7))
            Text(entry.hostTitle)
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(1)
            Text("× \(entry.partnerTitle)")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.8))
                .lineLimit(1)
            Spacer(minLength: 0)
            Text("\(entry.renderedMinAgo) min ago")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.white.opacity(0.65))
        }
    }

    private var medium: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(Color.white.opacity(0.18)).frame(width: 64, height: 64)
                Image(systemName: "waveform.path")
                    .font(.title)
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.modeLabel.uppercased())
                    .font(.caption.weight(.heavy))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.7))
                Text(entry.hostTitle)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("× \(entry.partnerTitle)")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                Text("\(entry.renderedMinAgo) min ago")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.6))
            }
            Spacer(minLength: 0)
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(entry.hostTitle) × \(entry.partnerTitle)")
                .font(.headline).lineLimit(1)
            Text("\(entry.modeLabel) · \(entry.renderedMinAgo) min ago")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Mash Live Activity

struct MashLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: MashAttributes.self) { context in
            lockScreen(context.state)
                .padding()
                .activityBackgroundTint(Color.black.opacity(0.55))
                .activitySystemActionForegroundColor(.pink)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.phase == .ready ? "checkmark.circle.fill" : "waveform.path")
                        .foregroundStyle(context.state.phase == .ready ? .green : .pink)
                        .symbolEffect(.variableColor.iterative, isActive: context.state.phase == .rendering)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.compatibilityPct)%")
                        .font(.caption.monospacedDigit().bold())
                        .foregroundStyle(.pink)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.phase == .ready ? "Mash ready" : "Rendering mash…")
                        .font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    bottomRow(context.state)
                }
            } compactLeading: {
                Image(systemName: "waveform.path")
                    .foregroundStyle(.pink)
            } compactTrailing: {
                Text(context.state.phase == .ready ? "✓" : "\(Int(context.state.progress * 100))%")
                    .font(.caption2.monospacedDigit().bold())
                    .foregroundStyle(.pink)
            } minimal: {
                Image(systemName: "waveform.path").foregroundStyle(.pink)
            }
        }
    }

    private func lockScreen(_ s: MashAttributes.ContentState) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: s.phase == .ready ? "checkmark.circle.fill" : "waveform.path")
                    .foregroundStyle(s.phase == .ready ? .green : .pink)
                    .symbolEffect(.variableColor.iterative, isActive: s.phase == .rendering)
                Text(s.phase == .ready ? "Mash ready" : "Rendering mash…")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text("\(s.compatibilityPct)% match")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.pink)
            }
            HStack(spacing: 6) {
                Text("\(s.hostTitle)")
                    .font(.subheadline.weight(.semibold))
                Text("×")
                    .foregroundStyle(.secondary)
                Text("\(s.partnerTitle)")
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(.white)
            .lineLimit(1)
            Text("\(s.mode.capitalized) · \(s.hostArtist) × \(s.partnerArtist)")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
            if s.phase == .rendering {
                ProgressView(value: s.progress).tint(.pink)
            }
        }
    }

    private func bottomRow(_ s: MashAttributes.ContentState) -> some View {
        HStack {
            Text("\(s.hostTitle) × \(s.partnerTitle)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            Text(s.mode.capitalized)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.pink)
        }
    }
}
