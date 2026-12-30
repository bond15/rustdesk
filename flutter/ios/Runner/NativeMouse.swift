import GameController
import UIKit

// Shared by the Runner and the standalone hardware probe.
final class NativeMouse {
  private var inputs: [GCMouseInput] = []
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
    for input in inputs {
      input.mouseMovedHandler = nil
      input.leftButton.pressedChangedHandler = nil
      input.rightButton?.pressedChangedHandler = nil
      input.middleButton?.pressedChangedHandler = nil
      input.scroll.valueChangedHandler = nil
    }
    inputs.removeAll()
    output?(["status", "waiting"])
  }

  @objc private func refresh() {
    suspend()
    guard UIApplication.shared.applicationState == .active else { return }
    guard !UIAccessibility.isAssistiveTouchRunning else {
      output?(["status", "assistive"])
      return
    }
    // The first enumerated mouse need not be the one generating events.
    inputs = GCMouse.mice().compactMap { $0.mouseInput }
    guard !inputs.isEmpty else { return }
    for (index, device) in inputs.enumerated() {
      listen(device, index: index)
    }
    output?(["status", "connected", inputs.count])
  }

  private func listen(_ device: GCMouseInput, index: Int) {
    let token = observation
    // Drop callbacks still queued from a detached device or a previous session.
    let send: ([Any]) -> Void = { [weak self] event in
      DispatchQueue.main.async {
        guard let self = self, token == self.observation else { return }
        self.output?(event + [index])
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
  }

  deinit { stop() }
}
