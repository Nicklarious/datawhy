import Foundation

enum Scanner {
    static func homeDirectory() -> URL {
        FileManager.default.homeDirectoryForCurrentUser
    }

    static func urls(for bucket: Bucket, home: URL) -> [URL] {
        var list: [URL] = []
        for rel in bucket.homeRelativePaths {
            list.append(home.appendingPathComponent(rel))
        }
        for abs in bucket.absolutePaths {
            list.append(URL(fileURLWithPath: abs))
        }
        return list
    }

    static func allocatedBytes(at url: URL) -> UInt64 {
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else {
            return 0
        }
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/du")
        task.arguments = ["-sk", url.path]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = Pipe()
        do {
            try task.run()
            task.waitUntilExit()
        } catch {
            return 0
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let text = String(data: data, encoding: .utf8) ?? ""
        let kb = UInt64(text.split(whereSeparator: { $0.isWhitespace }).first.flatMap { UInt64($0) } ?? 0)
        return kb * 1024
    }

    static func volumeCapacities(for url: URL) -> (total: UInt64, available: UInt64) {
        let keys: Set<URLResourceKey> = [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityKey,
        ]
        let values = try? url.resourceValues(forKeys: keys)
        let total = UInt64(values?.volumeTotalCapacity ?? 0)
        let available = UInt64(values?.volumeAvailableCapacity ?? 0)
        return (total, available)
    }

    static func formatBytes(_ n: UInt64) -> String {
        if n < 1000 { return "\(n) B" }
        let kb = Double(n) / 1000.0
        if kb < 1000 { return String(format: "%.1f KB", kb) }
        let mb = kb / 1000.0
        if mb < 1000 { return String(format: "%.1f MB", mb) }
        let gb = mb / 1000.0
        return String(format: "%.1f GB", gb)
    }
}
