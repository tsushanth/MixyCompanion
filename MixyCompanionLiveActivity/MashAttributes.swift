//
//  MashAttributes.swift
//  MixyCompanionLiveActivity
//
//  Shared between host app and widget extension.
//

import ActivityKit

public enum MashPhase: String, Codable, Hashable {
    case rendering   // mash is being produced on-device
    case ready       // mash is ready to play
}

public struct MashAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var phase: MashPhase
        public var hostTitle: String
        public var hostArtist: String
        public var partnerTitle: String
        public var partnerArtist: String
        public var mode: String        // MashMode.rawValue
        public var progress: Double    // 0..1 during rendering
        public var compatibilityPct: Int

        public init(phase: MashPhase, hostTitle: String, hostArtist: String,
                    partnerTitle: String, partnerArtist: String,
                    mode: String, progress: Double, compatibilityPct: Int) {
            self.phase = phase
            self.hostTitle = hostTitle
            self.hostArtist = hostArtist
            self.partnerTitle = partnerTitle
            self.partnerArtist = partnerArtist
            self.mode = mode
            self.progress = progress
            self.compatibilityPct = compatibilityPct
        }
    }

    public var jobId: String
    public init(jobId: String) { self.jobId = jobId }
}
