import Foundation

enum Risk: String {
    case safe
    case caution
    case keep
}

enum BucketAction: Equatable {
    case deleteContents
    case reveal
    case explain
    case openTimeMachine
    case openMail
    case openPhotos
}

struct Bucket: Identifiable, Equatable {
    let id: String
    let title: String
    let summary: String
    let detail: String
    let homeRelativePaths: [String]
    let absolutePaths: [String]
    let risk: Risk
    let action: BucketAction
}

enum Catalog {
    static let buckets: [Bucket] = [
        Bucket(
            id: "caches",
            title: "App caches",
            summary: "Copies apps rebuild. Quit the app first.",
            detail: "Apple Storage lumps leftover files into System Data. User caches in Library/Caches are a common part of that remainder. Deleting them is usually safe. Apps may be slower the next time they open, then they rebuild what they need. Quit those apps first. This is not Apple’s whole System Data number.",
            homeRelativePaths: ["Library/Caches"],
            absolutePaths: [],
            risk: .safe,
            action: .deleteContents
        ),
        Bucket(
            id: "logs",
            title: "Logs and crash reports",
            summary: "Useful while debugging. Safe to clear afterward.",
            detail: "Log files and crash reports live under Library/Logs. They help when something is already broken. Clearing old ones is safe and they grow back.",
            homeRelativePaths: ["Library/Logs"],
            absolutePaths: [],
            risk: .safe,
            action: .deleteContents
        ),
        Bucket(
            id: "deriveddata",
            title: "Xcode DerivedData",
            summary: "Build output. Xcode rebuilds it.",
            detail: "Xcode writes build products here. Deleting the folder contents is safe if Xcode is quit. The next build takes longer.",
            homeRelativePaths: ["Library/Developer/Xcode/DerivedData"],
            absolutePaths: [],
            risk: .safe,
            action: .deleteContents
        ),
        Bucket(
            id: "simcaches",
            title: "Simulator caches",
            summary: "Simulator boot caches. They rebuild.",
            detail: "Caches for the iOS Simulator. Safe to clear. Simulators boot slower once, then refill this folder.",
            homeRelativePaths: ["Library/Developer/CoreSimulator/Caches"],
            absolutePaths: [],
            risk: .safe,
            action: .deleteContents
        ),
        Bucket(
            id: "npm",
            title: "npm package cache",
            summary: "Downloaded npm packages. The next install refetches them.",
            detail: "The npm cache is regenerable. Deleting it only means the next npm install downloads packages again.",
            homeRelativePaths: [".npm/_cacache"],
            absolutePaths: [],
            risk: .safe,
            action: .deleteContents
        ),
        Bucket(
            id: "ios-backups",
            title: "iPhone and iPad backups",
            summary: "Local device backups. Deleting them is permanent.",
            detail: "Finder stores local iOS backups under Library/Application Support/MobileSync/Backup. Apple says a deleted backup cannot be recovered. DataWhy will not delete these files. Use Finder or Apple Devices: select the device, General, Manage Backups.",
            homeRelativePaths: ["Library/Application Support/MobileSync/Backup"],
            absolutePaths: [],
            risk: .caution,
            action: .reveal
        ),
        Bucket(
            id: "archives",
            title: "Xcode Archives",
            summary: "Shipped builds and crash-symbol files. Keep what you still need.",
            detail: "Archives hold dSYMs for crash logs of apps you already shipped. DataWhy only reveals the folder. Do not clear it unless you know you will not need those symbols.",
            homeRelativePaths: ["Library/Developer/Xcode/Archives"],
            absolutePaths: [],
            risk: .caution,
            action: .reveal
        ),
        Bucket(
            id: "devicesupport",
            title: "Xcode Device Support",
            summary: "Files for each iOS version you plugged in.",
            detail: "Xcode copies these when you connect a device. They can be large. Deleting them is usually fine; they come back the next time you plug that iOS version in. Quit Xcode first.",
            homeRelativePaths: ["Library/Developer/Xcode/iOS DeviceSupport"],
            absolutePaths: [],
            risk: .caution,
            action: .deleteContents
        ),
        Bucket(
            id: "snapshots",
            title: "Time Machine local snapshots",
            summary: "macOS manages these. They also count as available space.",
            detail: "With Time Machine on, macOS keeps local snapshots on the startup disk. Apple counts that space as available and removes snapshots as they age or when the Mac needs room. DataWhy does not delete snapshots. Change Time Machine in System Settings if you want macOS to drop them.",
            homeRelativePaths: [],
            absolutePaths: [],
            risk: .caution,
            action: .openTimeMachine
        ),
        Bucket(
            id: "appsupport",
            title: "Application Support",
            summary: "App data, not a cache. Do not wipe this folder.",
            detail: "Library/Application Support is where apps keep settings, databases, and downloads. Apple may count some of it as System Data because Storage cannot name it. Wiping the folder can lose logins and app libraries. DataWhy only shows the size.",
            homeRelativePaths: ["Library/Application Support"],
            absolutePaths: [],
            risk: .keep,
            action: .explain
        ),
        Bucket(
            id: "vm",
            title: "Virtual memory",
            summary: "Swap and sleep files. macOS owns these.",
            detail: "When apps need more memory than the Mac has, macOS writes to virtual memory files. Apple lists VM files inside System Data. Leave this folder alone. The size changes on its own.",
            homeRelativePaths: [],
            absolutePaths: ["/private/var/vm"],
            risk: .keep,
            action: .explain
        ),
        Bucket(
            id: "photos",
            title: "Photos library",
            summary: "Your pictures. Manage them in Photos, not Finder.",
            detail: "The Photos library usually lives in Pictures. Apple warns against editing it in Finder. DataWhy will not touch it. Use the Photos app if you need to export or delete pictures.",
            homeRelativePaths: ["Pictures/Photos Library.photoslibrary"],
            absolutePaths: [],
            risk: .keep,
            action: .openPhotos
        ),
        Bucket(
            id: "mail",
            title: "Mail",
            summary: "Messages and attachments. Use Mail to remove them.",
            detail: "Mail data is your mail, not a cache. For IMAP, deleting an attachment in Mail can also remove it on the server. DataWhy will not delete Mail folders.",
            homeRelativePaths: ["Library/Mail"],
            absolutePaths: [],
            risk: .keep,
            action: .openMail
        ),
        Bucket(
            id: "clt",
            title: "Command Line Tools",
            summary: "The developer toolchain. Keep it unless you uninstall Xcode tools on purpose.",
            detail: "Command Line Tools under /Library/Developer are not leftover caches. Removing them breaks git, clang, and swiftc until you reinstall.",
            homeRelativePaths: [],
            absolutePaths: ["/Library/Developer/CommandLineTools"],
            risk: .keep,
            action: .explain
        ),
    ]

    static let neverDeletePrefixes: [String] = [
        "/private/var/vm",
        "/var/vm",
        "/System",
        "/Library/Developer/CommandLineTools",
    ]

    static let neverDeleteHomeSuffixes: [String] = [
        "Pictures/Photos Library.photoslibrary",
        "Library/Mail",
        "Library/Application Support/MobileSync/Backup",
        "Music",
        "Documents",
        "Desktop",
    ]

    static func covers(_ path: String, _ other: String) -> Bool {
        if path == other { return true }
        let parent = path == "/" ? "/" : path + "/"
        return other.hasPrefix(parent)
    }

    static func isProtected(_ url: URL, home: URL) -> Bool {
        let path = url.resolvingSymlinksInPath().path
        for prefix in neverDeletePrefixes {
            if covers(path, prefix) || covers(prefix, path) {
                return true
            }
        }
        for suffix in neverDeleteHomeSuffixes {
            let banned = home.appendingPathComponent(suffix).resolvingSymlinksInPath().path
            if covers(path, banned) || covers(banned, path) {
                return true
            }
        }
        return false
    }
}
