import GameController
import UIKit

// Shared by the Runner and the standalone hardware probe. Listen to one device
// at a time so a second mouse cannot release another device's drag.
final class NativeMouse {
  private var input: GCMouseInput?
  private var output: (([Any]) -> Void)?
  private var observation = 0

  func start(_ output: @escaping ([Any]) -> Void) {
    stop()
    self.output = output
    let center = NotificationCenter.default
    for name in [NSNotification.Name.GCMouseDidConnect, .GCMouseDidDisconnect,
                 UIApplication.didBecomeActiveNotification,
                 UIAccessibility.assistiveTouchStatusDidChangeNotification] {
      center.addObserver(self, selector: #selector(refresh), name: name, object: nil)
    }
    center.addObserver(self, selector: #selector(suspend),
                       name: UIApplication.willResignActiveNotification, object: nil)
    refresh()
  }

  func stop() {
    NotificationCenter.default.removeObserver(self)
    suspend()
    output = nil
  }

  @objc private func suspend() {
    observation += 1
    input?.mouseMovedHandler = nil
    input?.leftButton.pressedChangedHandler = nil
    input?.rightButton?.pressedChangedHandler = nil
    input?.middleButton?.pressedChangedHandler = nil
    input?.scroll.valueChangedHandler = nil
    input = nil
    output?(["status", "waiting"])
  }

  @objc private func refresh() {
    suspend()
    guard UIApplication.shared.applicationState == .active else { return }
    guard !UIAccessibility.isAssistiveTouchRunning else {
      output?(["status", "assistive"])
      return
    }
    guard let device = GCMouse.mice().compactMap({ $0.mouseInput }).first else { return }
    input = device
    let token = observation
    // Drop callbacks still queued from a detached device or a previous session.
    let send: ([Any]) -> Void = { [weak self] event in
      DispatchQueue.main.async {
        guard let self = self, token == self.observation else { return }
        self.output?(event)
      }
    }
    device.mouseMovedHandler = { _, dx, dy in
      send(["move", Double(dx), Double(dy)])
    }
    func watch(_ button: GCControllerButtonInput?, _ name: String) {
      button?.pressedChangedHandler = { _, _, pressed in
        send(["button", name, pressed])
      }
    }
    watch(device.leftButton, "left")
    watch(device.rightButton, "right")
    watch(device.middleButton, "middle")
    device.scroll.valueChangedHandler = { _, x, y in
      send(["scroll", Double(x), Double(y)])
    }
    output?(["status", "connected"])
  }

  deinit { stop() }
}
