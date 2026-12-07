import Foundation

/// Monitors a set of directories for filesystem changes using DispatchSource.
/// Fires `onChange` (debounced) when any watched directory is modified.
final class DirectoryWatcher {
    var onChange: (() -> Void)?

    private let debounceInterval: TimeInterval
    private var fileDescriptors: [Int32] = []
    private var sources: [DispatchSourceFileSystemObject] = []
    private var pendingWorkItem: DispatchWorkItem?
    private let queue = DispatchQueue(label: "com.scribehud.directorywatcher")

    init(debounceInterval: TimeInterval = 0.3) {
        self.debounceInterval = debounceInterval
    }

    /// Begins monitoring the given directories.
    /// Calling this while already watching will stop the previous watch first.
    func start(directories: [URL]) {
        queue.async { [weak self] in
            guard let self else { return }
            self.stopInternal()

            for url in directories {
                let fd = open(url.path, O_EVTONLY)
                guard fd >= 0 else {
                    fileHandleError(url)
                    continue
                }
                self.fileDescriptors.append(fd)

                let source = DispatchSource.makeFileSystemObjectSource(
                    fileDescriptor: fd,
                    eventMask: [.write, .extend, .rename, .delete],
                    queue: self.queue
                )
                source.setEventHandler { [weak self] in
                    self?.scheduleChange()
                }
                source.setCancelHandler {
                    close(fd)
                }
                source.resume()
                self.sources.append(source)
            }
        }
    }

    /// Stops monitoring all directories and cancels any pending debounced callback.
    func stop() {
        queue.async { [weak self] in
            self?.stopInternal()
        }
    }

    deinit {
        stopInternal()
    }

    // MARK: - Private

    private func stopInternal() {
        pendingWorkItem?.cancel()
        pendingWorkItem = nil
        for source in sources {
            source.cancel()
        }
        sources.removeAll()
        fileDescriptors.removeAll()
    }

    private func scheduleChange() {
        pendingWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.onChange?()
        }
        pendingWorkItem = workItem
        queue.asyncAfter(deadline: .now() + debounceInterval, execute: workItem)
    }

    private func fileHandleError(_ url: URL) {
        let message = "DirectoryWatcher: failed to open \(url.path) for monitoring."
        NSLog("%@", message)
    }
}
