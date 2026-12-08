import AppKit
import Combine
import SwiftUI

private final class NotchPanel: NSPanel {
    // A borderless panel refuses key status by default; the text field needs it.
    override var canBecomeKey: Bool { true }
    // Stop AppKit from pushing the panel below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

@MainActor
final class NotchController: NSObject {
    private let store: Store
    private let panel: NotchPanel
    private var subscription: AnyCancellable?

    init(store: Store) {
        self.store = store
        panel = NotchPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                           backing: .buffered, defer: false)
        super.init()

        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.isMovable = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        let host = NSHostingView(rootView: NotchView().environmentObject(store))
        host.sizingOptions = []
        panel.contentView = host

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        for name in [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(keyChanged), name: name, object: panel)
        }
        subscription = store.$expanded.removeDuplicates().receive(on: DispatchQueue.main)
            .sink { [weak self] expanded in self?.layout(expanded: expanded) }
    }

    @objc private func keyChanged() {
        store.pinned = panel.isKeyWindow
    }

    @objc private func screensChanged() {
        layout(expanded: store.expanded)
    }

    /// Pins the panel to the top centre of the notched screen, or of the main screen if none has a notch.
    private func layout(expanded: Bool) {
        guard let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.main
        else { return }
        let inset = screen.safeAreaInsets.top
        let height = inset > 0 ? inset : max(screen.frame.maxY - screen.visibleFrame.maxY, 24)
        var notchWidth: CGFloat = 0
        if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            notchWidth = screen.frame.width - left.width - right.width
        }
        let notch = CGSize(width: notchWidth, height: height)
        if store.notch != notch { store.notch = notch }

        let collapsedWidth = notchWidth + 160
        let size = expanded
            ? CGSize(width: max(collapsedWidth, 420), height: 340)
            : CGSize(width: collapsedWidth, height: height)
        panel.setFrame(
            NSRect(x: screen.frame.midX - size.width / 2, y: screen.frame.maxY - size.height,
                   width: size.width, height: size.height),
            display: true)
        panel.orderFrontRegardless()
    }
}
