import Foundation

/// בונה כתובות סרטוני HLS מהנתיב היחסי + כתובת השרת שהוגדרה ב־Config.
enum VideoURLBuilder {
    static func masterURL(relativePath: String) -> URL? {
        URL(string: Config.serverBaseURL + relativePath)
    }

    static func qualityURL(relativeMasterPath: String, quality: String) -> URL? {
        // exercise-assets/<hash>/mobile/playlist.m3u8 -> .../mobile/<quality>/playlist.m3u8
        let variant = relativeMasterPath.replacingOccurrences(
            of: "/mobile/playlist.m3u8", with: "/mobile/\(quality)/playlist.m3u8")
        return URL(string: Config.serverBaseURL + variant)
    }
}
