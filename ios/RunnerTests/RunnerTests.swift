import Flutter
import UIKit
import UserNotifications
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
    XCTAssertTrue(window.isKeyWindow)

    let controller = try XCTUnwrap(window.rootViewController as? FlutterViewController)
    for plugin in [
      "FlutterLocalNotificationsPlugin", "FLTFirebaseMessagingPlugin",
      "FLTGoogleMobileAdsPlugin", "GeolocatorPlugin", "FlutterDownloaderPlugin",
      "PathProviderPlugin", "PdfxPlugin", "FlutterContactsPlugin",
    ] {
      XCTAssertTrue(controller.hasPlugin(plugin), "Missing plugin on the visible engine: \(plugin)")
    }

    let firstFrame = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "displayingFlutterUI == YES"),
      object: controller
    )
    wait(for: [firstFrame], timeout: 15)
  }

  @MainActor
  func testAdhanNotificationSetupAfterLaunch() throws {
    let appDelegate = try XCTUnwrap(UIApplication.shared.delegate as? FlutterAppDelegate)
    XCTAssertTrue(UNUserNotificationCenter.current().delegate === appDelegate)

    for index in 1...9 {
      let sound = "adhan\(index)"
      XCTAssertNotNil(Bundle.main.url(forResource: sound, withExtension: "wav"),
                      "Missing \(sound).wav in the app bundle")
    }
  }

  /// What the App Store lists and what an Arabic iPhone shows under the icon,
  /// both read from the built app.
  func testBuiltAppIsInArabicAndEnglish() throws {
    let info = try XCTUnwrap(Bundle.main.infoDictionary)
    let declared = try XCTUnwrap(info["CFBundleLocalizations"] as? [String])
    XCTAssertTrue(declared.contains("ar"), "Info.plist doesn't declare Arabic")
    XCTAssertTrue(declared.contains("en"), "Info.plist doesn't declare English")
    XCTAssertEqual(
      Bundle.preferredLocalizations(from: Bundle.main.localizations, forPreferences: ["ar-SA"]),
      ["ar"])

    // Each of the two apps keeps its own name: in English, and in Arabic.
    let names = ["Islam Mob": "إسلام موب", "Islam Mob Dev": "إسلام موب Dev"]
    let english = try XCTUnwrap(info["CFBundleDisplayName"] as? String)
    let expected = try XCTUnwrap(names[english], "Unknown app name: \(english)")
    let path = try XCTUnwrap(Bundle.main.path(
      forResource: "InfoPlist", ofType: "strings", inDirectory: nil, forLocalization: "ar"))
    let arabic = try XCTUnwrap(NSDictionary(contentsOfFile: path))
    XCTAssertEqual(arabic["CFBundleDisplayName"] as? String, expected)
  }
}
