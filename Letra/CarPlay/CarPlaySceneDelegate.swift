import CarPlay
import UIKit

/// Manages the CarPlay scene lifecycle.
///
/// When the app connects to CarPlay, this delegate sets up a lyrics list template
/// and begins updating it in sync with the currently playing track.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {

    private var interfaceController: CPInterfaceController?
    private var lyricsManager: CarPlayLyricsManager?

    // MARK: - CPTemplateApplicationSceneDelegate

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController

        let manager = CarPlayLyricsManager(interfaceController: interfaceController)
        self.lyricsManager = manager
        manager.start()
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        lyricsManager?.stop()
        lyricsManager = nil
        self.interfaceController = nil
    }
}
