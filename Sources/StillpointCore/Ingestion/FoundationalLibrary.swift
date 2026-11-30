import Foundation

/// The user's own therapeutic library.
///
/// Stillpoint ships with **no third-party content**. Every book in the knowledge base is one the
/// user owns and has explicitly pointed the app at. The user registers one or more folders in
/// Settings → *Library Folder*, and Stillpoint indexes every supported document it finds there
/// on launch. Nothing is bundled with the app, no book is ever uploaded anywhere, and no absolute
/// path from any particular machine is baked into the build.
public enum FoundationalLibrary {
    /// Conventional folder names Stillpoint looks for inside the user's home directory when no
    /// explicit folder has been registered yet. These are *relative* names on purpose, so the same
    /// build behaves correctly for every user on every machine.
    ///
    /// Only a dedicated folder is scanned by default. A general-purpose folder such as
    /// `~/Documents/Books` can hold thousands of unrelated documents, and indexing all of them
    /// on launch would take hours — so those are added deliberately in
    /// Settings → *Library Folder* instead.
    public static let defaultFolderNames = [
        "Documents/Stillpoint Library"
    ]

    /// The conventional folders resolved against the user's home directory.
    public static func defaultLibraryFolders(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [URL] {
        defaultFolderNames.map { home.appendingPathComponent($0) }
    }

    /// Resolved library folders: explicitly registered folders first, then the conventional
    /// defaults, de-duplicated by standardized path.
    public static func libraryFolders(registered: [String], home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [URL] {
        let explicit = registered
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { URL(fileURLWithPath: $0) }
        var seen = Set<String>()
        return (explicit + defaultLibraryFolders(home: home)).filter { url in
            let key = url.standardizedFileURL.path
            guard !seen.contains(key) else { return false }
            seen.insert(key)
            return true
        }
    }

    /// Every supported document found inside the given folders, searched recursively.
    ///
    /// Hidden files, macOS resource forks (`._*`) and packages are skipped so a stray `.DS_Store`
    /// or an `.epub` inside an `.app` bundle never lands in the index.
    public static func availableURLs(in folders: [URL]) -> [URL] {
        let fm = FileManager.default
        let supported = Set(BookFormat.supportedExtensions)
        var found: [URL] = []

        for folder in folders {
            let standardized = folder.standardizedFileURL
            var isDirectory: ObjCBool = false
            guard fm.fileExists(atPath: standardized.path, isDirectory: &isDirectory), isDirectory.boolValue else { continue }

            guard let walker = fm.enumerator(
                at: standardized,
                includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) else { continue }

            for case let url as URL in walker {
                let name = url.lastPathComponent
                if name.hasPrefix("._") || name == ".DS_Store" { continue }

                var dirFlag: ObjCBool = false
                guard fm.fileExists(atPath: url.path, isDirectory: &dirFlag), !dirFlag.boolValue else { continue }
                guard supported.contains(url.pathExtension.lowercased()) else { continue }

                found.append(url)
            }
        }

        return found.sorted { $0.path.localizedStandardCompare($1.path) == .orderedAscending }
    }

    /// Convenience used by the app and the test suite.
    ///
    /// - Parameter registered: folders the user has added in Settings. When empty, only the
    ///   conventional home-directory folders are considered.
    public static func availableURLs(registered: [String] = []) -> [URL] {
        availableURLs(in: libraryFolders(registered: registered))
    }
}
