import Foundation

/// הגדרות מרכזיות של Gymmi.
/// הסרטונים מוגשים כרגע מ־GitHub (ריפו ציבורי ehindy/gymmi, תיקיית exercise-assets).
/// כשתקים שרת משלך, החלף את כתובת הבסיס כאן או מתוך מסך הפרופיל באפליקציה.
enum Config {
    /// כתובת הבסיס של שרת הסרטונים. אפשר גם לשנות מתוך מסך הפרופיל באפליקציה.
    static let defaultServerBaseURL = "https://raw.githubusercontent.com/ehindy/gymmi/main/"

    static var serverBaseURL: String {
        let saved = UserDefaults.standard.string(forKey: "serverBaseURL") ?? ""
        let base = saved.isEmpty ? defaultServerBaseURL : saved
        return base.hasSuffix("/") ? base : base + "/"
    }

    static var isServerConfigured: Bool {
        !serverBaseURL.contains("YOUR-SERVER")
    }
}
