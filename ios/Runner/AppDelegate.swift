import Flutter
import Network
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let geoPackagesChannel = "com.travelarchive.app/geo_packages"
  private static let cjkFontsChannel = "com.travelarchive.app/cjk_fonts"
  private static let offlineStorageChannel = "com.travelarchive.app/offline_storage"
  private static let offlineNetworkChannel = "com.travelarchive.app/offline_network"

  private var activeCjkFontRequests: [String: NSBundleResourceRequest] = [:]

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let registrar = engineBridge.applicationRegistrar
    let atlasChannel = FlutterMethodChannel(
      name: "com.travelarchive.app/atlas_assets",
      binaryMessenger: registrar.messenger()
    )
    atlasChannel.setMethodCallHandler { call, result in
      guard call.method == "getAtlasAssetLocation" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let key = FlutterDartProject.lookupKey(forAsset: "assets/globe/index.html")
      guard let document = Bundle.main.url(forResource: key, withExtension: nil) else {
        result(FlutterError(code: "atlas_asset_missing", message: "Atlas assets are not bundled.", details: nil))
        return
      }
      // Include sibling fonts as well as globe/vendor and globe/textures.
      // WKWebView receives access to packaged assets, never app user data.
      result([
        "documentUrl": document.absoluteString,
        "readAccessUrl": document.deletingLastPathComponent().deletingLastPathComponent().absoluteString,
      ])
    }
    let geoChannel = FlutterMethodChannel(
      name: Self.geoPackagesChannel,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    geoChannel.setMethodCallHandler { call, result in
      guard call.method == "getGeoPackageLocation" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let args = call.arguments as? [String: Any]
      let requested = (args?["locale"] as? String)?.lowercased() ?? "en"
      guard
        let core = Bundle.main.path(forResource: "geo_core", ofType: "db", inDirectory: "GeoVNext"),
        let english = Bundle.main.path(forResource: "geo_locale_en", ofType: "db", inDirectory: "GeoVNext"),
        let seedManifest = Bundle.main.path(
          forResource: "geo_seed_manifest",
          ofType: "json",
          inDirectory: "GeoVNext"
        )
      else {
        result(
          FlutterError(
            code: "geo_package_unavailable",
            message: "VNext geo_core/English locale package is not bundled",
            details: nil
          )
        )
        return
      }
      let localized = requested == "en"
        ? english
        : Bundle.main.path(forResource: "geo_locale_\(requested)", ofType: "db", inDirectory: "GeoVNext")
      let localizedManifest = requested == "en"
        ? seedManifest
        : Bundle.main.path(
            forResource: "geo_locale_\(requested)_manifest",
            ofType: "json",
            inDirectory: "GeoVNext"
          )
      if requested != "en" && ((localized == nil) != (localizedManifest == nil)) {
        result(
          FlutterError(
            code: "geo_package_invalid",
            message: "The geographic locale package is incomplete",
            details: nil
          )
        )
        return
      }
      let resolvedLocale = localized == nil || localizedManifest == nil ? "en" : requested
      result([
        "corePath": core,
        "englishLocalePath": english,
        "currentLocalePath": localized ?? english,
        "seedManifestPath": seedManifest,
        "currentLocaleManifestPath": localizedManifest ?? seedManifest,
        "resolvedLocale": resolvedLocale,
      ])
    }
    let cjkFontsChannel = FlutterMethodChannel(
      name: Self.cjkFontsChannel,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    cjkFontsChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "getCjkFontPath" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let args = call.arguments as? [String: Any]
      let locale = (args?["locale"] as? String)?.lowercased() ?? ""
      guard let self else {
        result(
          FlutterError(
            code: "cjk_font_activity_closed",
            message: "The CJK PDF font request was interrupted.",
            details: nil
          )
        )
        return
      }
      self.resolveCjkFont(locale: locale, result: result)
    }
    let storageChannel = FlutterMethodChannel(
      name: Self.offlineStorageChannel,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    storageChannel.setMethodCallHandler { call, result in
      guard call.method == "availableBytes" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let attributes = try? FileManager.default.attributesOfFileSystem(
        forPath: NSHomeDirectory()
      )
      result((attributes?[.systemFreeSize] as? NSNumber)?.int64Value)
    }
    let networkChannel = FlutterMethodChannel(
      name: Self.offlineNetworkChannel,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    networkChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "currentNetwork" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let self else {
        result("unknown")
        return
      }
      self.resolveOfflineNetworkKind(result: result)
    }
  }

  private func resolveOfflineNetworkKind(result: @escaping FlutterResult) {
    let monitor = NWPathMonitor()
    let lock = NSLock()
    var hasResponded = false
    func finish(_ value: String) {
      lock.lock()
      guard !hasResponded else {
        lock.unlock()
        return
      }
      hasResponded = true
      lock.unlock()
      monitor.cancel()
      DispatchQueue.main.async { result(value) }
    }
    monitor.pathUpdateHandler = { path in
      if path.status != .satisfied {
        finish("offline")
      } else if path.usesInterfaceType(.wifi) {
        finish("wifi")
      } else if path.usesInterfaceType(.cellular) {
        finish("mobile")
      } else {
        finish("unknown")
      }
    }
    monitor.start(queue: DispatchQueue(label: "memorymap.offline-network"))
    DispatchQueue.global().asyncAfter(deadline: .now() + 1.0) {
      finish("unknown")
    }
  }

  private func resolveCjkFont(locale: String, result: @escaping FlutterResult) {
    let specification: (tag: String, resource: String)?
    switch locale {
    case "ja": specification = ("cjk_font_ja", "noto-sans-jp-variable")
    case "ko": specification = ("cjk_font_ko", "noto-sans-kr-variable")
    case "zh": specification = ("cjk_font_zh", "noto-sans-sc-variable")
    default: specification = nil
    }
    guard let specification else {
      result(
        FlutterError(
          code: "cjk_font_locale_unsupported",
          message: "No on-demand PDF font is configured for this locale.",
          details: locale
        )
      )
      return
    }

    if let path = Bundle.main.path(forResource: specification.resource, ofType: "ttf") {
      result(path)
      return
    }

    let request = NSBundleResourceRequest(tags: [specification.tag])
    request.loadingPriority = NSBundleResourceRequestLoadingPriorityUrgent
    activeCjkFontRequests[specification.tag] = request
    request.beginAccessingResources { [weak self] error in
      DispatchQueue.main.async {
        if let error {
          self?.activeCjkFontRequests.removeValue(forKey: specification.tag)
          result(
            FlutterError(
              code: "cjk_font_download_failed",
              message: error.localizedDescription,
              details: nil
            )
          )
          return
        }
        guard
          let path = Bundle.main.path(
            forResource: specification.resource,
            ofType: "ttf"
          )
        else {
          self?.activeCjkFontRequests.removeValue(forKey: specification.tag)
          result(
            FlutterError(
              code: "cjk_font_package_invalid",
              message: "The downloaded CJK PDF font package is incomplete.",
              details: specification.tag
            )
          )
          return
        }
        result(path)
      }
    }
  }

}
