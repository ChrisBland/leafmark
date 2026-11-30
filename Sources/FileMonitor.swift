import Foundation

/// Editors may replace a file on save. The directory watch reconnects the file watch to its new inode.
final class FileMonitor {
    private let url: URL
    private let changed: () -> Void
    private var directory: DispatchSourceFileSystemObject?
    private var file: DispatchSourceFileSystemObject?
    private var pending: DispatchWorkItem?

    init(_ url: URL, changed: @escaping () -> Void) {
        self.url = url
        self.changed = changed
        directory = watch(url.deletingLastPathComponent(), events: [.write, .rename, .delete]) { [weak self] in
            guard let self, self.reconnect() else { return }
            self.scheduleChange()
        }
        _ = reconnect()
    }

    @discardableResult
    private func reconnect() -> Bool {
        var pathInfo = stat(), openInfo = stat()
        let exists = stat(url.path, &pathInfo) == 0
        if let file {
            if exists, fstat(file.handle, &openInfo) == 0,
               pathInfo.st_dev == openInfo.st_dev, pathInfo.st_ino == openInfo.st_ino { return false }
            file.cancel()
            self.file = nil
        } else if !exists { return false }
        if exists {
            // Watching attribute changes would turn our own access-time updates into saves.
            file = watch(url, events: [.write, .extend, .delete, .rename, .revoke]) { [weak self] in
                self?.reconnect()
                self?.scheduleChange()
            }
        }
        return true
    }

    private func watch(_ url: URL, events: DispatchSource.FileSystemEvent,
                       handler: @escaping () -> Void) -> DispatchSourceFileSystemObject? {
        let fd = open(url.path, O_EVTONLY | O_CLOEXEC)
        guard fd >= 0 else { return nil }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: events, queue: .main)
        source.setEventHandler(handler: handler)
        source.setCancelHandler { close(fd) }
        source.resume()
        return source
    }

    private func scheduleChange() {
        pending?.cancel()
        let item = DispatchWorkItem(block: changed)
        pending = item
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(160), execute: item)
    }

    deinit {
        pending?.cancel()
        file?.cancel()
        directory?.cancel()
    }
}
