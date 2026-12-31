import SwiftUI
import UIKit

struct SpringBoardSheet: View {
  @Environment(\.dismiss) var dismiss
  @State var section = 0
  var body: some View {
    VStack(spacing: 0) {
      ZStack {
        Picker("Section", selection: $section) {
          Text("Log").tag(0)
          Text("Tweaks").tag(1)
          Text("Apps").tag(2)
          Text("Sources").tag(3)
        }.pickerStyle(.segmented).frame(maxWidth: 320)
        HStack {
          Button("Done") { dismiss() }
          Spacer()
        }
      }.padding(.horizontal).padding(.vertical, 8)
      Divider()
      JinsbHost(kind: section)
    }
  }
}

struct JinsbHost: UIViewControllerRepresentable {
  let kind: Int
  final class Coordinator { var controllers: [Int: UIViewController] = [:] }
  func makeCoordinator() -> Coordinator { Coordinator() }
  func makeUIViewController(context: Context) -> UINavigationController {
    return UINavigationController()
  }
  func updateUIViewController(_ nav: UINavigationController, context: Context) {
    let host = context.coordinator
    let root: UIViewController
    if let cached = host.controllers[kind] { root = cached }
    else {
      switch kind {
      case 0: root = athos_main_controller()
      case 1: root = athos_tweaks_controller()
      case 2: root = athos_apps_controller()
      default: root = athos_sources_controller()
      }
      host.controllers[kind] = root
    }
    if nav.viewControllers.first !== root { nav.setViewControllers([root], animated: false) }
  }
}
