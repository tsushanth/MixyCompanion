//
//  RootView.swift
//  MixyCompanion
//
//  Single-screen layout: demo intro → identify hero (Shazam-driven) →
//  mash suggestions → active render → history. The hero block is the
//  "I just shazamed something" moment — the natural entry point to a
//  mash creation.
//

import SwiftUI

struct RootView: View {
    @Environment(MashEngine.self) private var engine
    @Environment(ShazamService.self) private var shazam

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                demoIntro
                identifyHero
                suggestionsList
                if let job = engine.activeJob {
                    activeRenderCard(job)
                }
                historyList
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(LinearGradient(
            colors: [Color(red: 0.07, green: 0.04, blue: 0.13),
                     Color(red: 0.13, green: 0.07, blue: 0.20)],
            startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }

    // MARK: - Demo intro

    private var demoIntro: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "info.circle.fill").foregroundStyle(.pink)
                Text("Demo: Mixy iOS-depth layer (Shazam + CarPlay + Live Activity)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            Text("Tap \"Identify\" to simulate Shazam picking up a song playing nearby. Pick a mash suggestion → a Live Activity tracks rendering progress on the lock screen. The widget surfaces your last finished mash. CarPlay scene queues recent mashes for hands-free in-car playback.")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(14)
        .background(Color.pink.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Identify hero

    private var identifyHero: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let song = engine.identifiedSong {
                identifiedCard(song)
            } else {
                idleHero
            }
        }
    }

    private var idleHero: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("LISTEN FOR A SONG")
                .font(.caption.weight(.heavy)).tracking(2)
                .foregroundStyle(.white.opacity(0.55))
            Text("Hear something good nearby?")
                .font(.title2.bold()).foregroundStyle(.white)
            Text("Mixy uses ShazamKit with your custom catalog. We surface mash partners ranked by BPM + key compatibility.")
                .font(.subheadline).foregroundStyle(.white.opacity(0.7))
            Button {
                shazam.start()
                shazam.simulateMatch(Song.demoIdentified)
                // Fold the identification into the engine after Shazam fires.
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 900_000_000)
                    if let s = shazam.lastMatch {
                        engine.didIdentify(s)
                    }
                }
            } label: {
                Label(shazam.isListening ? "Listening…" : "Identify (demo)",
                      systemImage: shazam.isListening ? "waveform" : "mic.fill")
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(LinearGradient(colors: [.pink, .purple],
                                               startPoint: .leading, endPoint: .trailing),
                                in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .font(.headline)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18))
    }

    private func identifiedCard(_ song: Song) -> some View {
        HStack(spacing: 12) {
            ZStack {
                LinearGradient(
                    colors: [Color.mixyKey(song.coverColor1), Color.mixyKey(song.coverColor2)],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: "music.note")
                    .font(.title)
                    .foregroundStyle(.white)
            }
            .frame(width: 72, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 2) {
                Text("IDENTIFIED").font(.caption2.weight(.heavy)).tracking(2)
                    .foregroundStyle(.white.opacity(0.55))
                Text(song.title).font(.headline).foregroundStyle(.white)
                Text(song.subtitle).font(.caption).foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            Button {
                shazam.start()
                shazam.simulateMatch(Song.sample.randomElement() ?? Song.demoIdentified)
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 900_000_000)
                    if let s = shazam.lastMatch {
                        engine.didIdentify(s)
                    }
                }
            } label: {
                Image(systemName: "arrow.clockwise.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.pink)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Suggestions

    private var suggestionsList: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Mash suggestions").font(.headline).foregroundStyle(.white)
                Spacer()
                if engine.identifiedSong == nil {
                    Text("Identify first").font(.caption).foregroundStyle(.white.opacity(0.4))
                }
            }
            ForEach(engine.suggestions) { s in
                suggestionRow(s)
            }
        }
    }

    private func suggestionRow(_ s: MashSuggestion) -> some View {
        Button {
            engine.startMash(s)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    LinearGradient(
                        colors: [Color.mixyKey(s.partner.coverColor1),
                                 Color.mixyKey(s.partner.coverColor2)],
                        startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "waveform.path")
                        .foregroundStyle(.white)
                }
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.partner.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text("\(s.partner.subtitle)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.6))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(s.mode.label.uppercased())
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.pink)
                    Text("\(Int(s.compatibility * 100))%")
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(.white)
                }
            }
            .padding(12)
            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Active render

    private func activeRenderCard(_ job: MashJob) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "waveform.path")
                    .foregroundStyle(.pink)
                    .symbolEffect(.variableColor.iterative, isActive: job.status == .rendering)
                Text(job.status == .ready ? "Mash ready" : "Rendering…")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text("\(Int(job.progress * 100))%")
                    .font(.subheadline.monospacedDigit().bold())
                    .foregroundStyle(.pink)
            }
            ProgressView(value: job.progress).tint(.pink)
            Text("\(job.suggestion.host.title) × \(job.suggestion.partner.title)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
            Text("Lock the phone to watch this on Dynamic Island.")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
        }
        .padding(14)
        .background(Color.pink.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - History

    private var historyList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent mashes").font(.caption).foregroundStyle(.white.opacity(0.55))
            if engine.history.isEmpty {
                Text("Render a mash above — it'll show up here, and on the home-screen widget.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.05),
                                in: RoundedRectangle(cornerRadius: 12))
            } else {
                ForEach(engine.history) { job in
                    historyRow(job)
                }
            }
        }
    }

    private func historyRow(_ job: MashJob) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(job.suggestion.host.title) × \(job.suggestion.partner.title)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text("\(job.suggestion.mode.label) · \(Int(job.suggestion.compatibility * 100))% match")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.6))
                if let at = job.renderedAt {
                    Text(at.formatted(.relative(presentation: .named)))
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.45))
                }
            }
            Spacer()
            Image(systemName: "play.circle.fill").font(.title2)
                .foregroundStyle(.pink)
        }
        .padding(12)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
    }
}
