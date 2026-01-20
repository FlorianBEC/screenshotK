import AppKit

protocol AnnotationToolbarDelegate: AnyObject {
    func toolbarDidSelectTool(_ tool: DrawingTool)
    func toolbarDidSelectColor(_ color: NSColor)
    func toolbarDidSelectStrokeWidth(_ width: CGFloat)
    func toolbarDidRequestCopy()
    func toolbarDidRequestCopyToClaude()
    func toolbarDidRequestClear()
    func toolbarDidRequestClose()
}

class AnnotationToolbar: NSView {

    weak var delegate: AnnotationToolbarDelegate?

    private var toolSegment: NSSegmentedControl!
    private var colorSegment: NSSegmentedControl!
    private var strokeSlider: NSSlider!

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }

    private func setupUI() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        layer?.cornerRadius = 10

        // Stack principal
        let mainStack = NSStackView()
        mainStack.orientation = .horizontal
        mainStack.spacing = 16
        mainStack.alignment = .centerY
        mainStack.translatesAutoresizingMaskIntoConstraints = false

        // === OUTILS ===
        toolSegment = NSSegmentedControl(labels: ["↖", "▢", "○", "→", "╱", "✎", "T"], trackingMode: .selectOne, target: self, action: #selector(toolChanged(_:)))
        toolSegment.selectedSegment = 3 // Flèche par défaut
        for i in 0..<toolSegment.segmentCount {
            toolSegment.setWidth(32, forSegment: i)
        }
        mainStack.addArrangedSubview(toolSegment)

        // === COULEURS ===
        let colors = ColorPreset.allCases
        colorSegment = NSSegmentedControl(labels: colors.map { _ in "" }, trackingMode: .selectOne, target: self, action: #selector(colorChanged(_:)))
        colorSegment.selectedSegment = 0 // Rouge par défaut
        for (i, preset) in colors.enumerated() {
            colorSegment.setWidth(24, forSegment: i)
            if let cell = colorSegment.cell as? NSSegmentedCell {
                cell.setTag(i, forSegment: i)
            }
            // Colorier le segment
            colorSegment.setImage(createColorImage(preset.color, size: 16), forSegment: i)
        }
        mainStack.addArrangedSubview(colorSegment)

        // === ÉPAISSEUR ===
        let strokeStack = NSStackView()
        strokeStack.orientation = .horizontal
        strokeStack.spacing = 4

        let strokeLabel = NSTextField(labelWithString: "Épaisseur:")
        strokeLabel.font = NSFont.systemFont(ofSize: 11)
        strokeStack.addArrangedSubview(strokeLabel)

        strokeSlider = NSSlider(value: 3, minValue: 1, maxValue: 10, target: self, action: #selector(strokeChanged(_:)))
        strokeSlider.widthAnchor.constraint(equalToConstant: 60).isActive = true
        strokeStack.addArrangedSubview(strokeSlider)

        mainStack.addArrangedSubview(strokeStack)

        // === BOUTONS ===
        let copyBtn = NSButton(title: "Copier", target: self, action: #selector(copyClicked))
        copyBtn.bezelStyle = .rounded
        mainStack.addArrangedSubview(copyBtn)

        let claudeBtn = NSButton(title: "→ Claude", target: self, action: #selector(claudeClicked))
        claudeBtn.bezelStyle = .rounded
        claudeBtn.contentTintColor = .systemOrange
        mainStack.addArrangedSubview(claudeBtn)

        let clearBtn = NSButton(title: "Effacer", target: self, action: #selector(clearClicked))
        clearBtn.bezelStyle = .rounded
        mainStack.addArrangedSubview(clearBtn)

        let closeBtn = NSButton(title: "Fermer", target: self, action: #selector(closeClicked))
        closeBtn.bezelStyle = .rounded
        mainStack.addArrangedSubview(closeBtn)

        addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            mainStack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -12),
            mainStack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    private func createColorImage(_ color: NSColor, size: CGFloat) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()
        color.setFill()
        NSBezierPath(ovalIn: NSRect(x: 0, y: 0, width: size, height: size)).fill()
        image.unlockFocus()
        return image
    }

    // MARK: - Actions

    @objc private func toolChanged(_ sender: NSSegmentedControl) {
        let tools = DrawingTool.allCases
        let tool = tools[sender.selectedSegment]
        delegate?.toolbarDidSelectTool(tool)
    }

    @objc private func colorChanged(_ sender: NSSegmentedControl) {
        let colors = ColorPreset.allCases
        let color = colors[sender.selectedSegment].color
        delegate?.toolbarDidSelectColor(color)
    }

    @objc private func strokeChanged(_ sender: NSSlider) {
        delegate?.toolbarDidSelectStrokeWidth(CGFloat(sender.doubleValue))
    }

    @objc private func copyClicked() {
        delegate?.toolbarDidRequestCopy()
    }

    @objc private func claudeClicked() {
        delegate?.toolbarDidRequestCopyToClaude()
    }

    @objc private func clearClicked() {
        delegate?.toolbarDidRequestClear()
    }

    @objc private func closeClicked() {
        delegate?.toolbarDidRequestClose()
    }
}
