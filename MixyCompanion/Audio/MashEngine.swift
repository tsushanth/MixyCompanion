//
//  MashEngine.swift
//  MixyCompanion
//
//  State machine for the mash render loop. Real Mixy uses on-device models
//  to actually splice audio — here we just simulate the progress with a
//  timer because the iOS-depth pitch is about the SURROUNDING surfaces
//  (Live Activity progress, CarPlay queue, Widget last-mash) not the
//  audio algorithm itself.
//

import Foundation
import ActivityKit
import Observation

@MainActor
@Observable
final class MashEngine {
    static let shared = MashEngine()

    private(set) var library: [Song] = Song.sample
    private(set) var activeJob: MashJob?
    private(set) var history: [MashJob] = []
    private(set) var identifiedSong: Song?

    private var activeActivity: Activity<MashAttributes>?
    private var ticker: Task<Void, Never>?

    private init() {}

    // MARK: - Identification

    /// Called by the ShazamService when a match lands. Adds the song to
    /// the library if it's new and stores it as the "current focus" for
    /// suggestions.
    func didIdentify(_ song: Song) {
        identifiedSong = song
        if !library.contains(where: { $0.id == song.id }) {
            library.append(song)
        }
    }

    // MARK: - Suggestions

    var suggestions: [MashSuggestion] {
        guard let host = identifiedSong ?? library.first else { return [] }
        return MashSuggestion.generate(for: host, against: library)
    }

    // MARK: - Render

    func startMash(_ suggestion: MashSuggestion) {
        cancelActive()
        let job = MashJob(
            id: "mj_" + UUID().uuidString.prefix(6).lowercased(),
            suggestion: suggestion,
            progress: 0,
            status: .rendering,
            renderedAt: nil
        )
        activeJob = job
        startActivity(for: job)
        runTicker()
    }

    func cancelActive() {
        ticker?.cancel(); ticker = nil
        endActivity()
        activeJob = nil
    }

    // MARK: - Internals

    private func runTicker() {
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 250_000_000)
                await MainActor.run {
                    self?.bumpProgress()
                }
            }
        }
    }

    private func bumpProgress() {
        guard var job = activeJob else { return }
        guard job.status == .rendering else { return }
        job.progress = min(1.0, job.progress + 0.04)
        if job.progress >= 1.0 {
            job.status = .ready
            job.renderedAt = Date()
            // Push final update to Live Activity in ready phase.
            updateActivity(with: job)
            // Persist into history.
            history.insert(job, at: 0)
            activeJob = job
            ticker?.cancel(); ticker = nil
            // End the Live Activity after a brief "ready" beat so the user
            // sees the confirmation on lock screen.
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                await MainActor.run { self?.endActivity() }
            }
            return
        }
        activeJob = job
        updateActivity(with: job)
    }

    // MARK: - Live Activity

    private func startActivity(for job: MashJob) {
        endActivity()
        let attrs = MashAttributes(jobId: job.id)
        let state = makeState(from: job)
        do {
            let content = ActivityContent(state: state, staleDate: nil)
            activeActivity = try Activity.request(
                attributes: attrs, content: content, pushType: nil)
        } catch {
            print("[Mash] activity start: \(error)")
        }
    }

    private func updateActivity(with job: MashJob) {
        guard let a = activeActivity else { return }
        Task {
            await a.update(ActivityContent(state: makeState(from: job), staleDate: nil))
        }
    }

    private func endActivity() {
        guard let a = activeActivity else { return }
        Task { await a.end(a.content, dismissalPolicy: .immediate) }
        activeActivity = nil
    }

    private func makeState(from job: MashJob) -> MashAttributes.ContentState {
        MashAttributes.ContentState(
            phase: job.status == .ready ? .ready : .rendering,
            hostTitle: job.suggestion.host.title,
            hostArtist: job.suggestion.host.artist,
            partnerTitle: job.suggestion.partner.title,
            partnerArtist: job.suggestion.partner.artist,
            mode: job.suggestion.mode.label,
            progress: job.progress,
            compatibilityPct: Int(job.suggestion.compatibility * 100)
        )
    }
}
