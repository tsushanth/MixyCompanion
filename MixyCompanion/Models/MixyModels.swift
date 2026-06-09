//
//  MixyModels.swift
//  MixyCompanion
//
//  Domain shapes for the demo, modeled on the public Mixy UX: identify
//  a song that's playing → suggest mashups → render a crossfade preview.
//  Real Mixy uses on-device models for the mashup generation itself; this
//  demo focuses on the surrounding iOS depth (Shazam-driven discovery,
//  CarPlay surface, Live Activity render progress).
//

import Foundation
import SwiftUI

struct Song: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let artist: String
    let bpm: Int
    let key: String        // "C maj", "A min"
    let durationSec: Int
    let coverColor1: String   // "purple", "indigo" — hex stand-in
    let coverColor2: String

    var subtitle: String { "\(artist) · \(bpm) BPM · \(key)" }
}

struct MashSuggestion: Identifiable, Hashable {
    let id: String
    let host: Song
    let partner: Song
    let compatibility: Double   // 0..1 — BPM/key match score
    let mode: MashMode
}

enum MashMode: String, CaseIterable, Codable {
    case crossfade        // simple A→B
    case layered          // A drums + B vocals
    case halfTime         // partner pitched down 2x
    case keyShift         // partner pitched into host's key

    var label: String {
        switch self {
        case .crossfade: return "Crossfade"
        case .layered:   return "Layered"
        case .halfTime:  return "½-time"
        case .keyShift:  return "Key-shift"
        }
    }
}

struct MashJob: Identifiable, Hashable {
    let id: String
    let suggestion: MashSuggestion
    var progress: Double     // 0..1
    var status: MashStatus
    var renderedAt: Date?

    enum MashStatus: String, Codable {
        case queued, rendering, ready, failed
    }
}

// MARK: - Demo seed

extension Song {
    static let sample: [Song] = [
        Song(id: "s1", title: "Midnight Drive",   artist: "Lo-Fi Apostle",   bpm: 96,  key: "F# min",
             durationSec: 192, coverColor1: "purple", coverColor2: "indigo"),
        Song(id: "s2", title: "Solar Run",         artist: "K1NETIC",         bpm: 124, key: "A min",
             durationSec: 215, coverColor1: "orange", coverColor2: "red"),
        Song(id: "s3", title: "Coral",             artist: "August Wren",     bpm: 90,  key: "C maj",
             durationSec: 178, coverColor1: "cyan", coverColor2: "teal"),
        Song(id: "s4", title: "Tape Hiss",         artist: "Mona Vale",       bpm: 142, key: "G maj",
             durationSec: 224, coverColor1: "pink", coverColor2: "rose"),
        Song(id: "s5", title: "Slow Burn",         artist: "Hadid Khaled",    bpm: 88,  key: "E min",
             durationSec: 201, coverColor1: "indigo", coverColor2: "blue"),
    ]

    /// Pick of the moment — what the user "just shazamed."
    static var demoIdentified: Song { sample[1] }
}

extension MashSuggestion {
    static func generate(for host: Song, against pool: [Song]) -> [MashSuggestion] {
        pool
            .filter { $0.id != host.id }
            .map { partner -> MashSuggestion in
                let bpmDelta = abs(host.bpm - partner.bpm)
                let bpmScore = 1.0 - min(1.0, Double(bpmDelta) / 60.0)
                let keyScore = host.key == partner.key ? 1.0 : 0.6
                let score = (bpmScore * 0.7) + (keyScore * 0.3)
                let mode: MashMode = bpmDelta < 5 ? .crossfade
                                   : bpmDelta < 20 ? .layered
                                   : bpmDelta < 40 ? .keyShift
                                   : .halfTime
                return MashSuggestion(
                    id: "ms_\(host.id)_\(partner.id)",
                    host: host,
                    partner: partner,
                    compatibility: score,
                    mode: mode
                )
            }
            .sorted { $0.compatibility > $1.compatibility }
    }
}

/// Helper to convert color stand-in keys back to SwiftUI Color.
extension Color {
    static func mixyKey(_ k: String) -> Color {
        switch k {
        case "purple": return .purple
        case "indigo": return .indigo
        case "orange": return .orange
        case "red":    return .red
        case "cyan":   return .cyan
        case "teal":   return .teal
        case "pink":   return .pink
        case "rose":   return Color(red: 1.0, green: 0.3, blue: 0.5)
        case "blue":   return .blue
        case "green":  return .green
        default:       return .gray
        }
    }
}
