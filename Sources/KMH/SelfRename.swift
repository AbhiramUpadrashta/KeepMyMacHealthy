//
//  SelfRename.swift — Mr Zestaro & Co
//  After an update from the app's old name (e.g. "Sentra Notch.app"), rename the installed app to its new name
//  ("Zestnotch.app") so Finder, Launchpad and Spotlight show it. If a copy with the new name already exists,
//  keep only the newest one (the older copy goes to the Trash), so there is never a duplicate.
//

import AppKit

@MainActor
enum SelfRename {
    /// Returns true when the app moved itself and is relaunching (stop launching).
    static func fixName(_ want: String) -> Bool {
        let me = Bundle.main.bundleURL
        let fm = FileManager.default
        guard me.lastPathComponent != want + ".app", me.pathExtension == "app",
              !me.path.contains("/AppTranslocation/"), !me.path.hasPrefix("/Volumes/"),
              fm.isWritableFile(atPath: me.deletingLastPathComponent().path) else { return false }
        let dest = me.deletingLastPathComponent().appendingPathComponent(want + ".app")
        if fm.fileExists(atPath: dest.path) {
            let other = NSDictionary(contentsOf: dest.appendingPathComponent("Contents/Info.plist"))
            guard other?["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier else { return false }
            let mine = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
            let theirs = other?["CFBundleShortVersionString"] as? String ?? "0"
            if newer(theirs, than: mine) {
                // The copy with the new name is newer: remove this old copy and open that one.
                try? fm.trashItem(at: me, resultingItemURL: nil)
                relaunch(dest); return true
            }
            guard (try? fm.trashItem(at: dest, resultingItemURL: nil)) != nil else { return false }
        }
        do { try fm.moveItem(at: me, to: dest) } catch { return false }
        relaunch(dest)
        return true
    }

    private static func relaunch(_ app: URL) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", app.path]
        try? p.run()
        NSApp.terminate(nil)
    }

    private static func newer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }
}
