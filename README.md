# Mixy Companion

A SwiftUI demo of the **iOS-depth layer** for
[Mixy (YC F25)](https://apps.apple.com/us/app/mixy-make-mashups/id6739403586) —
the on-device music mashup app that hit #1 Music (#3 overall) with 1.5M
users and 18M mashes in three months.

Mixy's audio algorithm is the product. This repo is the *surrounding iOS
real estate*: ambient identification via ShazamKit, a Live Activity that
tracks render progress on the lock screen, a CarPlay scene for hands-free
playback in the car, and a Home Screen widget showing the last rendered
mash.

## What's wired

### ShazamKit identification — [`MixyCompanion/Shazam/ShazamService.swift`](MixyCompanion/Shazam/ShazamService.swift)
`SHSession` wrapper that opens a mic tap + streams buffers to Apple's
match service. In production, the catalog is your `SHCustomCatalog` so
matches come back with Mixy's BPM + key + cover-gradient metadata
attached as custom properties — not generic iTunes metadata.

The demo uses a `simulateMatch(_:)` shortcut that fires the same delegate
path the real match would, because shipping a public SHCustomCatalog
fixture in a demo repo is non-trivial. Flip `useLiveShazam = true` and the
audio tap goes through Apple's match service for real.

### Live Activity — [`MixyCompanionLiveActivity/MixyWidgetBundle.swift`](MixyCompanionLiveActivity/MixyWidgetBundle.swift)
Two phases under one activity:

- **`.rendering`** — progress bar + percentage. Lock Screen + Dynamic Island
  show "Rendering mash… 47%" with the mode badge (Crossfade / Layered /
  ½-time / Key-shift)
- **`.ready`** — green check + "Mash ready". Auto-ends 4 seconds later so
  it doesn't linger.

Dynamic Island compact trailing shows live progress %; expanded shows host
× partner + mode.

### Recent Mash Widget — [`MixyCompanionLiveActivity/MixyWidgetBundle.swift`](MixyCompanionLiveActivity/MixyWidgetBundle.swift)
`systemSmall`, `systemMedium`, `accessoryRectangular`. Shows
"Solar Run × Tape Hiss · Crossfade · 9 min ago". One-tap re-share is the
viral mechanic — the widget exists so users don't need to open the app to
re-link a mash they made yesterday.

### CarPlay scene — [`MixyCompanion/CarPlay/CarPlaySceneDelegate.swift`](MixyCompanion/CarPlay/CarPlaySceneDelegate.swift)
`CPListTemplate` of recent mashes → `CPNowPlayingTemplate` on tap. The
natural consumption surface for music is the car. CarPlay turns Mixy from
"create + share" into "create + play on commute" — the same retention
pattern AppleMusic and Spotify rely on.

Requires Apple's CarPlay audio entitlement on top of the local capability;
the scene only renders in CarPlay Simulator until that paperwork clears.

### MashEngine — [`MixyCompanion/Audio/MashEngine.swift`](MixyCompanion/Audio/MashEngine.swift)
State machine for rendering progress + Live Activity lifecycle + history
persistence. The actual audio splicing is Mixy's on-device model; this
engine is the *iOS surface* around that model — what fires the activity,
what writes to the widget's App Group, what queues the next mash.

## Map to Mixy's existing strengths + the gap

| Mixy today | This demo |
|---|---|
| On-device mashup model | Untouched — this layer doesn't touch the audio algorithm |
| 18M mashes in 3 months = viral | Widget + share-card mechanic to keep that momentum on the home screen, not just in the app |
| 1.5M users on iPhone | CarPlay surface so commute time becomes Mixy listening time |
| No mention of Live Activity / widget / CarPlay in any review | Three surfaces, ~600 lines |

## How to plug in real Mixy data

Two integration points:

1. **`ShazamService` — flip `useLiveShazam = true`** and pass your
   `SHCustomCatalog` to `session.setCatalog`. Your catalog's custom
   properties surface in `SHMatchedMediaItem` and the `Self.song(from:)`
   helper unpacks them into the domain `Song`.
2. **`MashEngine` — replace `bumpProgress()` ticker** with hooks into
   Mixy's actual render pipeline. The Live Activity / widget will mirror
   whatever progress + status you push.

## Run locally

```sh
xcodegen generate
open MixyCompanion.xcodeproj
# Cmd+R on iPhone simulator
# Long-press home screen → + → Mixy to drop the widget
```

Tap **Identify (demo)** in the hero → simulated Shazam fires → suggestions
appear, ranked by BPM + key compatibility → tap one → Live Activity starts.
Lock the simulator to watch it on the Dynamic Island.

## Stack

iOS 17 · Swift 5.9 · SwiftUI · ShazamKit · AVAudioEngine · ActivityKit ·
WidgetKit · CarPlay · no third-party deps

## Who built this

Sushanth Tiruvaipati. Solo iOS dev with 15+ App Store apps shipped, including
multiple with shipped widget + Live Activity + CarPlay + AVAudioEngine
surfaces (Audexa is the closest analog: audio-first, CarPlay, Live
Activities, AirPods stem control, all the surfaces a mashup app eventually
needs). I've also shipped voice cloning (OpenVoice v2 + Chatterbox + Kokoro)
in production — adjacent audio infrastructure if Mixy's roadmap touches
voice transformation.

If the iOS-depth layer is real and worth shipping on top of Mixy's existing
app, this is what I'd build for real.
