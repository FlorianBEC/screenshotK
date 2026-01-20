import AppKit

class HistoryPanel: NSWindowController, NSWindowDelegate {

    private let historyManager: HistoryManager
    private var collectionView: NSCollectionView?
    private var titleLabel: NSTextField?

    init(historyManager: HistoryManager) {
        self.historyManager = historyManager

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 500),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Historique des captures"
        window.center()

        super.init(window: window)

        window.delegate = self
        setupUI()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        refreshData()
    }

    func refreshData() {
        titleLabel?.stringValue = "Historique (\(historyManager.captures.count) captures)"
        collectionView?.reloadData()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        guard let window = window else { return }

        let contentView = NSView(frame: window.contentView!.bounds)
        contentView.autoresizingMask = [.width, .height]

        // Toolbar
        let toolbar = NSView(frame: NSRect(x: 0, y: contentView.bounds.height - 50, width: contentView.bounds.width, height: 50))
        toolbar.autoresizingMask = [.width, .minYMargin]
        toolbar.wantsLayer = true
        toolbar.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor

        let clearButton = NSButton(title: "Tout effacer", target: self, action: #selector(clearAll))
        clearButton.bezelStyle = .rounded
        clearButton.frame = NSRect(x: contentView.bounds.width - 110, y: 10, width: 100, height: 30)
        clearButton.autoresizingMask = [.minXMargin]
        toolbar.addSubview(clearButton)

        let titleLabel = NSTextField(labelWithString: "Historique (\(historyManager.captures.count) captures)")
        titleLabel.font = NSFont.systemFont(ofSize: 14, weight: .semibold)
        titleLabel.frame = NSRect(x: 15, y: 15, width: 300, height: 20)
        toolbar.addSubview(titleLabel)
        self.titleLabel = titleLabel

        contentView.addSubview(toolbar)

        // Collection View
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: contentView.bounds.width, height: contentView.bounds.height - 50))
        scrollView.autoresizingMask = [.width, .height]
        scrollView.hasVerticalScroller = true

        let layout = NSCollectionViewFlowLayout()
        layout.itemSize = NSSize(width: 180, height: 140)
        layout.minimumInteritemSpacing = 10
        layout.minimumLineSpacing = 10
        layout.sectionInset = NSEdgeInsets(top: 15, left: 15, bottom: 15, right: 15)

        let collectionView = NSCollectionView(frame: scrollView.bounds)
        collectionView.collectionViewLayout = layout
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.backgroundColors = [.controlBackgroundColor]
        collectionView.isSelectable = true
        collectionView.autoresizingMask = [.width, .height]
        collectionView.register(HistoryItem.self, forItemWithIdentifier: NSUserInterfaceItemIdentifier("HistoryItem"))

        scrollView.documentView = collectionView
        contentView.addSubview(scrollView)

        self.collectionView = collectionView
        window.contentView = contentView

        // Recharger les données
        collectionView.reloadData()
    }

    @objc private func clearAll() {
        let alert = NSAlert()
        alert.messageText = "Effacer l'historique"
        alert.informativeText = "Voulez-vous vraiment supprimer toutes les captures de l'historique ?"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Effacer")
        alert.addButton(withTitle: "Annuler")

        if alert.runModal() == .alertFirstButtonReturn {
            historyManager.clearHistory()
            collectionView?.reloadData()
        }
    }
}

// MARK: - NSCollectionViewDataSource

extension HistoryPanel: NSCollectionViewDataSource {
    func collectionView(_ collectionView: NSCollectionView, numberOfItemsInSection section: Int) -> Int {
        return historyManager.captures.count
    }

    func collectionView(_ collectionView: NSCollectionView, itemForRepresentedObjectAt indexPath: IndexPath) -> NSCollectionViewItem {
        let item = collectionView.makeItem(withIdentifier: NSUserInterfaceItemIdentifier("HistoryItem"), for: indexPath) as! HistoryItem
        let capture = historyManager.captures[indexPath.item]
        item.configure(with: capture, historyManager: historyManager)
        return item
    }
}

// MARK: - NSCollectionViewDelegate

extension HistoryPanel: NSCollectionViewDelegate {
    func collectionView(_ collectionView: NSCollectionView, didSelectItemsAt indexPaths: Set<IndexPath>) {
        guard let indexPath = indexPaths.first else { return }
        let capture = historyManager.captures[indexPath.item]

        if let image = historyManager.getImage(for: capture) {
            ClipboardManager.shared.copyImage(image)

            // Feedback
            let alert = NSAlert()
            alert.messageText = "Image copiée"
            alert.informativeText = "L'image a été copiée dans le presse-papier."
            alert.alertStyle = .informational
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }

        collectionView.deselectItems(at: indexPaths)
    }
}

// MARK: - History Item

class HistoryItem: NSCollectionViewItem {

    private var capture: CaptureItem?
    private var imageView2: NSImageView?
    private var dateLabel: NSTextField?

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 180, height: 140))
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        view.layer?.cornerRadius = 8
        view.layer?.borderWidth = 1
        view.layer?.borderColor = NSColor.separatorColor.cgColor

        let imageView = NSImageView(frame: NSRect(x: 5, y: 25, width: 170, height: 110))
        imageView.imageScaling = .scaleProportionallyUpOrDown
        view.addSubview(imageView)
        self.imageView2 = imageView

        let label = NSTextField(labelWithString: "")
        label.frame = NSRect(x: 5, y: 5, width: 170, height: 15)
        label.font = NSFont.systemFont(ofSize: 10)
        label.textColor = .secondaryLabelColor
        label.alignment = .center
        view.addSubview(label)
        self.dateLabel = label
    }

    func configure(with capture: CaptureItem, historyManager: HistoryManager) {
        self.capture = capture

        if let image = historyManager.getImage(for: capture) {
            imageView2?.image = image
        }

        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        dateLabel?.stringValue = formatter.string(from: capture.date)
    }

    override var isSelected: Bool {
        didSet {
            view.layer?.borderColor = isSelected ?
                NSColor.systemBlue.cgColor : NSColor.separatorColor.cgColor
            view.layer?.borderWidth = isSelected ? 2 : 1
        }
    }
}
