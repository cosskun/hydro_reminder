import Flutter
import UIKit
import UserNotifications
import AudioToolbox
import AVFoundation
import Security
#if canImport(WidgetKit)
import WidgetKit
#endif
#if canImport(ActivityKit)
import ActivityKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate {
  static var sharedHapticsChannel: FlutterMethodChannel?
  static var pendingShortcutUri: String?

  private static let appGroupId = "group.com.cosskun.icsene"
  private static let keychainAccessGroups = [
    "BHYTLHA722.com.cosskun.icsene.shared",
    "BHYTLHA722.com.cosskun.icsene"
  ]
  private static let keychainService = "com.cosskun.icsene.widgetsync"
  private static let keychainAccount = "hydro_widget_state_v1"

  static func handleIncomingUrl(_ url: URL) -> Bool {
    guard url.scheme?.lowercased() == "hydroreminder" else {
      return false
    }
    let uriString = url.absoluteString
    pendingShortcutUri = uriString
    DispatchQueue.main.async {
      sharedHapticsChannel?.invokeMethod("onShortcutUri", arguments: uriString)
    }
    return true
  }

  private static func saveWidgetDataToSharedKeychain(_ dict: [String: Any]) {
    guard let jsonData = try? JSONSerialization.data(withJSONObject: dict, options: []) else {
      return
    }

    var savedToAnyGroup = false
    for group in keychainAccessGroups {
      let groupedQuery: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: keychainService,
        kSecAttrAccount as String: keychainAccount,
        kSecAttrAccessGroup as String: group
      ]
      SecItemDelete(groupedQuery as CFDictionary)

      var groupedItem = groupedQuery
      groupedItem[kSecValueData as String] = jsonData
      groupedItem[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
      let status = SecItemAdd(groupedItem as CFDictionary, nil)
      if status == errSecSuccess {
        savedToAnyGroup = true
      }
    }

    // Also save to default keychain group as fallback
    let fallbackQuery: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecAttrAccount as String: keychainAccount
    ]
    if !savedToAnyGroup {
      SecItemDelete(fallbackQuery as CFDictionary)
      var fallbackItem = fallbackQuery
      fallbackItem[kSecValueData as String] = jsonData
      fallbackItem[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
      SecItemAdd(fallbackItem as CFDictionary, nil)
    }
  }

  // Queue of water logged by App Intents; keys must match AppIntents.swift
  private static let pendingLogsKey = "hydro_pending_water_logs"
  private static let pendingLogsAccount = "hydro_pending_logs_v1"

  private static func pendingLogsQuery(group: String) -> [String: Any] {
    return [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: keychainService,
      kSecAttrAccount as String: pendingLogsAccount,
      kSecAttrAccessGroup as String: group
    ]
  }

  private static func keychainPendingLogs(group: String) -> [[String: Any]] {
    var query = pendingLogsQuery(group: group)
    query[kSecReturnData as String] = true
    query[kSecMatchLimit as String] = kSecMatchLimitOne
    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
          let data = item as? Data,
          let logs = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
      return []
    }
    return logs
  }

  private static func pendingWaterLogs() -> [[String: Any]] {
    var all = UserDefaults(suiteName: appGroupId)?.array(forKey: pendingLogsKey) as? [[String: Any]] ?? []
    for group in keychainAccessGroups {
      all += keychainPendingLogs(group: group)
    }
    var seen = Set<String>()
    return all.filter { entry in
      guard let id = entry["id"] as? String else { return false }
      return seen.insert(id).inserted
    }
  }

  private static func removePendingWaterLogs(_ ids: Set<String>) {
    let isKept: ([String: Any]) -> Bool = { !ids.contains($0["id"] as? String ?? "") }

    if let prefs = UserDefaults(suiteName: appGroupId) {
      let stored = prefs.array(forKey: pendingLogsKey) as? [[String: Any]] ?? []
      prefs.set(stored.filter(isKept), forKey: pendingLogsKey)
    }
    for group in keychainAccessGroups {
      let logs = keychainPendingLogs(group: group)
      if logs.isEmpty { continue }
      guard let data = try? JSONSerialization.data(withJSONObject: logs.filter(isKept)) else { continue }
      SecItemUpdate(
        pendingLogsQuery(group: group) as CFDictionary,
        [kSecValueData as String: data] as CFDictionary
      )
    }
  }

  static func reloadWidgetsNow() {
    if #available(iOS 14.0, *) {
      #if canImport(WidgetKit)
      WidgetCenter.shared.reloadAllTimelines()
      #endif
    }
  }

  private static func syncWidgetPayload(_ args: [String: Any]) {
    // 1. Save to Shared Keychain (guaranteed cross-process sharing on iOS)
    saveWidgetDataToSharedKeychain(args)

    // 2. Also save to App Group UserDefaults if available
    if let prefs = UserDefaults(suiteName: appGroupId) {
      for (key, value) in args {
        prefs.set(value, forKey: key)
      }
      prefs.synchronize()
    }

    // 3. Also save to Standard UserDefaults
    for (key, value) in args {
      UserDefaults.standard.set(value, forKey: "hydro_widget_\(key)")
    }

    // 3.5. Save mascot image file to App Group container if present
    if let b64 = args["mascotBase64"] as? String, !b64.isEmpty,
       let data = Data(base64Encoded: b64),
       let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) {
        let fileURL = containerURL.appendingPathComponent("widget_mascot.png")
        try? data.write(to: fileURL)
    }

    // 3.6. Keep any running Live Activity up to date with new progress
    if #available(iOS 16.1, *) {
      #if canImport(ActivityKit)
      if !Activity<HydroLiveActivityAttributes>.activities.isEmpty {
        let todayConsumed = args["todayConsumed"] as? Int ?? 0
        let dailyGoal = args["dailyGoal"] as? Int ?? 2000
        let dailyRemaining = args["dailyRemaining"] as? Int ?? max(0, dailyGoal - todayConsumed)
        let percentage = args["percentage"] as? Int ?? 0
        let streakDays = args["streakDays"] as? Int ?? 0
        let mascotType = args["mascotType"] as? String ?? "cat"
        let mascotEmoji = args["mascotEmoji"] as? String ?? "💧"
        let mascotTitle = args["mascotTitle"] as? String ?? ((Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Go Sip") + "!")
        let mascotSubtitle = args["mascotSubtitle"] as? String ?? "Su içmeyi unutma!"
        let widgetTheme = args["widgetTheme"] as? String ?? "ocean"

        HydroLiveActivityManager.shared.startOrUpdateLiveActivity(
          todayConsumed: todayConsumed,
          dailyGoal: dailyGoal,
          dailyRemaining: dailyRemaining,
          percentage: percentage,
          streakDays: streakDays,
          mascotType: mascotType,
          mascotEmoji: mascotEmoji,
          mascotTitle: mascotTitle,
          mascotSubtitle: mascotSubtitle,
          widgetTheme: widgetTheme
        )
      }
      #endif
    }

    // 4. Reload all WidgetKit timelines immediately
    reloadWidgetsNow()
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }

    if let launchUrl = launchOptions?[.url] as? URL {
      _ = AppDelegate.handleIncomingUrl(launchUrl)
    }

    GeneratedPluginRegistrant.register(with: self)
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)

    if let registrar = self.registrar(forPlugin: "HydroWidgetBridgePlugin") {
      setupMethodChannel(with: registrar.messenger())
    } else if let controller = window?.rootViewController as? FlutterViewController {
      setupMethodChannel(with: controller.binaryMessenger)
    }

    return result
  }

  override func applicationWillResignActive(_ application: UIApplication) {
    AppDelegate.reloadWidgetsNow()
    super.applicationWillResignActive(application)
  }

  override func applicationDidEnterBackground(_ application: UIApplication) {
    AppDelegate.reloadWidgetsNow()
    super.applicationDidEnterBackground(application)
  }

  func setupMethodChannel(with messenger: FlutterBinaryMessenger) {
    let hapticsChannel = FlutterMethodChannel(
      name: "com.cosskun.icsene/alarm_haptics",
      binaryMessenger: messenger
    )
    AppDelegate.sharedHapticsChannel = hapticsChannel

    hapticsChannel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      if call.method == "vibrateAlarm" {
        if #available(iOS 13.0, *) {
          try? AVAudioSession.sharedInstance().setAllowHapticsAndSystemSoundsDuringRecording(true)
        }
        AudioServicesPlayAlertSound(SystemSoundID(kSystemSoundID_Vibrate))
        AudioServicesPlaySystemSound(1521)
        let notificationGenerator = UINotificationFeedbackGenerator()
        notificationGenerator.prepare()
        notificationGenerator.notificationOccurred(.warning)

        let impactGenerator = UIImpactFeedbackGenerator(style: .heavy)
        impactGenerator.prepare()
        impactGenerator.impactOccurred()

        result(true)
      } else if call.method == "openNotificationSettings" {
        if let url = URL(string: UIApplication.openSettingsURLString) {
          UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        result(true)
      } else if call.method == "openShortcutsApp" {
        if let url = URL(string: "shortcuts://") {
          if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          } else if let appStoreUrl = URL(string: "https://apps.apple.com/app/shortcuts/id915254992") {
            UIApplication.shared.open(appStoreUrl, options: [:], completionHandler: nil)
          }
        }
        result(true)
      } else if call.method == "openExternalUrl" {
        if let args = call.arguments as? [String: Any],
           let urlStr = args["url"] as? String,
           let url = URL(string: urlStr) {
          UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        result(true)
      } else if call.method == "consumeInitialShortcutUri" {
        let uri = AppDelegate.pendingShortcutUri
        AppDelegate.pendingShortcutUri = nil
        result(uri)
      } else if call.method == "getPendingWaterLogs" {
        result(AppDelegate.pendingWaterLogs())
      } else if call.method == "removePendingWaterLogs" {
        let ids = (call.arguments as? [String: Any])?["ids"] as? [String] ?? []
        AppDelegate.removePendingWaterLogs(Set(ids))
        result(true)
      } else if call.method == "syncIosWidgetData" {
        if let args = call.arguments as? [String: Any] {
          AppDelegate.syncWidgetPayload(args)
        }
        result(true)
      } else if call.method == "syncLiveActivity" {
        if #available(iOS 16.1, *) {
          if let args = call.arguments as? [String: Any] {
            let todayConsumed = args["todayConsumed"] as? Int ?? 0
            let dailyGoal = args["dailyGoal"] as? Int ?? 2000
            let dailyRemaining = args["dailyRemaining"] as? Int ?? max(0, dailyGoal - todayConsumed)
            let percentage = args["percentage"] as? Int ?? 0
            let streakDays = args["streakDays"] as? Int ?? 0
            let mascotType = args["mascotType"] as? String ?? "cat"
            let mascotEmoji = args["mascotEmoji"] as? String ?? "💧"
            let mascotTitle = args["mascotTitle"] as? String ?? ((Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Go Sip") + "!")
            let mascotSubtitle = args["mascotSubtitle"] as? String ?? "Su içmeyi unutma!"
            let widgetTheme = args["widgetTheme"] as? String ?? "ocean"

            HydroLiveActivityManager.shared.startOrUpdateLiveActivity(
              todayConsumed: todayConsumed,
              dailyGoal: dailyGoal,
              dailyRemaining: dailyRemaining,
              percentage: percentage,
              streakDays: streakDays,
              mascotType: mascotType,
              mascotEmoji: mascotEmoji,
              mascotTitle: mascotTitle,
              mascotSubtitle: mascotSubtitle,
              widgetTheme: widgetTheme
            )
          }
        }
        result(true)
      } else if call.method == "endLiveActivity" {
        if #available(iOS 16.1, *) {
          HydroLiveActivityManager.shared.endLiveActivity()
        }
        result(true)
      } else if call.method == "areLiveActivitiesEnabled" {
        if #available(iOS 16.1, *) {
          result(HydroLiveActivityManager.shared.areActivitiesEnabled())
        } else {
          result(false)
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey : Any] = [:]
  ) -> Bool {
    if AppDelegate.handleIncomingUrl(url) {
      return true
    }
    return super.application(app, open: url, options: options)
  }
}
