//
//  CarPlaySceneDelegate.swift
//  MixyCompanion
//
//  CarPlay scene — surfaces the user's recent mashes as a list, taps go to
//  the system Now Playing template so playback is fully hands-free.
//
//  Why this matters for Mixy: 1.5M users hit the app on phone, but the
//  natural consumption surface for mashups is in-car. A CarPlay surface
//  turns Mixy from "share to friends" to "play on commute" — same
//  retention pattern AppleMusic + Spotify rely on.
//
//  Note: full CarPlay rendering requires Apple's CarPlay audio entitlement
//  on top of the local capability. The wiring is ready; the entitlement is
//  a paperwork step.
//

import CarPlay

final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

    private var interfaceController: CPInterfaceController?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController
        Task { @MainActor in
            self.pushList()
        }
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = nil
    }

    @MainActor
    private func pushList() {
        let engine = MashEngine.shared
        let recent = engine.history.prefix(8)
        let items = recent.map { job -> CPListItem in
            let item = CPListItem(
                text: "\(job.suggestion.host.title) × \(job.suggestion.partner.title)",
                detailText: "\(job.suggestion.mode.label) · \(Int(job.suggestion.compatibility * 100))% match"
            )
            item.handler = { _, completion in
                Task { @MainActor in
                    self.presentNowPlaying()
                    completion()
                }
            }
            return item
        }
        let section = CPListSection(items: Array(items), header: "Recent mashes", sectionIndexTitle: nil)
        let list = CPListTemplate(title: "Mixy", sections: [section])
        interfaceController?.setRootTemplate(list, animated: false, completion: nil)
    }

    @MainActor
    private func presentNowPlaying() {
        let nowPlaying = CPNowPlayingTemplate.shared
        interfaceController?.pushTemplate(nowPlaying, animated: true, completion: nil)
    }
}
