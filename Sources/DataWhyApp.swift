import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct DataWhyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(CommandLine.arguments.contains("--snapshot") ? .light : nil)
                .onAppear { start() }
        }
        .windowResizability(.contentMinSize)
        .defaultSize(width: 520, height: 760)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }

    private func start() {
        if CommandLine.arguments.contains("--snapshot") {
            NSApp.appearance = NSAppearance(named: .aqua)
            model.loadDemo()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                Snapshot.write(
                    from: RootView()
                        .environmentObject(model)
                        .preferredColorScheme(.light)
                )
                NSApp.terminate(nil)
            }
            return
        }
        model.bootstrap()
    }
}

@MainActor
enum Snapshot {
    static func write<V: View>(from view: V) {
        let path = CommandLine.arguments.drop { $0 != "--snapshot" }.dropFirst().first
            ?? "docs/images/window.png"
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard
            let nsImage = renderer.nsImage,
            let tiff = nsImage.tiffRepresentation,
            let rep = NSBitmapImageRep(data: tiff),
            let png = rep.representation(using: .png, properties: [:])
        else {
            fputs("DataWhy: could not render snapshot\n", stderr)
            return
        }
        let url = URL(fileURLWithPath: path)
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        do {
            try png.write(to: url)
            fputs("Wrote \(url.path)\n", stderr)
        } catch {
            fputs("DataWhy: \(error.localizedDescription)\n", stderr)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            volumeRow
            list
            detail
            controls
        }
        .padding(18)
        .frame(width: 520, alignment: .topLeading)
        .background(Color(nsColor: .windowBackgroundColor))
        .alert("Clear this folder?", isPresented: confirmBinding) {
            Button("Cancel", role: .cancel) { model.cancelDelete() }
            Button("Delete", role: .destructive) {
                if let bucket = model.confirm {
                    model.performDelete(bucket)
                }
            }
        } message: {
            Text(confirmMessage)
        }
    }

    private var confirmBinding: Binding<Bool> {
        Binding(
            get: { model.confirm != nil },
            set: { if !$0 { model.cancelDelete() } }
        )
    }

    private var confirmMessage: String {
        guard let bucket = model.confirm else { return "" }
        return "Delete the contents of \(bucket.title)? This cannot be undone from DataWhy. Protected folders stay untouched."
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "internaldrive")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.orange)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text("DataWhy")
                    .font(.title2.weight(.semibold))
                Text("Names what fills System Data")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    private func card<Content: View>(title: String, systemImage: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
    }

    private var volumeRow: some View {
        card(title: "Storage", systemImage: "chart.bar") {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("This volume")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(Scanner.formatBytes(model.available) + " free")
                        .font(.headline)
                }
                Spacer()
                Text("of " + Scanner.formatBytes(model.total))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var list: some View {
        card(title: "Known leftovers", systemImage: "list.bullet") {
            VStack(spacing: 0) {
                ForEach(model.rows) { row in
                    Button {
                        model.selectedID = row.id
                    } label: {
                        HStack {
                            Circle()
                                .fill(color(for: row.bucket.risk))
                                .frame(width: 8, height: 8)
                            Text(row.bucket.title)
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(sizeLabel(row))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 5)
                        .padding(.horizontal, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(model.selectedID == row.id ? Color.orange.opacity(0.15) : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var detail: some View {
        card(title: "Why it is here", systemImage: "questionmark.circle") {
            VStack(alignment: .leading, spacing: 8) {
                if let row = model.selected {
                    HStack {
                        Text(row.bucket.title)
                            .font(.headline)
                        Spacer()
                        Text(row.bucket.risk.rawValue)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(color(for: row.bucket.risk).opacity(0.2), in: Capsule())
                    }
                    Text(row.bucket.detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Pick a row.")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(model.status)
                .font(.caption)
                .foregroundStyle(.secondary)
            if let err = model.lastError {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            HStack {
                Button(actionLabel) {
                    if let row = model.selected {
                        model.follow(row.bucket)
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(actionTint)
                .disabled(model.selected == nil || model.scanning)

                Button("Scan again") { model.scan() }
                    .disabled(model.scanning)

                Spacer()
            }
        }
    }

    private var actionLabel: String {
        guard let action = model.selected?.bucket.action else { return "Explain" }
        switch action {
        case .deleteContents: return "Clear with confirm"
        case .reveal: return "Show in Finder"
        case .explain: return "Keep"
        case .openTimeMachine: return "Open Time Machine"
        case .openMail: return "Open Mail"
        case .openPhotos: return "Open Photos"
        }
    }

    private var actionTint: Color {
        model.selected?.bucket.action == .deleteContents ? .orange : .accentColor
    }

    private func color(for risk: Risk) -> Color {
        switch risk {
        case .safe: return .green
        case .caution: return .orange
        case .keep: return .red
        }
    }

    private func sizeLabel(_ row: BucketRow) -> String {
        if row.bucket.id == "snapshots" { return "available space" }
        if row.bytes == 0 { return "none" }
        return Scanner.formatBytes(row.bytes)
    }
}
