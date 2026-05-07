import Foundation

/// Guarda y recupera archivos reales generados por ejercicios de sensores
/// dentro del sandbox de la app.
enum MediaFileManager {
    enum MediaKind: String {
        case image
        case audio
        case video
    }

    static var mediaDirectory: URL {
        let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = baseURL.appendingPathComponent("SensorLabMedia", isDirectory: true)

        if !FileManager.default.fileExists(atPath: directory.path) {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }

        return directory
    }

    static func save(data: Data, kind: MediaKind, fileExtension: String) throws -> String {
        let fileName: String
        switch kind {
        case .image:
            fileName = "photo_\(UUID().uuidString).\(fileExtension)"
        case .audio:
            fileName = "recording_\(UUID().uuidString).\(fileExtension)"
        case .video:
            fileName = "video_\(UUID().uuidString).\(fileExtension)"
        }

        let url = mediaDirectory.appendingPathComponent(fileName)
        try data.write(to: url, options: [.atomic])
        return fileName
    }

    static func copyTemporaryFile(from sourceURL: URL, kind: MediaKind, fileExtension: String) throws -> String {
        let data = try Data(contentsOf: sourceURL)
        return try save(data: data, kind: kind, fileExtension: fileExtension)
    }

    static func url(for fileName: String) -> URL? {
        guard !fileName.isEmpty else { return nil }
        return mediaDirectory.appendingPathComponent(fileName)
    }

    static func delete(fileName: String) {
        guard let url = url(for: fileName) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    static func saveToDocuments(from sourceURL: URL, suggestedFileName: String) throws -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let destinationURL = docs.appendingPathComponent(suggestedFileName)
        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try FileManager.default.removeItem(at: destinationURL)
        }
        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
        return destinationURL
    }
}
