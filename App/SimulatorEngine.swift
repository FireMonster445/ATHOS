// SimulatorEngine.swift - the JINSB engine is device-only (arm64e, kernel read/write), so the
// simulator build leaves App/Jinsb's sources out (EXCLUDED_SOURCE_FILE_NAMES); this supplies
// what SwiftUI calls from the bridging header.
#if targetEnvironment(simulator)
  import UIKit

  private func athosPlaceholder(_ title: String) -> UIViewController {
    let vc = UIViewController()
    vc.title = title
    let label = UILabel()
    label.text = "SpringBoard injection runs on iPhone (arm64e)."
    label.textAlignment = .center
    label.translatesAutoresizingMaskIntoConstraints = false
    vc.view.addSubview(label)
    NSLayoutConstraint.activate([
      label.centerXAnchor.constraint(equalTo: vc.view.centerXAnchor),
      label.centerYAnchor.constraint(equalTo: vc.view.centerYAnchor),
    ])
    return vc
  }

  @_cdecl("athos_main_controller")
  func simAthosMainController() -> UnsafeMutableRawPointer {
    Unmanaged.passRetained(athosPlaceholder("Log")).toOpaque()
  }
  @_cdecl("athos_tweaks_controller")
  func simAthosTweaksController() -> UnsafeMutableRawPointer {
    Unmanaged.passRetained(athosPlaceholder("Tweaks")).toOpaque()
  }
  @_cdecl("athos_sources_controller")
  func simAthosSourcesController() -> UnsafeMutableRawPointer {
    Unmanaged.passRetained(athosPlaceholder("Sources")).toOpaque()
  }
  @_cdecl("athos_apps_controller")
  func simAthosAppsController() -> UnsafeMutableRawPointer {
    Unmanaged.passRetained(athosPlaceholder("Apps")).toOpaque()
  }
  @_cdecl("athos_engine_prepare")
  func simAthosEnginePrepare() {}
  @_cdecl("athos_remove_hooks")
  func simAthosRemoveHooks() {}
#endif
