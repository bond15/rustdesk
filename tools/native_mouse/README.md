# Native mouse on iPhone (experimental)

The quickest check is the **standalone probe**. It uses the same
[GameController listener](../../flutter/ios/Runner/NativeMouse.swift) as the client
and has no network, server, Flutter or Rust dependency.

## Real device

On a Mac with Xcode, an iOS platform runtime and XcodeGen installed:

```sh
cd tools/native_mouse
xcodegen generate
open MouseProbe.xcodeproj
```

Pick the MouseProbe target, set a unique bundle identifier and your own
development team under Signing & Capabilities. Choose your paired iPhone
as the destination, enable Developer Mode if prompted, and run. Do not
commit credentials or the generated project.

1. Connect the keyboard/trackpad, turn off AssistiveTouch and launch the probe.
2. Look for **Mouse detected**. Move, click, drag, try a second button,
   then scroll. Look for changing movement counts, delta values, button
   transitions and scroll values. Reconnect the keyboard once.
3. If it stays waiting or there is no movement, try a separate Bluetooth mouse
   as a control. Keyboard input alone does not prove GameController support.
   No movement with this trackpad means this approach is unconfirmed for it.
   Missing scroll alone only rules out the current scroll path.

## Forked client

Use the modified iOS client on the native-ios-mouse branch. The stock App Store
app does not have this option. Connect to your normal desktop with input
permission, wait for the first frame, and leave relative mouse mode off.
Open the bottom bar's vertical three-dot menu and choose **Enable native mouse**.
Reopen the menu to check status or cycle speed (1×, 2×, 0.5×). Capture is
per session. Disable it from the same menu.

Motion goes through the existing mobile cursor pan logic, which converts
deltas into desktop coordinates and keeps the local cursor painting path.
This is intentionally independent of the game's relative pointer lock.
The client listens to each mouse and keeps a drag with the device that
started it. After moving and clicking with the menu closed, reopen the
menu to check input counts. “Handled” counts calls into RustDesk’s local
input model, including synthetic releases. It cannot confirm delivery
to the remote host. Only vertical scrolling is
forwarded. Test direction, button release after backgrounding and dragging
at each display size. No desktop changes are required by this patch.

## Reproducible checks

From the checkout root:

```sh
dart tools/native_mouse/events_test.dart
bash tools/native_mouse/test-probe.sh  # Mac with Xcode + XcodeGen
```

The script creates a disposable iPhone Duo simulator (Xcode 27.1+), checks the SwiftUI view
appears, compiles for an unsigned physical device and removes the simulator.
These checks cannot validate a particular Bluetooth device.

Each push to native-ios-mouse in this public fork runs the checks and full unsigned device build. Successful full builds retain an unsigned IPA in Actions for three days. To run manually, choose **Actions → Native iOS mouse checks → Run workflow**
and select **native-ios-mouse**. The default checks the probe and Dart events.
Select the optional full build for an unsigned RustDesk device compile using
the fork's bridge workflow and pinned Flutter/Rust dependencies. No signing
or distribution step is included. The full client needs separate simulator
builds of Rust and its native dependencies; the simulator smoke test covers
the standalone probe only.
