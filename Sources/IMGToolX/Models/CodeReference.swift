import Foundation

struct CodeReference: Identifiable {
    let id = UUID()
    let fileURL: URL
    let relativeFilePath: String
    let lineNumber: Int
    let matchedPath: String
    let referenceType: ReferenceType

    enum ReferenceType: String, CaseIterable {
        case htmlSrc = "src attribute"
        case cssUrl = "CSS url()"
        case jsImport = "JS import"
        case jsRequire = "JS require"
    }
}
