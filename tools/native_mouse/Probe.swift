import SwiftUI

@main
struct MouseProbe: App {
  var body: some Scene {
    WindowGroup { ProbeView() }
  }
}

struct ProbeView: View {
  @State private var mouse = NativeMouse()
  @State private var status = "waiting"
  @State private var motion = "No movement yet"
  @State private var clicks = "No clicks yet"
  @State private var scroll = "No scroll yet"
  @State private var moves = 0

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        Text("Mouse probe").font(.largeTitle.bold())
        Text(status == "connected" ? "Mouse detected" :
             status == "assistive" ? "Turn off AssistiveTouch" : "Waiting for a mouse")
          .foregroundColor(status == "connected" ? .green : .orange)
        Text("Move the trackpad, drag, click both buttons, then try a two-finger scroll.")
        Group {
          Text(motion)
          Text(clicks)
          Text(scroll)
        }.font(.system(.body, design: .monospaced))
        Text("Movement events: \(moves)").font(.footnote)
      }.frame(maxWidth: .infinity, alignment: .leading).padding(24)
    }
    .onAppear {
      mouse.start { event in
        guard let kind = event.first as? String else { return }
        switch kind {
        case "status":
          status = event[1] as? String ?? "waiting"
        case "move":
          moves += 1
          motion = "Δx \(event[1])   Δy \(event[2])"
        case "button":
          clicks = "\(event[1])  \(event[2] as? Bool == true ? "down" : "up")"
        case "scroll":
          scroll = "Scroll x \(event[1])   y \(event[2])"
        default: break
        }
      }
      if CommandLine.arguments.contains("--smoke-test") {
        let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
          .appendingPathComponent("ready.txt")
        try? "ready".write(to: file, atomically: true, encoding: .utf8)
      }
    }
    .onDisappear { mouse.stop() }
  }
}
