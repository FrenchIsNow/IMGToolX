import Foundation

enum RegexPatterns {
    static let imageExtGroup = "(?:png|jpe?g|webp|svg|gif|avif|ico)"

    // src="path/to/image.png" or src='...' or src={"/path/image.png"}
    static let htmlSrcPattern = #"src\s*=\s*["'{]([^"'{}\s]+\.(?:png|jpe?g|webp|svg|gif|avif|ico))"#

    // url("path/to/image.png") or url('...') or url(...)
    static let cssUrlPattern = #"url\(\s*["']?([^"')\s]+\.(?:png|jpe?g|webp|svg|gif|avif|ico))["']?\s*\)"#

    // import varName from "./path/image.png"
    static let jsImportPattern = #"import\s+\w+\s+from\s+["']([^"']+\.(?:png|jpe?g|webp|svg|gif|avif|ico))["']"#

    // require("./path/image.png")
    static let jsRequirePattern = #"require\(\s*["']([^"']+\.(?:png|jpe?g|webp|svg|gif|avif|ico))["']\s*\)"#

    static func allPatterns() -> [(pattern: String, type: CodeReference.ReferenceType)] {
        [
            (htmlSrcPattern, .htmlSrc),
            (cssUrlPattern, .cssUrl),
            (jsImportPattern, .jsImport),
            (jsRequirePattern, .jsRequire)
        ]
    }
}
