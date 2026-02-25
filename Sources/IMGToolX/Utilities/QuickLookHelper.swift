import AppKit
import QuickLookUI

/// Opens a Quick Look preview panel for the given file URL.
enum QuickLookHelper {
    static func preview(_ url: URL) {
        let panel = QLPreviewPanel.shared()!
        let delegate = QuickLookDelegate(url: url)

        // Keep the delegate alive while panel is open
        objc_setAssociatedObject(panel, "qlDelegate", delegate, .OBJC_ASSOCIATION_RETAIN)

        panel.dataSource = delegate
        panel.delegate = delegate
        panel.makeKeyAndOrderFront(nil)
        panel.reloadData()
    }
}

private class QuickLookDelegate: NSObject, QLPreviewPanelDataSource, QLPreviewPanelDelegate {
    let url: URL

    init(url: URL) {
        self.url = url
        super.init()
    }

    func numberOfPreviewItems(in panel: QLPreviewPanel!) -> Int { 1 }

    func previewPanel(_ panel: QLPreviewPanel!, previewItemAt index: Int) -> (any QLPreviewItem)! {
        url as NSURL
    }
}
