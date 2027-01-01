import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct MuseExportButton: View {
    @Environment(\.modelContext) private var context
    @State private var showExporter = false
    @State private var doc: JSONDocument?
    var body: some View {
        Button {
            if let data = try? MuseSyncExport.makeJSON(context: context) {
                doc = JSONDocument(data: data); showExporter = true
            }
        } label: { Label("导出到 Muse 看板", systemImage: "square.and.arrow.up") }
        .fileExporter(isPresented: $showExporter, document: doc, contentType: .json, defaultFilename: "pingping-sync") { _ in }
    }
}
struct JSONDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}
