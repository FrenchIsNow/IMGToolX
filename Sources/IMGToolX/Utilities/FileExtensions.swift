import Foundation

enum FileExtensions {
    static let imageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "webp", "svg", "gif", "avif", "ico"
    ]

    static let codeExtensions: Set<String> = [
        "html", "htm", "tsx", "jsx", "js", "ts", "css", "scss",
        "less", "vue", "svelte", "astro", "mdx", "md"
    ]

    static let excludedDirectories: Set<String> = [
        "node_modules", ".next", ".nuxt", ".git", ".svn",
        "dist", "build", ".cache", ".output", "coverage",
        "__pycache__", ".DS_Store", ".vercel", ".turbo"
    ]

    static func isImage(_ ext: String) -> Bool {
        imageExtensions.contains(ext.lowercased())
    }

    static func isCode(_ ext: String) -> Bool {
        codeExtensions.contains(ext.lowercased())
    }

    static func isExcludedDirectory(_ name: String) -> Bool {
        excludedDirectories.contains(name)
    }
}
