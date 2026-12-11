import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // FT-039 : barre de titre transparente + contenu plein cadre, pour la barre
    // de marque dessinée côté Flutter. Les pastilles et la bande de glissement
    // native restent en haut à gauche.
    self.titlebarAppearsTransparent = true
    self.titleVisibility = .hidden
    self.styleMask.insert(.fullSizeContentView)

    // FT-120 : première ouverture en 1280 × 720 (MainMenu.xib), réduite à la
    // zone visible d'un petit écran, centrée ; ensuite, macOS reprend la
    // taille et la place retenues à la dernière fermeture.
    if let visible = (self.screen ?? NSScreen.main)?.visibleFrame {
      var frame = self.frame
      frame.size.width = min(frame.size.width, visible.width)
      frame.size.height = min(frame.size.height, visible.height)
      self.setFrame(frame, display: false)
    }
    self.center()
    // La restauration d'état de macOS reprenait après coup le cadre d'une
    // autre version de l'app ; seule la sauvegarde automatique ci-dessous
    // retient la fenêtre.
    self.isRestorable = false
    self.setFrameAutosaveName("ProxyforgeMainWindow")
    _ = self.setFrameUsingName("ProxyforgeMainWindow")

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
