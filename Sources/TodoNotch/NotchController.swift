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
    /// The frame last requested. Compared instead of panel.frame, which AppKit may round.
    private var applied = NSRect.zero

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
        // Only the text field takes keyboard focus; clicking Done or Snooze must not.
        panel.becomesKeyOnlyIfNeeded = true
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
        subscription = store.objectWillChange.receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.layout() }
        layout()
        panel.orderFrontRegardless()
    }

    @objc private func keyChanged() {
        store.pinned = panel.isKeyWindow
    }

    @objc private func screensChanged() {
        layout()
    }

    /// Pins the panel to the top centre of the notched screen, or of the main screen if none has a notch.
    private func layout(collapseFinished: Bool = false) {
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

        let target = store.mode
        let glow = target == .reminder ? Store.glowMargin : 0
        let size = CGSize(width: store.size(target).width + 2 * glow, height: store.size(target).height + glow)
        let shift = target == .collapsed ? Store.wing / 2 : 0 // the collapsed shape hangs left of the notch
        let frame = NSRect(x: screen.frame.midX - size.width / 2 - shift, y: screen.frame.maxY - size.height,
                           width: size.width, height: size.height)
        if frame == applied || (frame.height < applied.height && !collapseFinished) {
            // The panel is big enough for the target shape, so the view can animate to it now.
            if store.shown != target { store.shown = target }
        }
        guard frame != applied else { return }
        if frame.height < applied.height && !collapseFinished {
            // Shrink the panel only after the view's closing animation ends.
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(400))
                self?.layout(collapseFinished: true)
            }
            return
        }
        panel.setFrame(frame, display: true)
        applied = frame
        store.panelIsCollapsed = target == .collapsed
        // Growing: resize first, then let the view animate on the next pass, so the two never overlap.
        Task { @MainActor [weak self] in self?.layout() }
    }
}
