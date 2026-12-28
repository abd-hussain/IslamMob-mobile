import Flutter
import UIKit
import XCTest

class RunnerTests: XCTestCase {

  @MainActor
  func testSceneDisplaysFlutterWithRegisteredPlugins() throws {
    let application = UIApplication.shared
    let scene = try XCTUnwrap(application.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .first { $0.session.role == .windowApplication })
    let delegate = try XCTUnwrap(scene.delegate as? FlutterSceneDelegate)
    let window = try XCTUnwrap(delegate.window)
    XCTAssertTrue(window.windowScene === scene)
    XCTAssertTrue((application.delegate as? FlutterAppDelegate)?.window === window)

    let controller = try XCTUnwrap(window.rootViewController as? FlutterViewController)
    for plugin in [
      "FlutterLocalNotificationsPlugin", "FLTFirebaseMessagingPlugin",
      "FLTGoogleMobileAdsPlugin", "GeolocatorPlugin", "FlutterDownloaderPlugin",
      "PathProviderPlugin", "PdfxPlugin",
    ] {
      XCTAssertTrue(controller.hasPlugin(plugin), "Missing plugin on the visible engine: \(plugin)")
    }

    let firstFrame = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "displayingFlutterUI == YES"),
      object: controller
    )
    wait(for: [firstFrame], timeout: 15)
  }

}
