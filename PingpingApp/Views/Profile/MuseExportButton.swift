import SwiftUI
import SwiftData

struct MuseExportButton: View {
    @Environment(\.modelContext) private var context
    @State private var exportURL: URL?
    @State private var showShare = false
    var body: some View {
        Button {
            if let url = try? MuseSyncExport.exportFileURL(context: context) {
                exportURL = url; showShare = true
            }
        } label: {
            Label("导出到 Muse 看板", systemImage: "square.and.arrow.up")
        }
        .sheet(isPresented: $showShare) {
            if let exportURL { ShareSheet(items: [exportURL]) }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
