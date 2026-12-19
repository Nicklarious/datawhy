import AppKit
import Combine
import Foundation

struct BucketRow: Identifiable, Equatable {
    let bucket: Bucket
    var bytes: UInt64
    var id: String { bucket.id }
}

@MainActor
final class AppModel: ObservableObject {
    @Published var rows: [BucketRow] = []
    @Published var selectedID: String?
    @Published var status: String = "Scan to name the usual System Data leftovers."
    @Published var scanning = false
    @Published var confirm: Bucket?
    @Published var lastError: String?
    @Published var total: UInt64 = 0
    @Published var available: UInt64 = 0
    @Published var demoMode = false

    var selected: BucketRow? {
        rows.first { $0.id == selectedID } ?? rows.first
    }

    func bootstrap() {
        scan()
    }

    func loadDemo() {
        demoMode = true
        let samples: [String: UInt64] = [
            "caches": 1_200_000_000,
            "logs": 41_000_000,
            "deriveddata": 3_400_000_000,
            "simcaches": 220_000_000,
            "npm": 180_000_000,
            "ios-backups": 6_100_000_000,
            "archives": 890_000_000,
            "devicesupport": 1_500_000_000,
            "snapshots": 0,
            "appsupport": 12_000_000_000,
            "vm": 2_000_000_000,
            "photos": 18_000_000_000,
            "mail": 740_000_000,
            "clt": 1_400_000_000,
        ]
        rows = Catalog.buckets.map { BucketRow(bucket: $0, bytes: samples[$0.id] ?? 0) }
            .sorted { $0.bytes > $1.bytes }
        selectedID = "caches"
        total = 256_000_000_000
        available = 39_000_000_000
        status = "These are common leftovers. They will not add up to Apple’s System Data bar."
    }

    func scan() {
        if demoMode {
            loadDemo()
            return
        }
        scanning = true
        status = "Measuring known folders…"
        lastError = nil
        let home = Scanner.homeDirectory()
        Task.detached(priority: .userInitiated) {
            let caps = Scanner.volumeCapacities(for: home)
            var measured: [BucketRow] = []
            for bucket in Catalog.buckets {
                var bytes: UInt64 = 0
                for url in Scanner.urls(for: bucket, home: home) {
                    bytes += Scanner.allocatedBytes(at: url)
                }
                measured.append(BucketRow(bucket: bucket, bytes: bytes))
            }
            measured.sort { $0.bytes > $1.bytes }
            let rows = measured
            let volumeTotal = caps.total
            let volumeFree = caps.available
            await MainActor.run {
                self.rows = rows
                self.total = volumeTotal
                self.available = volumeFree
                self.selectedID = rows.first?.id
                self.scanning = false
                self.status = "These are common leftovers. They will not add up to Apple’s System Data bar."
            }
        }
    }

    func requestDelete(_ bucket: Bucket) {
        guard bucket.action == .deleteContents else { return }
        confirm = bucket
    }

    func cancelDelete() {
        confirm = nil
    }

    func performDelete(_ bucket: Bucket) {
        confirm = nil
        guard bucket.action == .deleteContents else { return }
        if demoMode {
            status = "Demo mode does not delete files."
            return
        }
        let home = Scanner.homeDirectory()
        do {
            try DeleteService.clearContents(of: bucket, home: home)
            status = "Cleared \(bucket.title). Scan again to refresh sizes."
            scan()
        } catch {
            lastError = error.localizedDescription
            status = "Could not clear \(bucket.title)."
        }
    }

    func follow(_ bucket: Bucket) {
        let home = Scanner.homeDirectory()
        switch bucket.action {
        case .deleteContents:
            requestDelete(bucket)
        case .reveal:
            let urls = Scanner.urls(for: bucket, home: home).filter {
                FileManager.default.fileExists(atPath: $0.path)
            }
            if let url = urls.first {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            } else {
                status = "That folder is not on this Mac."
            }
        case .explain:
            break
        case .openTimeMachine:
            if let url = URL(string: "x-apple.systempreferences:com.apple.Time-Machine-Settings.extension") {
                NSWorkspace.shared.open(url)
            }
        case .openMail:
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Mail.app"))
        case .openPhotos:
            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Photos.app"))
        }
    }
}

enum DeleteService {
    static func clearContents(of bucket: Bucket, home: URL) throws {
        guard bucket.action == .deleteContents else {
            throw DeleteError.notDeletable
        }
        let fm = FileManager.default
        var removed = false
        for url in Scanner.urls(for: bucket, home: home) {
            if Catalog.isProtected(url, home: home) {
                throw DeleteError.protected(url.path)
            }
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                let children = try fm.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isSymbolicLinkKey], options: [.skipsHiddenFiles])
                for child in children {
                    if Catalog.isProtected(child, home: home) { continue }
                    try fm.removeItem(at: child)
                    removed = true
                }
            } else {
                try fm.removeItem(at: url)
                removed = true
            }
        }
        if !removed {
            throw DeleteError.missing
        }
    }
}

enum DeleteError: LocalizedError {
    case notDeletable
    case protected(String)
    case missing

    var errorDescription: String? {
        switch self {
        case .notDeletable:
            return "That item is explain-only."
        case .protected(let path):
            return "Refused to delete a protected path: \(path)"
        case .missing:
            return "Nothing to clear. The folder is missing or already empty."
        }
    }
}
