import SwiftUI
import AppKit
import StillpointCore

/// Reproducible screenshot harness.
///
/// Stillpoint's marketing screenshots are generated from the real app rather than mocked up,
/// so the images in the README, the showcase site and the promo video are always the actual
/// product. The harness is dormant unless the app is launched with `--capture-screenshots`:
///
/// ```bash
/// ./build/Stillpoint.app/Contents/MacOS/Stillpoint --capture-screenshots ./screenshots
/// ```
///
/// It walks every tab of the real window, captures it at 2×, then quits. Nothing about the
/// capture changes how the app behaves when a person uses it.
@MainActor
final class StillpointCapture {
    static let shared = StillpointCapture()

    static let flag = "--capture-screenshots"
    static let seedFlag = "--seed-demo-data"

    private var state: AppState?
    private var outputDirectory: URL?
    private var isCapturing = false

    /// Which Settings tab the capture should open on.
    var settingsSection: SettingsSection = .ai

    /// The plain window's hosting view, kept so its list frame can be reported.
    private var plainListHosting: NSView?

    /// The SwiftUI list view inside a sidebar.
    ///
    /// SwiftUI nests the outline list inside a platform host of the same name, so the smallest
    /// match by area is the actual list.
    private func findOutlineList(in view: NSView) -> NSView? {
        findViews(in: view) { String(describing: type(of: $0)).contains("OutlineList") }
            .min { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height }
    }

    /// Width of the captured window in points. Matches the app's default window size.
    private let windowSize = NSSize(width: 1_240, height: 800)

    /// How long to let SwiftUI settle after switching tab before grabbing the pixels.
    private let settleDelay: Duration = .milliseconds(1_400)

    /// Starts the capture run if the launch arguments asked for one.
    /// - Parameter state: the live app state, used to switch tabs.
    func beginIfRequested(state: AppState) {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: Self.flag), !isCapturing else { return }

        let directoryPath = index + 1 < arguments.count
            ? arguments[index + 1]
            : FileManager.default.currentDirectoryPath

        self.state = state
        self.outputDirectory = URL(fileURLWithPath: directoryPath, isDirectory: true)
        self.isCapturing = true

        Task { await run() }
    }

    /// Prints a progress line and flushes it immediately.
    ///
    /// The capture harness writes to a log file, and stdout is block-buffered when it is not a
    /// terminal — without the flush, a run that stops early leaves no trace of where it got to.
    private func log(_ message: String) {
        print(message)
        fflush(stdout)
    }

    private func run() async {
        guard let state, let outputDirectory else { return }

        try? FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

        // Populate the vault with invented demonstration content, so the screenshots show the
        // product working rather than empty states — without touching anyone's real data.
        if CommandLine.arguments.contains(Self.seedFlag) {
            log("CAPTURE_SEEDING demo content")
            await StillpointDemoSeed.seed(state)
            log("CAPTURE_SEEDED")
        }

        // Bring the main window forward and give it a known size so every capture matches.
        NSApp.activate(ignoringOtherApps: true)
        guard let window = await waitForMainWindow() else {
            log("CAPTURE_FAILED no main window")
            NSApp.terminate(nil)
            return
        }
        window.setContentSize(windowSize)
        window.center()

        // Clear any transient toast so it cannot end up in a published image.
        state.statusBanner = nil
        state.errorMessage = nil
        try? await Task.sleep(for: settleDelay)

        // Warm the knowledge base before the walk. The dashboard's daily passage runs a
        // semantic search, and the first search of the session pays for loading the
        // embedding model — which is slower than the settle delay, so without this the
        // dashboard is captured before its quote has arrived.
        state.selectedTab = .today
        try? await Task.sleep(for: Duration.milliseconds(4_000))

        // Walk every tab. The dashboard is captured last, so its daily passage has had the
        // whole session to arrive.
        for tab in StillpointTab.allCases where tab != .today {
            state.selectedTab = tab
            try? await Task.sleep(for: settleDelay)
            await captureWindow(named: shotName(for: tab))
        }

        state.selectedTab = .today
        try? await Task.sleep(for: settleDelay)
        await captureWindow(named: shotName(for: .today))

        // The Settings window carries the "Contact & Support" panel, which is worth showing.
        await captureSettingsWindow()

        // The Free Library catalogue — the shelf of public-domain books that ships with the app.
        await captureFreeLibrary()

        log("CAPTURE_COMPLETE \(outputDirectory.path)")
        NSApp.terminate(nil)
    }

    // MARK: - Capture

    /// The app's main window.
    ///
    /// The process owns several windows: the main one, the SwiftUI `Settings` scene, the
    /// menu-bar extra's popover, and the throwaway windows the capture itself creates. They
    /// cannot be told apart by title or by order — the menu-bar popover is also called
    /// "Stillpoint" and is a fixed 31×30 points, so resizing it is silently ignored and the
    /// capture comes out as a 63×60 image.
    ///
    /// The main window is the only one with a content view of a usable size, so that is the
    /// test: at least 800×500 points, and the largest of those.
    private func mainWindow() -> NSWindow? {
        let candidates = NSApp.windows.filter { window in
            guard window.isVisible, let content = window.contentView else { return false }
            return content.bounds.width >= 800 && content.bounds.height >= 500
        }
        return candidates.max { lhs, rhs in
            area(of: lhs) < area(of: rhs)
        }
    }

    private func area(of window: NSWindow) -> CGFloat {
        guard let content = window.contentView else { return 0 }
        return content.bounds.width * content.bounds.height
    }

    /// Waits for the main window to exist and to have been laid out.
    ///
    /// The capture starts from the window's `onAppear`, which is before AppKit has finished
    /// sizing it, so the first few checks can find a window that is not ready yet.
    private func waitForMainWindow() async -> NSWindow? {
        for _ in 0..<80 {
            if let window = mainWindow() { return window }
            try? await Task.sleep(for: .milliseconds(250))
        }
        return mainWindow()
    }

    /// The size of the Settings capture, in points.
    private let settingsSize = NSSize(width: 660, height: 580)

    /// Captures the Free Library catalogue sheet.
    ///
    /// The sheet is normally presented over the Library tab, but a SwiftUI sheet is a separate
    /// window that will not lay itself out for an offscreen rasterisation. The real view is
    /// therefore hosted in a plain window of its own size.
    private func captureFreeLibrary() async {
        guard let state else { return }

        let size = NSSize(width: 780, height: 620)
        let hosting = NSHostingView(rootView: FreeLibraryView().environmentObject(state))

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.contentView = hosting
        hosting.frame = NSRect(origin: .zero, size: size)
        window.setContentSize(size)

        window.alphaValue = 0
        window.orderFront(nil)

        spinMainRunLoop(for: 1.8)
        hosting.layoutSubtreeIfNeeded()
        spinMainRunLoop(for: 0.6)

        write(bitmap(of: hosting), named: "12-free-library")
        window.orderOut(nil)
    }

    /// Captures the Settings window on its "About Stillpoint" tab.
    ///
    /// SwiftUI's `Settings` scene is not a normal window: asking AppKit to resize it is
    /// ignored, and the scene's own layout leaves the content view collapsed to a few
    /// points when the hierarchy is rasterised offscreen. The Settings *content* is
    /// therefore rendered in a plain window of a known size, exactly as the sidebar is —
    /// the same view code, just hosted somewhere the layout engine will obey.
    private func captureSettingsWindow() async {
        // Open on the contact panel — that is the part worth showing.
        settingsSection = .about

        guard let state else { return }

        let root = SettingsWindowView()
            .environmentObject(state)
            .environment(\.settingsInitialSection, settingsSection)

        let hosting = NSHostingView(rootView: root)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: settingsSize),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.contentView = hosting
        hosting.frame = NSRect(origin: .zero, size: settingsSize)
        window.setContentSize(settingsSize)

        // Keep it invisible: it exists only to be drawn into.
        window.alphaValue = 0
        window.orderFront(nil)

        spinMainRunLoop(for: 1.6)
        hosting.layoutSubtreeIfNeeded()
        spinMainRunLoop(for: 0.6)

        write(bitmap(of: hosting), named: "11-contact-support")
        window.orderOut(nil)
    }

    /// Lets the main run loop turn for a while so SwiftUI can settle.
    ///
    /// Kept in a synchronous function because `RunLoop.run(until:)` may not be called from an
    /// asynchronous context.
    private func spinMainRunLoop(for seconds: TimeInterval) {
        RunLoop.main.run(until: Date().addingTimeInterval(seconds))
    }

    private func captureWindow(named name: String) async {
        guard let window = mainWindow(), let contentView = window.contentView else { return }
        contentView.layoutSubtreeIfNeeded()
        write(compositedCapture(of: contentView, name: name), named: name)

        if CommandLine.arguments.contains("--capture-debug") {
            debugCapture(of: contentView)
        }
    }

    /// Writes diagnostic images of the sidebar subtree so the rendering problem can be
    /// pinned to a specific AppKit layer.
    private func debugCapture(of contentView: NSView) {
        // Dump the whole tree so it can be analysed offline.
        var lines: [String] = []
        dumpTree(contentView, into: &lines, depth: 0, in: contentView)
        try? lines.joined(separator: "\n").write(
            to: URL(fileURLWithPath: (outputDirectory?.path ?? "/tmp") + "/debug-tree.txt"),
            atomically: true, encoding: .utf8)

        guard let split = findSplitView(in: contentView),
              let sidebar = split.subviews.first(where: { isSidebarPane($0) }) else { return }

        print("CAPTURE_DEBUG sidebar=\(type(of: sidebar)) bounds=\(sidebar.bounds)")
        write(bitmap(of: sidebar), named: "debug-A-sidebar-cache")

        // Variant B: render the layer tree instead of asking the view to draw itself.
        write(layerRender(of: sidebar), named: "debug-B-sidebar-layer")

        // Variant C: hide every material-backed surface and draw again.
        let effects = findViews(in: sidebar) { view in
            let name = String(describing: type(of: view))
            return name.contains("VisualEffect") || name.contains("Glass") || name.contains("Material")
        }
        print("CAPTURE_DEBUG hiding \(effects.count) effect view(s): \(effects.map { String(describing: type(of: $0)) })")
        for effect in effects { effect.isHidden = true }
        contentView.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.4))
        write(bitmap(of: sidebar), named: "debug-C-sidebar-noeffect")
        write(layerRender(of: sidebar), named: "debug-D-sidebar-layer-noeffect")
        for effect in effects { effect.isHidden = false }
        contentView.layoutSubtreeIfNeeded()
    }

    /// Renders a view's layer tree into a bitmap.
    private func layerRender(of view: NSView) -> NSBitmapImageRep? {
        guard let layer = view.layer else { return nil }
        let scale = view.window?.backingScaleFactor ?? 2.0
        let width = Int(view.bounds.width * scale)
        let height = Int(view.bounds.height * scale)
        guard width > 0, height > 0,
              let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        else { return nil }

        rep.size = view.bounds.size
        guard let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        defer { NSGraphicsContext.restoreGraphicsState() }

        let cg = context.cgContext
        cg.setFillColor(NSColor.windowBackgroundColor.cgColor)
        cg.fill(CGRect(x: 0, y: 0, width: view.bounds.width, height: view.bounds.height))
        if let ctx = CGContext(data: rep.bitmapData, width: width, height: height, bitsPerComponent: 8,
                              bytesPerRow: rep.bytesPerRow, space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue) {
            ctx.scaleBy(x: scale, y: scale)
            layer.render(in: ctx)
        }
        return rep
    }

    private func dumpTree(_ view: NSView, into lines: inout [String], depth: Int, in root: NSView) {
        let frame = view.convert(view.bounds, to: root)
        let name = String(describing: type(of: view))
        lines.append(String(repeating: "  ", count: depth)
            + "\(name) frame=(\(Int(frame.minX)),\(Int(frame.minY)),\(Int(frame.width))x\(Int(frame.height)))"
            + " hidden=\(view.isHidden) alpha=\(view.alphaValue)")
        for subview in view.subviews {
            dumpTree(subview, into: &lines, depth: depth + 1, in: root)
        }
    }

    private func findView<T: NSView>(of type: T.Type, in view: NSView) -> T? {
        if let match = view as? T { return match }
        for subview in view.subviews {
            if let found = findView(of: type, in: subview) { return found }
        }
        return nil
    }

    private func findViews(in view: NSView, where predicate: (NSView) -> Bool) -> [NSView] {
        var result: [NSView] = []
        if predicate(view) { result.append(view) }
        for subview in view.subviews {
            result.append(contentsOf: findViews(in: subview, where: predicate))
        }
        return result
    }

    /// Finds the content split view.
    ///
    /// The window contains more than one `NSSplitView` — the title bar has its own — so the
    /// one that matters is the largest by area.
    private func findSplitView(in view: NSView) -> NSSplitView? {
        var candidates: [NSSplitView] = []
        collectSplitViews(in: view, into: &candidates)
        return candidates.max { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height }
    }

    private func collectSplitViews(in view: NSView, into found: inout [NSSplitView]) {
        if let split = view as? NSSplitView { found.append(split) }
        for subview in view.subviews {
            collectSplitViews(in: subview, into: &found)
        }
    }

    /// The sidebar is the narrow pane of the content split view.
    private func isSidebarPane(_ view: NSView) -> Bool {
        let typeName = String(describing: type(of: view))
        if typeName.contains("Shadow") { return false }
        if typeName.contains("Titlebar") { return false }
        guard view.bounds.width > 0 else { return false }
        return view.bounds.width < 400
    }

    // MARK: - Rendering

    /// Captures the window in two pieces: the live window, and the navigation sidebar
    /// rendered separately.
    ///
    /// The macOS 26 sidebar is drawn over a glass material, and a SwiftUI `List` living inside
    /// a `NavigationSplitView` does not paint at all when the hierarchy is rasterised outside a
    /// real display. The detail pane draws correctly; the sidebar comes out as a black block.
    ///
    /// The sidebar is therefore rendered in its own plain window — where the same `List` *does*
    /// paint — and the two images are pasted together afterwards in image space, where the
    /// geometry is unambiguous.
    private func compositedCapture(of contentView: NSView, name: String) -> NSBitmapImageRep? {
        guard let base = bitmap(of: contentView) else { return nil }
        guard let state else { return base }

        guard let split = findSplitView(in: contentView),
              let sidebar = split.subviews.first(where: { isSidebarPane($0) })
        else { return base }

        let frameInContent = sidebar.convert(sidebar.bounds, to: contentView)

        guard let (sidebarImage, selectionFrames) = renderSidebar(state: state, size: frameInContent.size, liveListTop: liveListTop(in: sidebar, contentView: contentView)) else { return base }

        // Write both pieces and describe where the list belongs in each of them.
        write(base, named: "raw-\(name)-window")
        write(sidebarImage, named: "raw-\(name)-sidebar")

        let baseScale = CGFloat(base.pixelsWide) / max(1, base.size.width)
        let sidebarScale = CGFloat(sidebarImage.pixelsWide) / max(1, sidebarImage.size.width)
        if let liveList = findOutlineList(in: sidebar) {
            let live = liveList.convert(liveList.bounds, to: contentView)
            print("LIST_RECT \(name) \(Int(live.origin.x * baseScale)) \(Int(live.origin.y * baseScale)) "
                  + "\(Int(live.width * baseScale)) \(Int(live.height * baseScale))")
        }
        if let plainListHosting, let plainList = findOutlineList(in: plainListHosting) {
            let plain = plainList.convert(plainList.bounds, to: plainListHosting)
            print("SIDEBAR_LIST \(name) \(Int(plain.origin.x * sidebarScale)) \(Int(plain.origin.y * sidebarScale)) "
                  + "\(Int(plain.width * sidebarScale)) \(Int(plain.height * sidebarScale))")
        }
        for frame in selectionFrames {
            print("SIDEBAR_HIGHLIGHT \(name) \(Int(frame.origin.x * sidebarScale)) \(Int(frame.origin.y * sidebarScale)) "
                  + "\(Int(frame.width * sidebarScale)) \(Int(frame.height * sidebarScale))")
        }
        return base
    }

    /// Where the live navigation list starts, in points below the top of the window's
    /// content view.
    ///
    /// This is measured in content-view coordinates because that is the frame the rendered
    /// sidebar is pasted back into.
    private func liveListTop(in sidebar: NSView, contentView: NSView) -> CGFloat? {
        guard let liveList = findOutlineList(in: sidebar) else { return nil }
        return liveList.convert(liveList.bounds, to: contentView).minY
    }

    /// Renders the navigation sidebar on its own, in a plain window.
    ///
    /// The plain window is sized to exactly match the live sidebar column so the internal
    /// layout — the safe-area header, the list, the footer — lands on the same coordinates.
    ///
    /// The live column sits below the main window's title bar; the plain window does not, so
    /// the two renders would not line up. The sidebar is rendered once to find out where its
    /// list actually landed, and then again with a top inset that lines it up with the live
    /// column. Both passes use the real view code, so the published image is the real sidebar.
    private func renderSidebar(
        state: AppState,
        size: CGSize,
        liveListTop: CGFloat?
    ) -> (NSBitmapImageRep, [NSRect])? {
        let first = renderSidebarPass(state: state, size: size, topInset: 0)
        guard let plainListTop = first.plainListTop else {
            return first.image.map { ($0, first.frames) }
        }

        let delta = (liveListTop ?? plainListTop) - plainListTop
        guard abs(delta) > 0.5, let firstImage = first.image else {
            return first.image.map { ($0, first.frames) }
        }

        print("SIDEBAR_INSET \(Int(delta.rounded()))")
        let second = renderSidebarPass(state: state, size: size, topInset: delta)
        guard let secondImage = second.image else { return (firstImage, first.frames) }
        return (secondImage, second.frames.isEmpty ? first.frames : second.frames)
    }

    /// One rendering pass of the sidebar in a plain window.
    private func renderSidebarPass(
        state: AppState,
        size: CGSize,
        topInset: CGFloat
    ) -> (image: NSBitmapImageRep?, frames: [NSRect], plainListTop: CGFloat?) {
        let root = StillpointSidebarView()
            .environmentObject(state)
            .safeAreaPadding(.top, max(0, topInset))

        let hosting = NSHostingView(rootView: root)
        plainListHosting = hosting

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.contentView = hosting
        // Set the frame after the view is installed, so the layout matches the live column.
        hosting.frame = NSRect(origin: .zero, size: size)
        window.setContentSize(size)

        // Keep it invisible: it exists only to be drawn into.
        window.alphaValue = 0
        window.orderFront(nil)

        RunLoop.main.run(until: Date().addingTimeInterval(1.3))
        hosting.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.4))

        // The selected row's highlight is a material-backed view that renders black with no
        // backdrop behind it. Hide it and paint the capsule ourselves.
        let effects = findViews(in: hosting) { view in
            let name = String(describing: type(of: view))
            return name.contains("VisualEffect") || name.contains("Glass")
        }
        let highlightFrames = effects
            .filter { $0.bounds.width > 40 && $0.bounds.height < 60 }
            .map { $0.convert($0.bounds, to: hosting) }
        for effect in effects { effect.isHidden = true }
        hosting.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))

        // Where the list landed, in points below the top of the hosting view.
        var plainListTop: CGFloat?
        if let plainList = findOutlineList(in: hosting) {
            plainListTop = plainList.convert(plainList.bounds, to: hosting).minY
        }

        guard let image = bitmap(of: hosting) else { window.orderOut(nil); return (nil, [], plainListTop) }
        let painted = paintSelectionHighlights(in: image, frames: highlightFrames)
        window.orderOut(nil)
        return (painted, highlightFrames, plainListTop)
    }


    /// Draws the sidebar's selection capsule over the captured bitmap.
    private func paintSelectionHighlights(in image: NSBitmapImageRep, frames: [NSRect]) -> NSBitmapImageRep {
        guard !frames.isEmpty, let context = NSGraphicsContext(bitmapImageRep: image) else { return image }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        defer { NSGraphicsContext.restoreGraphicsState() }

        let cg = context.cgContext
        let canvasHeight = image.size.height

        for frame in frames {
            // AppKit view coordinates are bottom-left; the bitmap is top-left.
            let top = canvasHeight - (frame.origin.y + frame.height)
            let capsule = CGRect(x: frame.origin.x + 3, y: top + 2,
                                 width: frame.width - 6, height: frame.height - 4)
            let path = CGPath(roundedRect: capsule, cornerWidth: 6, cornerHeight: 6, transform: nil)
            cg.addPath(path)
            cg.setFillColor(NSColor.controlAccentColor.withAlphaComponent(0.20).cgColor)
            cg.fillPath()
        }

        return image
    }

    /// Renders a view's contents into a bitmap at 2×.
    ///
    /// `cacheDisplay(in:to:)` draws the view hierarchy through AppKit's real drawing path,
    /// so it needs no Screen Recording permission — unlike `screencapture`.
    private func bitmap(of view: NSView) -> NSBitmapImageRep? {
        let bounds = view.bounds
        guard bounds.width > 0, bounds.height > 0 else { return nil }
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else { return nil }
        view.cacheDisplay(in: bounds, to: rep)
        return rep
    }

    private func write(_ rep: NSBitmapImageRep?, named name: String) {
        guard let rep, let data = rep.representation(using: .png, properties: [:]),
              let outputDirectory else { return }

        let url = outputDirectory.appendingPathComponent("\(name).png")
        do {
            try data.write(to: url)
            print("CAPTURED \(url.path) \(rep.pixelsWide)x\(rep.pixelsHigh)")
        } catch {
            print("CAPTURE_FAILED \(url.path) \(error.localizedDescription)")
        }
    }

    private func shotName(for tab: StillpointTab) -> String {
        switch tab {
        case .today: return "01-today-dashboard"
        case .courses: return "02-courses-catalog"
        case .reader: return "03-book-reader"
        case .chat: return "04-therapeutic-companion"
        case .journal: return "05-encrypted-journal"
        case .writing: return "06-writing-studio"
        case .discover: return "07-self-discovery"
        case .homework: return "08-homework-tracker"
        case .library: return "09-knowledge-library"
        case .progress: return "10-progress-analytics"
        }
    }
}
