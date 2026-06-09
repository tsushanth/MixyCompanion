//
//  ShazamService.swift
//  MixyCompanion
//
//  ShazamKit wrapper that listens for ambient audio and surfaces a Song
//  identification when one comes in. In production, the matching catalog
//  is Mixy's own (HCustomCatalog) so the user gets back Mixy-indexed
//  songs, not generic Shazam metadata.
//
//  Demo mode: SHKSession can't reach Apple's match service without an
//  internet round-trip and signature fixtures are non-trivial to ship in
//  a public repo, so we expose a `simulateMatch(_:)` method that fires
//  the same delegate callback ShazamKit would. The real session wiring
//  (audio tap + match call) is shown below for reference — flip a single
//  flag to enable.
//

import Foundation
import AVFoundation
import ShazamKit
import Observation

@MainActor
@Observable
final class ShazamService: NSObject, SHSessionDelegate {

    private(set) var isListening: Bool = false
    private(set) var lastMatch: Song?
    private(set) var errorMessage: String?
    /// When false (default in demo), `start()` doesn't actually open the
    /// SHSession — it just opens the audio tap and waits for
    /// `simulateMatch(_:)` calls. Set to true to wire the real Apple match
    /// service against your own SHCustomCatalog.
    var useLiveShazam: Bool = false

    private let session = SHSession()
    private let engine = AVAudioEngine()

    override init() {
        super.init()
        session.delegate = self
    }

    func start() {
        guard !isListening else { return }
        errorMessage = nil
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playAndRecord, mode: .measurement,
                                         options: [.duckOthers, .defaultToSpeaker])
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            errorMessage = "Audio session: \(error.localizedDescription)"
            return
        }

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, time in
            guard let self, self.useLiveShazam else { return }
            self.session.matchStreamingBuffer(buffer, at: time)
        }
        do { try engine.start() } catch {
            errorMessage = "Mic start: \(error.localizedDescription)"
            return
        }
        isListening = true
    }

    func stop() {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        isListening = false
    }

    /// Demo affordance: feed a pre-canned identification into the same
    /// delegate path the real Shazam match would use.
    func simulateMatch(_ song: Song) {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 800_000_000)
            self.lastMatch = song
            self.stop()
        }
    }

    // MARK: - SHSessionDelegate

    nonisolated func session(_ session: SHSession, didFind match: SHMatch) {
        guard let item = match.mediaItems.first else { return }
        Task { @MainActor in
            self.lastMatch = Self.song(from: item)
            self.stop()
        }
    }

    nonisolated func session(_ session: SHSession, didNotFindMatchFor signature: SHSignature, error: Error?) {
        Task { @MainActor in
            self.errorMessage = error?.localizedDescription ?? "No match"
            self.stop()
        }
    }

    /// Maps a SHMatchedMediaItem into our domain Song. Production version
    /// would carry the Mixy SHCustomCatalog metadata (BPM + key + cover
    /// gradient keys) attached as custom properties — the SHCustomCatalog
    /// extension API lets you ship arbitrary JSON per signature.
    private static func song(from item: SHMatchedMediaItem) -> Song {
        Song(
            id: item.shazamID ?? UUID().uuidString,
            title: item.title ?? "Unknown",
            artist: item.artist ?? "Unknown",
            bpm: 120,
            key: "C maj",
            durationSec: 180,
            coverColor1: "purple", coverColor2: "indigo"
        )
    }
}
