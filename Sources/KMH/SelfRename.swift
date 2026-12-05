//
//  SelfRename.swift — Mr Zestaro & Co
//  After an update from the app's old name, rename the installed app (e.g. "Sentra Notch.app" → "Zestnotch.app")
//  so Finder, Launchpad and Spotlight show the new name, then reopen it.
//

import AppKit

@MainActor
enum SelfRename {
    /// Returns true when the app was renamed and is relaunching (stop launching).
    static func fixName(_ want: String) -> Bool {
        let url = Bundle.main.bundleURL
        let fm = FileManager.default
        guard url.lastPathComponent != want + ".app", url.pathExtension == "app",
              !url.path.contains("/AppTranslocation/"), !url.path.hasPrefix("/Volumes/") else { return false }
        let dest = url.deletingLastPathComponent().appendingPathComponent(want + ".app")
        guard !fm.fileExists(atPath: dest.path), fm.isWritableFile(atPath: url.deletingLastPathComponent().path) else { return false }
        do { try fm.moveItem(at: url, to: dest) } catch { return false }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", dest.path]
        try? p.run()
        NSApp.terminate(nil)
        return true
    }
}
