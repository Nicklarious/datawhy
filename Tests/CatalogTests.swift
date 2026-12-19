import Foundation

@main
struct CatalogTests {
    static func main() {
        func fail(_ message: String) -> Never {
            fputs(message + "\n", stderr)
            exit(1)
        }

        guard Catalog.neverDeletePrefixes.contains("/private/var/vm") else {
            fail("virtual memory must be protected")
        }
        guard Catalog.neverDeleteHomeSuffixes.contains("Pictures/Photos Library.photoslibrary") else {
            fail("Photos library must be protected")
        }
        guard Catalog.neverDeleteHomeSuffixes.contains("Library/Mail") else {
            fail("Mail must be protected")
        }
        guard Catalog.neverDeleteHomeSuffixes.contains("Library/Application Support/MobileSync/Backup") else {
            fail("iOS backups must be protected")
        }

        func bucket(_ id: String) -> Bucket {
            guard let found = Catalog.buckets.first(where: { $0.id == id }) else {
                fail("missing bucket \(id)")
            }
            return found
        }

        let caches = bucket("caches")
        guard caches.action == .deleteContents, caches.risk == .safe else {
            fail("caches should be safe deleteContents")
        }
        let backups = bucket("ios-backups")
        guard backups.action == .reveal, backups.risk == .caution else {
            fail("iOS backups must be reveal-only")
        }
        let snaps = bucket("snapshots")
        guard snaps.action == .openTimeMachine, snaps.risk == .caution else {
            fail("snapshots must open Time Machine, not delete")
        }
        let photos = bucket("photos")
        guard photos.action == .openPhotos, photos.risk == .keep else {
            fail("Photos must stay keep")
        }
        let mail = bucket("mail")
        guard mail.action == .openMail, mail.risk == .keep else {
            fail("Mail must stay keep")
        }
        let vm = bucket("vm")
        guard vm.action == .explain, vm.risk == .keep else {
            fail("VM must stay explain/keep")
        }
        let support = bucket("appsupport")
        guard support.action == .explain, support.risk == .keep else {
            fail("Application Support must stay explain/keep")
        }

        let home = URL(fileURLWithPath: "/Users/example")
        let vmURL = URL(fileURLWithPath: "/private/var/vm/sleepimage")
        guard Catalog.isProtected(vmURL, home: home) else {
            fail("sleepimage must be protected")
        }
        let photosURL = home.appendingPathComponent("Pictures/Photos Library.photoslibrary/originals")
        guard Catalog.isProtected(photosURL, home: home) else {
            fail("Photos originals must be protected")
        }
        let cacheURL = home.appendingPathComponent("Library/Caches/Example")
        guard !Catalog.isProtected(cacheURL, home: home) else {
            fail("ordinary caches must not be protected")
        }
        let libraryURL = home.appendingPathComponent("Library")
        guard Catalog.isProtected(libraryURL, home: home) else {
            fail("~/Library contains Mail and backups and must be protected")
        }
        let rootURL = URL(fileURLWithPath: "/")
        guard Catalog.isProtected(rootURL, home: home) else {
            fail("deleting / would remove protected paths")
        }

        print("ok")
    }
}
