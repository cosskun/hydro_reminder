import WidgetKit
import SwiftUI
import ImageIO
import Security

// App Group & Shared Keychain identifiers for sharing data with iOS widgets
let appGroupId = "group.com.cosskun.icsene"
// Localized app name (InfoPlist.strings)
let appDisplayName = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Go Sip"
let keychainAccessGroups = [
    "BHYTLHA722.com.cosskun.icsene.shared",
    "BHYTLHA722.com.cosskun.icsene"
]
let keychainService = "com.cosskun.icsene.widgetsync"
let keychainAccount = "hydro_widget_state_v1"

struct WaterWidgetEntry: TimelineEntry {
    let date: Date
    let todayConsumed: Int
    let dailyGoal: Int
    let dailyRemaining: Int
    let percentage: Int
    let preset1: Int
    let preset2: Int
    let preset3: Int
    let streakDays: Int
    let dayLabels: [String]
    let dayStatuses: [Int]
    let mascotEmoji: String
    let mascotTitle: String
    let mascotSubtitle: String
    let preset1Emoji: String
    let preset2Emoji: String
    let preset3Emoji: String
    let widgetTheme: String
    let mascotType: String
    var routineKey: String = ""
}

func loadKeychainPayload() -> [String: Any]? {
    for group in keychainAccessGroups {
        let groupedQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecAttrAccessGroup as String: group,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(groupedQuery as CFDictionary, &item)
        if status == errSecSuccess,
           let data = item as? Data,
           let dict = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
            return dict
        }
    }

    let fallbackQuery: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: keychainService,
        kSecAttrAccount as String: keychainAccount,
        kSecReturnData as String: true,
        kSecMatchLimit as String: kSecMatchLimitOne
    ]
    var fallbackItem: CFTypeRef?
    let fallbackStatus = SecItemCopyMatching(fallbackQuery as CFDictionary, &fallbackItem)
    if fallbackStatus == errSecSuccess,
       let data = fallbackItem as? Data,
       let dict = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
        return dict
    }
    return nil
}

func saveKeychainPayload(_ dict: [String: Any]) {
    guard let jsonData = try? JSONSerialization.data(withJSONObject: dict, options: []) else {
        return
    }
    var savedAny = false
    for group in keychainAccessGroups {
        let groupedQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecAttrAccessGroup as String: group
        ]
        SecItemDelete(groupedQuery as CFDictionary)
        var item = groupedQuery
        item[kSecValueData as String] = jsonData
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        if SecItemAdd(item as CFDictionary, nil) == errSecSuccess {
            savedAny = true
        }
    }
    if !savedAny {
        let fallbackQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(fallbackQuery as CFDictionary)
        var item = fallbackQuery
        item[kSecValueData as String] = jsonData
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(item as CFDictionary, nil)
    }
}

func intValue(from dict: [String: Any]?, prefs: UserDefaults?, key: String, defaultVal: Int) -> Int {
    if let val = dict?[key] as? Int {
        return val
    }
    if let num = dict?[key] as? NSNumber {
        return num.intValue
    }
    if let prefs = prefs, prefs.object(forKey: key) != nil {
        return prefs.integer(forKey: key)
    }
    return defaultVal
}

func stringValue(from dict: [String: Any]?, prefs: UserDefaults?, key: String, defaultVal: String) -> String {
    if let val = dict?[key] as? String, !val.isEmpty {
        return val
    }
    if let val = prefs?.string(forKey: key), !val.isEmpty {
        return val
    }
    return defaultVal
}

// The app stores today's numbers with their date. After midnight they would
// still show yesterday (and Siri would add onto it), so reset them first.
func rollOverToToday() {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd"
    let today = formatter.string(from: Date())

    let prefs = UserDefaults(suiteName: appGroupId)
    var dict = loadKeychainPayload() ?? [:]
    let stored = stringValue(from: dict, prefs: prefs, key: "dataDate", defaultVal: "")
    guard !stored.isEmpty, stored != today, let storedDate = formatter.date(from: stored),
          let todayDate = formatter.date(from: today) else { return }

    let daysPassed = min(max(Calendar.current.dateComponents([.day], from: storedDate, to: todayDate).day ?? 0, 0), 5)
    let goal = intValue(from: dict, prefs: prefs, key: "baseGoal",
                        defaultVal: intValue(from: dict, prefs: prefs, key: "dailyGoal", defaultVal: 2500))

    let oldStatuses = stringValue(from: dict, prefs: prefs, key: "dayStatuses", defaultVal: "0,0,0,0,0")
        .components(separatedBy: ",")
    let statuses = (Array(oldStatuses.dropFirst(daysPassed)) + Array(repeating: "0", count: daysPassed)).suffix(5)

    let dayNames = ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pa"] // Monday first
    let labels = (0..<5).reversed().map { back -> String in
        let day = Calendar.current.date(byAdding: .day, value: -back, to: Date()) ?? Date()
        return dayNames[(Calendar.current.component(.weekday, from: day) + 5) % 7]
    }

    let fresh: [String: Any] = [
        "dataDate": today,
        "todayConsumed": 0,
        "percentage": 0,
        "dailyGoal": goal,
        "dailyRemaining": goal,
        "dayStatuses": statuses.joined(separator: ","),
        "dayLabels": labels.joined(separator: ","),
        // Blank values fall back to the "nothing yet" texts
        "mascotEmoji": "",
        "mascotTitle": "",
        "mascotSubtitle": ""
    ]
    for (key, value) in fresh {
        dict[key] = value
        prefs?.set(value, forKey: key)
    }
    saveKeychainPayload(dict)
}

struct WaterTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> WaterWidgetEntry {
        WaterWidgetEntry(
            date: Date(),
            todayConsumed: 1250,
            dailyGoal: 2500,
            dailyRemaining: 1250,
            percentage: 50,
            preset1: 200,
            preset2: 330,
            preset3: 500,
            streakDays: 2,
            dayLabels: ["Pe", "Cu", "Ct", "Pa", "Pt"],
            dayStatuses: [0, 0, 2, 2, 1],
            mascotEmoji: "😊",
            mascotTitle: appDisplayName + "!",
            mascotSubtitle: "Günün yorgunluğunu taze suyla atalım.",
            preset1Emoji: "🥛",
            preset2Emoji: "🥤",
            preset3Emoji: "🫙",
            widgetTheme: "ocean",
            mascotType: "cat",
            routineKey: ""
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (WaterWidgetEntry) -> Void) {
        rollOverToToday()
        let kcDict = loadKeychainPayload()
        let prefs = UserDefaults(suiteName: appGroupId)
        let entry = buildEntry(for: Date(), kcDict: kcDict, prefs: prefs, lastLog: parseLastLogDate(from: kcDict, prefs: prefs))
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WaterWidgetEntry>) -> Void) {
        let now = Date()
        let calendar = Calendar.current
        rollOverToToday()
        let kcDict = loadKeychainPayload()
        let prefs = UserDefaults(suiteName: appGroupId)
        let last = parseLastLogDate(from: kcDict, prefs: prefs)

        var moments: [Date] = []
        // Times at which widgetRoutineKey can give a different answer
        let changes = [(0, 1), (6, 0), (9, 31), (11, 31), (14, 0), (16, 31), (17, 0), (19, 31), (21, 30)]
        for dayOffset in 0...1 {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: now) else { continue }
            for (hour, minute) in changes {
                if let moment = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) {
                    moments.append(moment)
                }
            }
        }
        if let last = last {
            moments.append(last.addingTimeInterval(45 * 60))
            moments.append(last.addingTimeInterval(210 * 60))
        }
        let horizon = now.addingTimeInterval(24 * 3600)
        let upcoming = moments.filter { $0 > now && $0 < horizon }.sorted()

        let entries = ([now] + upcoming).map { buildEntry(for: $0, kcDict: kcDict, prefs: prefs, lastLog: last) }
        let nextUpdate = calendar.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        let timeline = Timeline(entries: entries, policy: .after(nextUpdate))
        completion(timeline)
    }

    private func parseLastLogDate(from kcDict: [String: Any]?, prefs: UserDefaults?) -> Date? {
        let raw = stringValue(from: kcDict, prefs: prefs, key: "lastLogAt", defaultVal: "")
        guard let millis = Double(raw) else { return nil }
        return Date(timeIntervalSince1970: millis / 1000)
    }

    private func buildEntry(for date: Date = Date(), kcDict: [String: Any]?, prefs: UserDefaults?, lastLog: Date?) -> WaterWidgetEntry {

        // An entry after midnight starts from zero
        let sameDay = Calendar.current.isDate(date, inSameDayAs: Date())
        let consumed = sameDay ? intValue(from: kcDict, prefs: prefs, key: "todayConsumed", defaultVal: 0) : 0
        let goal = intValue(from: kcDict, prefs: prefs, key: "dailyGoal", defaultVal: 2500)
        let remaining = sameDay ? intValue(from: kcDict, prefs: prefs, key: "dailyRemaining", defaultVal: max(goal - consumed, 0)) : goal
        let computedPercent = goal > 0 ? min(Int((Double(consumed) * 100.0) / Double(goal)), 200) : 0
        let percent = sameDay ? intValue(
            from: kcDict,
            prefs: prefs,
            key: "percentage",
            defaultVal: computedPercent
        ) : 0
        let p1 = intValue(from: kcDict, prefs: prefs, key: "preset1", defaultVal: 200)
        let p2 = intValue(from: kcDict, prefs: prefs, key: "preset2", defaultVal: 330)
        let p3 = intValue(from: kcDict, prefs: prefs, key: "preset3", defaultVal: 500)
        let streak = intValue(from: kcDict, prefs: prefs, key: "streakDays", defaultVal: consumed > 0 ? 1 : 0)

        let rawLabels = stringValue(from: kcDict, prefs: prefs, key: "dayLabels", defaultVal: "Pe,Cu,Ct,Pa,Pt")
        let labels = rawLabels.components(separatedBy: ",")
        let finalLabels = labels.count == 5 ? labels : ["Pe", "Cu", "Ct", "Pa", "Pt"]

        let rawStatuses = stringValue(from: kcDict, prefs: prefs, key: "dayStatuses", defaultVal: "0,0,0,0,0")
        let statuses = rawStatuses.components(separatedBy: ",").map { Int($0) ?? 0 }
        let finalStatuses = statuses.count == 5 ? statuses : [0, 0, 0, 0, (consumed > 0 ? 1 : 0)]

        let statusEmoji: String
        let statusTitle: String
        let statusSub: String
        if percent >= 100 {
            statusEmoji = "🥳"
            statusTitle = "İşte bu, şampiyon!"
            statusSub = "Tebrikler! Günlük su hedefini tamamladın!"
        } else if percent >= 70 {
            statusEmoji = "😎"
            statusTitle = "Neredeyse tamamladın!"
            statusSub = "Enerjin tam yerinde, zirve çok yakın."
        } else if percent >= 35 {
            statusEmoji = "😊"
            statusTitle = "Harika gidiyorsun!"
            statusSub = "Vücudun sana teşekkür ediyor."
        } else if percent > 0 {
            statusEmoji = "🙂"
            statusTitle = "İlk adımı attın!"
            statusSub = "Yavaş yavaş hedefe ilerliyorsun."
        } else {
            statusEmoji = "🥱"
            statusTitle = "Güne susuz başladın!"
            statusSub = "Hemen bir bardak su al."
        }

        let syncedEmoji = stringValue(from: kcDict, prefs: prefs, key: "mascotEmoji", defaultVal: statusEmoji)
        let finalEmoji = syncedEmoji.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? statusEmoji : syncedEmoji
        let syncedTitle = stringValue(from: kcDict, prefs: prefs, key: "mascotTitle", defaultVal: "")
        let finalTitle: String
        let finalSub: String
        if !syncedTitle.isEmpty {
            finalTitle = syncedTitle
            finalSub = stringValue(from: kcDict, prefs: prefs, key: "mascotSubtitle", defaultVal: statusSub)
        } else {
            let rawSub = stringValue(from: kcDict, prefs: prefs, key: "mascotSubtitle", defaultVal: statusSub)
            let parts = rawSub.components(separatedBy: " • ")
            if parts.count >= 2 {
                finalTitle = parts[0]
                finalSub = parts[1]
            } else {
                finalTitle = statusTitle
                finalSub = rawSub
            }
        }

        let p1Emoji = stringValue(from: kcDict, prefs: prefs, key: "preset1Emoji", defaultVal: "🥛")
        let p2Emoji = stringValue(from: kcDict, prefs: prefs, key: "preset2Emoji", defaultVal: "🥤")
        let p3Emoji = stringValue(from: kcDict, prefs: prefs, key: "preset3Emoji", defaultVal: "🫙")
        let widgetTheme = stringValue(from: kcDict, prefs: prefs, key: "widgetTheme", defaultVal: "ocean")
        let mascotType = stringValue(from: kcDict, prefs: prefs, key: "mascotType", defaultVal: "cat")

        let routineKey = widgetRoutineKey(percent: percent, streak: streak, lastLog: lastLog, date: date)
        var title = finalTitle
        var subtitle = finalSub
        let rawTexts = stringValue(from: kcDict, prefs: prefs, key: "routineTexts", defaultVal: "")
        if let data = rawTexts.data(using: .utf8),
           let texts = try? JSONSerialization.jsonObject(with: data) as? [String: [String]],
           let text = texts[routineKey], text.count == 2 {
            title = text[0]
            subtitle = text[1]
        }

        return WaterWidgetEntry(
            date: date,
            todayConsumed: consumed,
            dailyGoal: goal > 0 ? goal : 2500,
            dailyRemaining: remaining >= 0 ? remaining : 0,
            percentage: percent,
            preset1: p1 > 0 ? p1 : 200,
            preset2: p2 > 0 ? p2 : 330,
            preset3: p3 > 0 ? p3 : 500,
            streakDays: streak,
            dayLabels: finalLabels,
            dayStatuses: finalStatuses,
            mascotEmoji: finalEmoji,
            mascotTitle: title,
            mascotSubtitle: subtitle,
            preset1Emoji: p1Emoji,
            preset2Emoji: p2Emoji,
            preset3Emoji: p3Emoji,
            widgetTheme: widgetTheme,
            mascotType: mascotType,
            routineKey: routineKey
        )
    }
}

// Reusable Water Progress Bar (Su Barı)
struct HydroWaterProgressBar: View {
    let percentage: Int
    var height: CGFloat = 7

    var body: some View {
        GeometryReader { geo in
            let clamped = CGFloat(min(max(percentage, 0), 100)) / 100.0
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.black.opacity(0.24))
                    .frame(height: height)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.73, green: 0.90, blue: 0.99),
                                Color.white
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(clamped * geo.size.width, percentage > 0 ? height : 0), height: height)
            }
        }
        .frame(height: height)
    }
}

// Dynamic theme gradients based on hydration percentage and selected theme
private func widgetCardGradient(for percentage: Int, theme: String = "ocean") -> LinearGradient {
    switch theme {
    case "glass":
        return LinearGradient(
            colors: [
                Color(red: 0.06, green: 0.09, blue: 0.16), // #0F172A
                Color(red: 0.12, green: 0.16, blue: 0.23), // #1E293B
                Color(red: 0.20, green: 0.25, blue: 0.33)  // #334155
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case "cat":
        return LinearGradient(
            colors: [
                Color(red: 0.22, green: 0.10, blue: 0.42), // #381A6B
                Color(red: 0.48, green: 0.23, blue: 0.93), // #7C3AED
                Color(red: 0.92, green: 0.28, blue: 0.60)  // #EC4899
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case "dog":
        return LinearGradient(
            colors: [
                Color(red: 0.45, green: 0.24, blue: 0.05), // #733D0D
                Color(red: 0.85, green: 0.47, blue: 0.02), // #D97706
                Color(red: 0.98, green: 0.75, blue: 0.14)  // #FBBF24
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case "penguin":
        return LinearGradient(
            colors: [
                Color(red: 0.01, green: 0.28, blue: 0.45), // #024773
                Color(red: 0.01, green: 0.52, blue: 0.78), // #0284C7
                Color(red: 0.08, green: 0.72, blue: 0.65)  // #14B8A6
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case "panda":
        return LinearGradient(
            colors: [
                Color(red: 0.02, green: 0.28, blue: 0.20), // #054733
                Color(red: 0.02, green: 0.59, blue: 0.41), // #059669
                Color(red: 0.52, green: 0.80, blue: 0.09)  // #84CC16
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case "squirrel":
        return LinearGradient(
            colors: [
                Color(red: 0.46, green: 0.18, blue: 0.03), // #752E08
                Color(red: 0.92, green: 0.35, blue: 0.05), // #EA580C
                Color(red: 0.98, green: 0.60, blue: 0.15)  // #F97316
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case "neon":
        return LinearGradient(
            colors: [
                Color(red: 0.18, green: 0.01, blue: 0.29), // #2E0249
                Color(red: 0.34, green: 0.04, blue: 0.34), // #570A57
                Color(red: 0.66, green: 0.06, blue: 0.47)  // #A91079
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case "emerald":
        return LinearGradient(
            colors: [
                Color(red: 0.02, green: 0.31, blue: 0.23), // #064E3B
                Color(red: 0.02, green: 0.47, blue: 0.34), // #047857
                Color(red: 0.06, green: 0.73, blue: 0.51)  // #10B981
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    case "ocean":
        fallthrough
    default:
        if percentage >= 100 {
            return LinearGradient(
                colors: [
                    Color(red: 0.00, green: 0.34, blue: 0.61), // #01579B
                    Color(red: 0.01, green: 0.53, blue: 0.82), // #0288D1
                    Color(red: 0.25, green: 0.77, blue: 1.00)  // #40C4FF
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else if percentage >= 75 {
            return LinearGradient(
                colors: [
                    Color(red: 0.01, green: 0.47, blue: 0.74), // #0277BD
                    Color(red: 0.01, green: 0.61, blue: 0.90), // #039BE5
                    Color(red: 0.22, green: 0.74, blue: 0.97)  // #38BDF8
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else if percentage >= 25 {
            return LinearGradient(
                colors: [
                    Color(red: 0.01, green: 0.41, blue: 0.63), // #0369A1
                    Color(red: 0.01, green: 0.53, blue: 0.82), // #0288D1
                    Color(red: 0.16, green: 0.71, blue: 0.96)  // #29B6F6
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.35, blue: 0.52), // #075985
                    Color(red: 0.01, green: 0.52, blue: 0.78), // #0284C7
                    Color(red: 0.22, green: 0.74, blue: 0.97)  // #38BDF8
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

private final class MascotImageCache {
    static var cachedImage: UIImage?
    static var cachedBase64Hash: Int?
}

// Picks the mascot picture for the time of day, so the widget keeps changing
// while the app is closed. Keep the rules in step with WidgetMascot.kt and
// MascotResolver in Dart.
func widgetRoutineKey(percent: Int, streak: Int, lastLog: Date?, date: Date) -> String {
    let calendar = Calendar.current
    let minutes = calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    var sinceLast: Int? = nil
    if let last = lastLog, calendar.isDate(last, inSameDayAs: date) {
        sinceLast = Int(date.timeIntervalSince(last) / 60)
    }

    if minutes >= 21 * 60 + 30 || minutes < 6 * 60 { return "bedtime" }

    let slump = minutes >= 14 * 60 && minutes <= 16 * 60 + 30
    let daytime = minutes >= 9 * 60 && minutes < 22 * 60
    let longDry = daytime && (sinceLast ?? 0) >= 210

    if percent >= 100 {
        if let since = sinceLast, since < 45 { return "goal_reached" }
        if longDry { return "thirsty" }
        if slump { return "afternoon_slump" }
        if minutes >= 17 * 60 && minutes < 19 * 60 + 30 { return "workout" }
        if minutes >= 19 * 60 + 30 { return "evening" }
        return streak >= 3 ? "streak_fire" : "goal_reached"
    }

    // Nothing drunk by the afternoon: nag
    if percent <= 0 && minutes >= 14 * 60 { return "thirsty" }
    if longDry && percent < 70 { return "thirsty" }
    if slump && percent < 50 { return "afternoon_slump" }
    if streak >= 3 && percent >= 75 { return "streak_fire" }

    if minutes <= 9 * 60 + 30 { return "morning" }
    if minutes <= 11 * 60 + 30 { return percent < 25 ? "morning" : "work_focus" }
    if minutes < 14 * 60 { return "lunch" }
    if minutes <= 16 * 60 + 30 { return "afternoon_slump" }
    if minutes <= 19 * 60 + 30 { return "workout" }
    return "evening"
}

private let routineImageCache: NSCache<NSString, UIImage> = {
    let cache = NSCache<NSString, UIImage>()
    cache.countLimit = 3
    return cache
}()

// The pictures ship inside the host app's Flutter assets (Runner.app holds this
// extension under PlugIns/). Decoded as thumbnails to stay within widget memory.
private func bundledMascotImage(mascot: String, routine: String) -> UIImage? {
    let name = "\(mascot)_\(routine)"
    if let cached = routineImageCache.object(forKey: name as NSString) { return cached }
    let url = Bundle.main.bundleURL
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("Frameworks/App.framework/flutter_assets/assets/mascots/\(name).png")
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceThumbnailMaxPixelSize: 320
    ]
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else { return nil }
    let image = UIImage(cgImage: thumbnail)
    routineImageCache.setObject(image, forKey: name as NSString)
    return image
}

func getSharedMascotImage(mascot: String = "", routine: String = "") -> UIImage? {
    if !mascot.isEmpty, !routine.isEmpty,
       let image = bundledMascotImage(mascot: mascot, routine: routine) {
        return image
    }
    if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) {
        let fileURL = containerURL.appendingPathComponent("widget_mascot.png")
        if let data = try? Data(contentsOf: fileURL), let img = UIImage(data: data) {
            return img
        }
    }
    if let prefs = UserDefaults(suiteName: appGroupId),
       let b64 = prefs.string(forKey: "mascotBase64"), !b64.isEmpty {
        let hash = b64.hashValue
        if MascotImageCache.cachedBase64Hash == hash, let cached = MascotImageCache.cachedImage {
            return cached
        }
        if let data = Data(base64Encoded: b64), let img = UIImage(data: data) {
            MascotImageCache.cachedBase64Hash = hash
            MascotImageCache.cachedImage = img
            return img
        }
    }
    if let kc = loadKeychainPayload(),
       let b64 = kc["mascotBase64"] as? String, !b64.isEmpty {
        let hash = b64.hashValue
        if MascotImageCache.cachedBase64Hash == hash, let cached = MascotImageCache.cachedImage {
            return cached
        }
        if let data = Data(base64Encoded: b64), let img = UIImage(data: data) {
            MascotImageCache.cachedBase64Hash = hash
            MascotImageCache.cachedImage = img
            return img
        }
    }
    return nil
}

struct MascotWidgetView: View {
    let entry: WaterWidgetEntry
    let size: CGFloat

    var body: some View {
        if let uiImage = getSharedMascotImage(mascot: entry.mascotType, routine: entry.routineKey) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
        } else {
            Text(entry.mascotEmoji)
                .font(.system(size: size * 0.72))
        }
    }
}

// Square Mascot Card with smooth continuous oval corners (Duolingo Style)
struct MascotSquareCardView: View {
    let entry: WaterWidgetEntry
    let size: CGFloat
    var cornerRadius: CGFloat = 22

    var body: some View {
        ZStack {
            if let uiImage = getSharedMascotImage(mascot: entry.mascotType, routine: entry.routineKey) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(0.18))
                    .frame(width: size, height: size)
                    .overlay(
                        Text(entry.mascotEmoji)
                            .font(.system(size: size * 0.48))
                    )
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.22), lineWidth: 1.2)
        )
        .shadow(color: Color.black.opacity(0.22), radius: 4, x: 0, y: 2)
    }
}

// Hero Full-Scale Mascot Display (Duolingo Style - Large, Crisp, Unclipped)
struct MascotHeroView: View {
    let entry: WaterWidgetEntry
    var height: CGFloat? = nil
    var width: CGFloat? = nil

    var body: some View {
        if let uiImage = getSharedMascotImage(mascot: entry.mascotType, routine: entry.routineKey) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .frame(width: width, height: height)
        } else {
            Text(entry.mascotEmoji)
                .font(.system(size: (height ?? 70) * 0.65))
        }
    }
}

// 1. Streak, Mascot, Water Bar & 5-Day Checkmark Widget
struct WaterProgressWidgetEntryView: View {
    var entry: WaterWidgetEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text("🔥 \(entry.streakDays) gün")
                        .font(.system(size: 12, weight: .heavy))
                    Spacer()
                    Text("%\(entry.percentage) \(entry.mascotEmoji)")
                        .font(.system(size: 11, weight: .bold))
                }
                Text("\(entry.todayConsumed) / \(entry.dailyGoal) ml")
                    .font(.caption2)
                ProgressView(value: min(Double(entry.percentage), 100.0), total: 100.0)
                    .tint(.cyan)
            }
        case .systemSmall:
            // Duolingo Style Mascot Hero Widget (Small 2x2 - Full Bleed Square)
            GeometryReader { geo in
                ZStack {
                    // 1. Full-Bleed Mascot Illustration Covering the Entire Square Widget
                    if let uiImage = getSharedMascotImage(mascot: entry.mascotType, routine: entry.routineKey) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    } else {
                        // Fallback theme gradient + centered emoji
                        widgetCardGradient(for: entry.percentage, theme: entry.widgetTheme)
                        Text(entry.mascotEmoji)
                            .font(.system(size: geo.size.width * 0.45))
                    }

                    // 2. Floating Frosted Glass Duolingo Pills (never covers character face)
                    VStack(alignment: .leading, spacing: 0) {
                        // Top Badges: Streak 🔥 on left, % on right
                        HStack {
                            HStack(spacing: 3) {
                                Text("🔥")
                                    .font(.system(size: 13))
                                Text("\(entry.streakDays)")
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(Color.black.opacity(0.42))
                            .clipShape(Capsule())
                            .shadow(color: Color.black.opacity(0.28), radius: 3, x: 0, y: 1.5)

                            Spacer()

                            HStack(spacing: 3) {
                                Text("💧")
                                    .font(.system(size: 9))
                                Text("%\(entry.percentage)")
                                    .font(.system(size: 11.5, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(Color.black.opacity(0.42))
                            .clipShape(Capsule())
                            .shadow(color: Color.black.opacity(0.28), radius: 3, x: 0, y: 1.5)
                        }
                        .padding(.horizontal, 10)
                        .padding(.top, 10)

                        Spacer()

                        // Bottom Info Card: Mascot Title + Current/Goal ml
                        VStack(alignment: .leading, spacing: 2) {
                            if !entry.mascotTitle.isEmpty {
                                Text(entry.mascotTitle)
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                    .shadow(color: Color.black.opacity(0.65), radius: 2, x: 0, y: 1)
                            }
                            Text("\(entry.todayConsumed) / \(entry.dailyGoal) ml")
                                .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                                .foregroundColor(.white.opacity(0.95))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4.5)
                        .background(Color.black.opacity(0.46))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .shadow(color: Color.black.opacity(0.28), radius: 3, x: 0, y: 1.5)
                        .padding(.horizontal, 10)
                        .padding(.bottom, 10)
                    }
                }
            }
            .widgetURL(URL(string: "hydroreminder://open"))
        default:
            // Medium Card (4x2) with Streak, Water Progress Bar, 5-Day Checkmarks & Square Mascot Card
            GeometryReader { geo in
                let mascotSize = geo.size.height
                HStack(spacing: 10) {
                    // Left Column: Stats, Slogans & Actions
                    VStack(alignment: .leading, spacing: 4) {
                        // Streak + Progress Pill
                        HStack(spacing: 6) {
                            HStack(spacing: 3) {
                                Text("🔥")
                                    .font(.system(size: 15))
                                Text("\(entry.streakDays) gün")
                                    .font(.system(size: 15.5, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            Text("💧 %\(entry.percentage)")
                                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(Color.black.opacity(0.24))
                                .foregroundColor(.white)
                                .clipShape(Capsule())
                        }

                        // Slogan Title & Subtitle (Clean & Large)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(entry.mascotTitle)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .lineLimit(1)
                            if !entry.mascotSubtitle.isEmpty {
                                Text(entry.mascotSubtitle)
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .foregroundColor(Color.white.opacity(0.90))
                                    .lineLimit(1)
                            }
                        }

                        // Live Water Progress Bar (Su Barı)
                        HydroWaterProgressBar(percentage: entry.percentage, height: 6)

                        // 5-Day Checkmark Row
                        HStack(spacing: 5) {
                            ForEach(0..<5, id: \.self) { idx in
                                let isDone = entry.dayStatuses[idx] > 0
                                VStack(spacing: 1) {
                                    Text(entry.dayLabels[idx])
                                        .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                        .foregroundColor(Color.white.opacity(0.85))
                                    ZStack {
                                        Circle()
                                            .fill(isDone ? Color.white.opacity(0.95) : Color.black.opacity(0.22))
                                            .frame(width: 17, height: 17)
                                        Text(isDone ? "✓" : "•")
                                            .font(.system(size: 9, weight: .black))
                                            .foregroundColor(
                                                isDone
                                                    ? Color(red: 0.01, green: 0.41, blue: 0.63)
                                                    : Color.white.opacity(0.50)
                                            )
                                    }
                                }
                            }
                        }

                        // Quick 1-Tap Water Buttons
                        HStack(spacing: 5) {
                            Link(destination: URL(string: "hydroreminder://log?amount=\(entry.preset1)")!) {
                                Text("\(entry.preset1Emoji) +\(entry.preset1)")
                                    .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3.5)
                                    .background(Color.white.opacity(0.95))
                                    .foregroundColor(Color(red: 0.01, green: 0.41, blue: 0.63))
                                    .cornerRadius(7)
                            }
                            Link(destination: URL(string: "hydroreminder://log?amount=\(entry.preset2)")!) {
                                Text("\(entry.preset2Emoji) +\(entry.preset2)")
                                    .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3.5)
                                    .background(Color.white.opacity(0.24))
                                    .foregroundColor(.white)
                                    .cornerRadius(7)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // Right Column: Square Mascot Card with smooth oval/rounded corners
                    // Occupies as much space as a square widget!
                    ZStack(alignment: .bottom) {
                        MascotSquareCardView(entry: entry, size: mascotSize, cornerRadius: 22)

                        // Bottom info pill: Current / Daily Goal
                        Text("\(entry.todayConsumed) / \(entry.dailyGoal) ml")
                            .font(.system(size: 9.5, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.black.opacity(0.48))
                            .clipShape(Capsule())
                            .shadow(color: Color.black.opacity(0.25), radius: 2, y: 1)
                            .padding(.bottom, 6)
                    }
                    .frame(width: mascotSize, height: mascotSize)
                }
            }
            .padding(11)
            .widgetURL(URL(string: "hydroreminder://open"))
        }
    }
}

// 2. Interactive Quick Log Bar Widget (Vibrant Ocean Style)
struct WaterQuickLogWidgetEntryView: View {
    var entry: WaterWidgetEntry

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("🔥 \(entry.streakDays) gün · ⚡ Hızlı Su Ekle")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Spacer()
                Text("\(entry.mascotEmoji) \(entry.todayConsumed)/\(entry.dailyGoal) ml (%\(entry.percentage))")
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .foregroundColor(Color.white.opacity(0.95))
            }

            HydroWaterProgressBar(percentage: entry.percentage, height: 6)

            HStack(spacing: 8) {
                Link(destination: URL(string: "hydroreminder://log?amount=\(entry.preset1)")!) {
                    VStack(spacing: 3) {
                        Text(entry.preset1Emoji).font(.title2)
                        Text("+\(entry.preset1) ml")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundColor(Color(red: 0.01, green: 0.41, blue: 0.63))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.95))
                    .cornerRadius(14)
                }

                Link(destination: URL(string: "hydroreminder://log?amount=\(entry.preset2)")!) {
                    VStack(spacing: 3) {
                        Text(entry.preset2Emoji).font(.title2)
                        Text("+\(entry.preset2) ml")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundColor(Color(red: 0.01, green: 0.41, blue: 0.63))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.95))
                    .cornerRadius(14)
                }

                Link(destination: URL(string: "hydroreminder://log?amount=\(entry.preset3)")!) {
                    VStack(spacing: 3) {
                        Text(entry.preset3Emoji).font(.title2)
                        Text("+\(entry.preset3) ml")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundColor(Color(red: 0.01, green: 0.41, blue: 0.63))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.95))
                    .cornerRadius(14)
                }
            }
        }
        .padding(11)
        .widgetURL(URL(string: "hydroreminder://open"))
    }
}

// 3. Mini Mascot & Circular Lock Screen Widget
struct WaterMiniWidgetEntryView: View {
    var entry: WaterWidgetEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                Circle()
                    .stroke(lineWidth: 4)
                    .opacity(0.3)
                    .foregroundColor(.cyan)
                Circle()
                    .trim(from: 0.0, to: CGFloat(min(Double(entry.percentage) / 100.0, 1.0)))
                    .stroke(style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    .foregroundColor(.cyan)
                    .rotationEffect(Angle(degrees: 270.0))
                VStack(spacing: 0) {
                    MascotWidgetView(entry: entry, size: 14)
                    Text("%\(entry.percentage)").font(.system(size: 10, weight: .black))
                }
            }
        case .accessoryInline:
            Label("🔥\(entry.streakDays)g · Su %\(entry.percentage) (\(entry.dailyRemaining) ml kalan)", systemImage: "drop.fill")
        default:
            // .systemSmall: Full-Bleed Mascot Square with Floating Action Pill
            GeometryReader { geo in
                ZStack {
                    // Full-Bleed Mascot Illustration
                    if let uiImage = getSharedMascotImage(mascot: entry.mascotType, routine: entry.routineKey) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    } else {
                        widgetCardGradient(for: entry.percentage, theme: entry.widgetTheme)
                        Text(entry.mascotEmoji)
                            .font(.system(size: geo.size.width * 0.45))
                    }

                    // Floating Badges & 1-Tap Quick Log Button
                    VStack(spacing: 0) {
                        HStack {
                            HStack(spacing: 3) {
                                Text("🔥")
                                    .font(.system(size: 13))
                                Text("\(entry.streakDays)")
                                    .font(.system(size: 14, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(Color.black.opacity(0.40))
                            .clipShape(Capsule())
                            .shadow(color: Color.black.opacity(0.25), radius: 3, x: 0, y: 1.5)

                            Spacer()

                            HStack(spacing: 3) {
                                Text("💧")
                                    .font(.system(size: 9))
                                Text("%\(entry.percentage)")
                                    .font(.system(size: 11.5, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3.5)
                            .background(Color.black.opacity(0.40))
                            .clipShape(Capsule())
                            .shadow(color: Color.black.opacity(0.25), radius: 3, x: 0, y: 1.5)
                        }
                        .padding(.horizontal, 10)
                        .padding(.top, 10)

                        Spacer()

                        // 1-Tap Quick Add Button
                        Link(destination: URL(string: "hydroreminder://log?amount=\(entry.preset1)")!) {
                            HStack(spacing: 4) {
                                Text(entry.preset1Emoji)
                                    .font(.system(size: 12))
                                Text("+\(entry.preset1) ml")
                                    .font(.system(size: 11.5, weight: .heavy, design: .rounded))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5.5)
                            .background(Color.white.opacity(0.95))
                            .foregroundColor(Color(red: 0.01, green: 0.41, blue: 0.63))
                            .clipShape(Capsule())
                            .shadow(color: Color.black.opacity(0.28), radius: 3, y: 1.5)
                        }
                        .padding(.bottom, 10)
                    }
                }
            }
            .widgetURL(URL(string: "hydroreminder://open"))
        }
    }
}

extension View {
    @ViewBuilder
    func widgetBackground(_ backgroundView: some View) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            containerBackground(for: .widget) {
                backgroundView
            }
        } else {
            background(backgroundView)
        }
    }
}

extension WidgetConfiguration {
    func safeContentMarginsDisabled() -> some WidgetConfiguration {
        if #available(iOSApplicationExtension 17.0, *) {
            return self.contentMarginsDisabled()
        } else {
            return self
        }
    }
}

// Widget Configurations
struct WaterProgressWidget: Widget {
    let kind: String = "WaterProgressWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WaterTimelineProvider()) { entry in
            WaterProgressWidgetEntryView(entry: entry)
                .widgetBackground(widgetCardGradient(for: entry.percentage, theme: entry.widgetTheme))
        }
        .configurationDisplayName("🔥 \(appDisplayName) Seri & Maskot")
        .description("Günlük seri, su barı, 5 günlük su takvimi, canlı maskot ve hızlı su ekleme.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
        .safeContentMarginsDisabled()
    }
}

struct WaterQuickLogWidget: Widget {
    let kind: String = "WaterQuickLogWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WaterTimelineProvider()) { entry in
            WaterQuickLogWidgetEntryView(entry: entry)
                .widgetBackground(widgetCardGradient(for: entry.percentage, theme: entry.widgetTheme))
        }
        .configurationDisplayName("⚡ Hızlı Su Ekleme Barı")
        .description("Bardak veya şişe sembolüne basarak tek dokunuşla su içtiğinizi kaydedin.")
        .supportedFamilies([.systemMedium])
        .safeContentMarginsDisabled()
    }
}

struct WaterMiniWidget: Widget {
    let kind: String = "WaterMiniWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WaterTimelineProvider()) { entry in
            WaterMiniWidgetEntryView(entry: entry)
                .widgetBackground(widgetCardGradient(for: entry.percentage, theme: entry.widgetTheme))
        }
        .configurationDisplayName("💧 Mini Maskot & Kilit Ekranı")
        .description("Ana ekran ve kilit ekranı için emojili mini maskot ve su barı.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryInline])
        .safeContentMarginsDisabled()
    }
}

#if canImport(ActivityKit)
import ActivityKit

@available(iOS 16.1, *)
struct HydroLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HydroLiveActivityAttributes.self) { context in
            // Lock screen / Banner Presentation (Vibrant Duolingo Gamified Card)
            ZStack {
                // 1. Mascot Theme Gradient
                widgetCardGradient(for: context.state.percentage, theme: context.state.widgetTheme)

                // 2. High-contrast glassy shadow tint for maximum outdoor legibility
                Color.black.opacity(0.18)

                // 3. Main Content Row
                HStack(alignment: .center, spacing: 14) {
                    // Left Column: Gamified Badges, Bold Progress & Motivational Dialogue
                    VStack(alignment: .leading, spacing: 6) {
                        // Top Badges: Streak Pill + Progress Percentage Pill
                        HStack(spacing: 6) {
                            HStack(spacing: 4) {
                                Text("🔥")
                                    .font(.system(size: 11))
                                Text("\(context.state.streakDays) GÜN SERİ")
                                    .font(.system(size: 10.5, weight: .black))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Color.black.opacity(0.38))
                            .clipShape(Capsule())

                            HStack(spacing: 3) {
                                Text("💧")
                                    .font(.system(size: 10))
                                Text("%\(context.state.percentage)")
                                    .font(.system(size: 10.5, weight: .black))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Color.white.opacity(0.24))
                            .clipShape(Capsule())

                            Spacer()
                        }

                        // Consumed / Goal Numbers
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(context.state.todayConsumed)")
                                .font(.system(size: 24, weight: .heavy, design: .rounded))
                                .foregroundColor(.white)
                            Text("/ \(context.state.dailyGoal) ml")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(Color.white.opacity(0.85))
                        }

                        // Glowing Water Progress Bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.25))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.white, Color(red: 0.3, green: 0.85, blue: 1.0)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(geo.size.width * CGFloat(min(context.state.percentage, 100)) / 100.0, 8))
                                    .shadow(color: Color.cyan.opacity(0.8), radius: 3, x: 0, y: 0)
                            }
                        }
                        .frame(height: 8)

                        // Mascot Dialogue / Slogan
                        Text(context.state.mascotSubtitle)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.92))
                            .lineLimit(1)
                    }

                    // Right Column: Mascot Illustration Hero Art (Duolingo Style)
                    ZStack {
                        if let uiImage = getSharedMascotImage() {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 78, height: 78)
                                .shadow(color: Color.black.opacity(0.35), radius: 6, x: 0, y: 3)
                        } else {
                            Text(context.state.mascotEmoji)
                                .font(.system(size: 54))
                                .shadow(color: Color.black.opacity(0.3), radius: 4, x: 0, y: 2)
                        }
                    }
                    .frame(width: 82, height: 82)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .widgetURL(URL(string: "hydroreminder://log?amount=250"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        if let uiImage = getSharedMascotImage() {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 36, height: 36)
                                .clipShape(Circle())
                        } else {
                            Text(context.state.mascotEmoji)
                                .font(.system(size: 26))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("🔥 \(context.state.streakDays)g Seri")
                                .font(.system(size: 12, weight: .black))
                                .foregroundColor(.orange)
                            Text("\(context.state.todayConsumed) ml")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("%\(context.state.percentage)")
                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                            .foregroundColor(.cyan)
                        Text("Hedef: \(context.state.dailyGoal) ml")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(Color.white.opacity(0.7))
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.2))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.cyan, Color.blue],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(geo.size.width * CGFloat(min(context.state.percentage, 100)) / 100.0, 8))
                            }
                        }
                        .frame(height: 7)

                        HStack {
                            Text(context.state.mascotSubtitle)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(Color.white.opacity(0.85))
                                .lineLimit(1)
                            Spacer()
                            Text("💧 \(appDisplayName)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.cyan)
                        }
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                HStack(spacing: 3) {
                    Text(context.state.mascotEmoji)
                        .font(.system(size: 12))
                    Text("🔥\(context.state.streakDays)")
                        .font(.system(size: 11, weight: .black))
                        .foregroundColor(.orange)
                }
            } compactTrailing: {
                Text("%\(context.state.percentage)")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundColor(.cyan)
            } minimal: {
                Text(context.state.mascotEmoji)
                    .font(.system(size: 12))
            }
            .widgetURL(URL(string: "hydroreminder://log?amount=250"))
        }
    }
}
#endif

@main
struct HydroWidgetsBundle: WidgetBundle {
    var body: some Widget {
        WaterProgressWidget()
        WaterQuickLogWidget()
        WaterMiniWidget()
        #if canImport(ActivityKit)
        if #available(iOS 16.1, *) {
            HydroLiveActivityWidget()
        }
        #endif
    }
}
