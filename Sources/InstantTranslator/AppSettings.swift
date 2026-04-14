import Foundation

class AppSettings {
    static let shared = AppSettings()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let targetLanguage = "targetLanguage"
        static let overlayTriggerEnabled = "overlayTriggerEnabled"
        static let overlayDismissDelay = "overlayDismissDelay"
    }

    var targetLanguage: String {
        get { defaults.string(forKey: Keys.targetLanguage) ?? LanguageCatalog.defaultTargetLanguage }
        set { defaults.set(newValue, forKey: Keys.targetLanguage) }
    }

    var overlayTriggerEnabled: Bool {
        get {
            if defaults.object(forKey: Keys.overlayTriggerEnabled) == nil {
                return true
            }

            return defaults.bool(forKey: Keys.overlayTriggerEnabled)
        }
        set { defaults.set(newValue, forKey: Keys.overlayTriggerEnabled) }
    }

    var overlayDismissDelay: TimeInterval {
        get {
            let value = defaults.double(forKey: Keys.overlayDismissDelay)
            return value > 0 ? value : 12.0
        }
        set { defaults.set(newValue, forKey: Keys.overlayDismissDelay) }
    }
}
