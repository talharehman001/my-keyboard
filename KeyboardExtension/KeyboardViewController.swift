import UIKit
import Speech
import AVFoundation
import AudioToolbox

// ============================================================
// MyKeyboard v2 - Full Working Keyboard
// iOS keyboard er moto + Voice Typing + Clipboard History
// + Settings + Resize + Themes
// File: KeyboardViewController.swift
//
// Features:
//  - Voice typing: mic button, Bangla (bn-BD, default) / English (en-US)
//    "বাং" / "EN" button diye language bodlay
//  - Clipboard History: toolbar e 📋 chap dao, ager copy kora text
//    gulo dekhabe, tap korlei paste hobe. Full Access ON lagbe.
//  - Settings: toolbar e ⚙️ - Haptic, Key Click Sound, Voice language,
//    Clipboard clear, Full Access status
//  - Resize: toolbar e ↕️ - S / M / L / XL key height
//  - Themes: toolbar e 🎨 - System / Light / Dark / Blue / Purple /
//    Green / Pink / Black
// Settings gulo save thake, keyboard bondho kore khulleo thakbe.
// ============================================================

class KeyboardViewController: UIInputViewController {

    // MARK: - State
    enum KeyboardMode { case letters, numbers, symbols }
    enum PanelMode { case clipboard, settings, theme, resize }

    var mode: KeyboardMode = .letters
    var isShiftOn = false
    var isCapsLock = false
    var lastShiftTap: Date?
    var panelMode: PanelMode?

    // Voice Typing state
    var isListening = false
    var audioEngine: AVAudioEngine?
    var speechRecognizer: SFSpeechRecognizer?
    var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    var recognitionTask: SFSpeechRecognitionTask?

    // Voice language
    var voiceLocaleIdentifier = "bn-BD"
    var speechLocale: Locale { Locale(identifier: voiceLocaleIdentifier) }
    var voiceLanguageName: String { voiceLocaleIdentifier == "bn-BD" ? "Bangla" : "English" }

    func updateSpeechRecognizer() {
        speechRecognizer = SFSpeechRecognizer(locale: speechLocale)
    }

    @objc func languageTapped() {
        if isListening { stopListening() }
        voiceLocaleIdentifier = (voiceLocaleIdentifier == "bn-BD") ? "en-US" : "bn-BD"
        UserDefaults.standard.set(voiceLocaleIdentifier, forKey: "MyKeyboardVoiceLocale")
        updateSpeechRecognizer()
        statusLabel.text = "Voice: \(voiceLanguageName)"
        renderKeyboard()
        if panelMode == .settings { buildPanel() }
    }

    // MARK: - Saved Settings
    var hapticsEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "MyKeyboardHaptics") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "MyKeyboardHaptics") }
    }
    var keyClickEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "MyKeyboardClick") as? Bool ?? false }
        set { UserDefaults.standard.set(newValue, forKey: "MyKeyboardClick") }
    }
    var keyHeight: CGFloat {
        get { CGFloat(UserDefaults.standard.object(forKey: "MyKeyboardKeyHeight") as? Double ?? 44) }
        set { UserDefaults.standard.set(Double(newValue), forKey: "MyKeyboardKeyHeight") }
    }
    var themeName: String {
        get { UserDefaults.standard.string(forKey: "MyKeyboardTheme") ?? "system" }
        set { UserDefaults.standard.set(newValue, forKey: "MyKeyboardTheme") }
    }
    var clipboardHistory: [String] = []

    func loadSavedSettings() {
        if let loc = UserDefaults.standard.string(forKey: "MyKeyboardVoiceLocale") {
            voiceLocaleIdentifier = loc
        }
        clipboardHistory = UserDefaults.standard.stringArray(forKey: "MyKeyboardClipboardHistory") ?? []
    }
    func saveClipboardHistory() {
        UserDefaults.standard.set(clipboardHistory, forKey: "MyKeyboardClipboardHistory")
    }

    // MARK: - UI
    var mainStack: UIStackView!
    var mainStackHeightConstraint: NSLayoutConstraint!
    var statusLabel: UILabel!
    var micButton: UIButton!
    var langButton: UIButton!
    var toolbarStack: UIStackView!
    var panelView: UIView!
    var panelStack: UIStackView!
    var panelHeightConstraint: NSLayoutConstraint!

    let themes = ["system", "light", "dark", "blue", "purple", "green", "pink", "black"]
    let themeTitles = ["System", "Light", "Dark", "Blue", "Purple", "Green", "Pink", "Black"]
    let sizes: [CGFloat] = [36, 44, 52, 60]
    let sizeTitles = ["S", "M", "L", "XL"]

    // MARK: - Layouts
    let letterRows: [[String]] = [
        ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"],
        ["A", "S", "D", "F", "G", "H", "J", "K", "L"],
        ["Z", "X", "C", "V", "B", "N", "M"]
    ]
    let numberRows: [[String]] = [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""],
        [".", ",", "?", "!", "'"]
    ]
    let symbolRows: [[String]] = [
        ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
        ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"],
        [".", ",", "?", "!", "'"]
    ]

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        loadSavedSettings()
        updateSpeechRecognizer()
        SFSpeechRecognizer.requestAuthorization { _ in }
        setupUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshClipboard()
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        renderKeyboard()
    }

    // MARK: - Themes
    func themeBackground() -> UIColor {
        switch themeName {
        case "light": return UIColor(red: 0.90, green: 0.90, blue: 0.92, alpha: 1)
        case "dark": return UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
        case "blue": return UIColor(red: 0.84, green: 0.92, blue: 0.98, alpha: 1)
        case "purple": return UIColor(red: 0.91, green: 0.85, blue: 0.96, alpha: 1)
        case "green": return UIColor(red: 0.84, green: 0.96, blue: 0.89, alpha: 1)
        case "pink": return UIColor(red: 0.98, green: 0.86, blue: 0.88, alpha: 1)
        case "black": return .black
        default: return .systemGray5
        }
    }
    func themeKeyColor() -> UIColor {
        switch themeName {
        case "dark": return UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1)
        case "black": return UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
        case "blue", "purple", "green", "pink": return .white
        default: return .systemBackground
        }
    }
    func themeSpecialColor() -> UIColor {
        switch themeName {
        case "dark": return UIColor(red: 0.28, green: 0.28, blue: 0.29, alpha: 1)
        case "black": return UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1)
        case "light": return UIColor(red: 0.78, green: 0.78, blue: 0.80, alpha: 1)
        default: return .systemGray3
        }
    }
    func themeTextColor() -> UIColor {
        return (themeName == "dark" || themeName == "black") ? .white : .label
    }
    func keyFontSize() -> CGFloat {
        if keyHeight <= 36 { return 20 }
        if keyHeight >= 60 { return 26 }
        if keyHeight >= 52 { return 24 }
        return 22
    }

    // MARK: - UI Setup
    func setupUI() {
        view.backgroundColor = themeBackground()

        statusLabel = UILabel()
        statusLabel.text = ""
        statusLabel.textAlignment = .center
        statusLabel.font = .systemFont(ofSize: 13, weight: .medium)
        statusLabel.textColor = .systemRed
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        toolbarStack = UIStackView()
        toolbarStack.axis = .horizontal
        toolbarStack.spacing = 6
        toolbarStack.distribution = .fillEqually
        toolbarStack.translatesAutoresizingMaskIntoConstraints = false
        let toolbarItems: [(String, Int)] = [("📋 Clipboard", 0), ("⚙️ Settings", 1), ("🎨 Theme", 2), ("↕️ Size", 3)]
        for (title, tag) in toolbarItems {
            let b = UIButton(type: .system)
            b.setTitle(title, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
            b.setTitleColor(.label, for: .normal)
            b.backgroundColor = themeSpecialColor()
            b.layer.cornerRadius = 8
            b.tag = tag
            b.addTarget(self, action: #selector(toolbarTapped(_:)), for: .touchUpInside)
            toolbarStack.addArrangedSubview(b)
        }

        panelView = UIView()
        panelView.backgroundColor = themeSpecialColor().withAlphaComponent(0.6)
        panelView.layer.cornerRadius = 10
        panelView.translatesAutoresizingMaskIntoConstraints = false
        panelView.clipsToBounds = true

        panelStack = UIStackView()
        panelStack.axis = .vertical
        panelStack.spacing = 8
        panelStack.translatesAutoresizingMaskIntoConstraints = false
        panelView.addSubview(panelStack)
        NSLayoutConstraint.activate([
            panelStack.topAnchor.constraint(equalTo: panelView.topAnchor, constant: 8),
            panelStack.leadingAnchor.constraint(equalTo: panelView.leadingAnchor, constant: 8),
            panelStack.trailingAnchor.constraint(equalTo: panelView.trailingAnchor, constant: -8),
            panelStack.bottomAnchor.constraint(equalTo: panelView.bottomAnchor, constant: -8)
        ])
        panelHeightConstraint = panelView.heightAnchor.constraint(equalToConstant: 0)
        panelHeightConstraint.isActive = true

        mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.spacing = 11
        mainStack.distribution = .fillEqually
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStackHeightConstraint = mainStack.heightAnchor.constraint(equalToConstant: keyHeight * 4 + 33)
        mainStackHeightConstraint.isActive = true

        view.addSubview(statusLabel)
        view.addSubview(toolbarStack)
        view.addSubview(panelView)
        view.addSubview(mainStack)

        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            statusLabel.heightAnchor.constraint(equalToConstant: 18),

            toolbarStack.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 4),
            toolbarStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            toolbarStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            toolbarStack.heightAnchor.constraint(equalToConstant: 34),

            panelView.topAnchor.constraint(equalTo: toolbarStack.bottomAnchor, constant: 4),
            panelView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            panelView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),

            mainStack.topAnchor.constraint(equalTo: panelView.bottomAnchor, constant: 4),
            mainStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            mainStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            mainStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -6)
        ])

        renderKeyboard()
    }

    func renderKeyboard() {
        view.backgroundColor = themeBackground()
        mainStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        switch mode {
        case .letters:
            for (index, row) in letterRows.enumerated() {
                if index == 2 {
                    mainStack.addArrangedSubview(makeShiftRow(row: row))
                } else {
                    mainStack.addArrangedSubview(makeRow(keys: row, isLetterRow: true))
                }
            }
        case .numbers:
            for (index, row) in numberRows.enumerated() {
                if index == 2 {
                    mainStack.addArrangedSubview(makeSymbolBottomRow(row: row, leftTitle: "# +="))
                } else {
                    mainStack.addArrangedSubview(makeRow(keys: row, isLetterRow: false))
                }
            }
        case .symbols:
            for (index, row) in symbolRows.enumerated() {
                if index == 2 {
                    mainStack.addArrangedSubview(makeSymbolBottomRow(row: row, leftTitle: "123"))
                } else {
                    mainStack.addArrangedSubview(makeRow(keys: row, isLetterRow: false))
                }
            }
        }
        mainStack.addArrangedSubview(makeBottomRow())
    }

    // MARK: - Toolbar / Panel
    @objc func toolbarTapped(_ sender: UIButton) {
        let modes: [PanelMode] = [.clipboard, .settings, .theme, .resize]
        let selected = modes[sender.tag]
        if panelMode == selected {
            panelMode = nil
        } else {
            panelMode = selected
            if selected == .clipboard { refreshClipboard() }
        }
        buildPanel()
    }

    func buildPanel() {
        panelStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        guard let pm = panelMode else {
            panelHeightConstraint.constant = 0
            return
        }
        panelHeightConstraint.constant = 130
        switch pm {
        case .clipboard: buildClipboardPanel()
        case .settings: buildSettingsPanel()
        case .theme: buildThemePanel()
        case .resize: buildResizePanel()
        }
    }

    func panelTitle(_ text: String) -> UILabel {
        let l = UILabel()
        l.text = text
        l.font = .systemFont(ofSize: 13, weight: .semibold)
        l.textColor = themeTextColor()
        return l
    }

    func smallButton(title: String, tag: Int, action: Selector) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        b.setTitleColor(themeTextColor(), for: .normal)
        b.backgroundColor = themeKeyColor()
        b.layer.cornerRadius = 7
        b.tag = tag
        b.addTarget(self, action: action, for: .touchUpInside)
        return b
    }

    func buildClipboardPanel() {
        panelStack.addArrangedSubview(panelTitle(hasFullAccess ? "📋 Clipboard History — tap korlei paste hobe" : "📋 Clipboard — Full Access ON koro, nahole kaj korbe na"))
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 6
        row.distribution = .fillEqually
        row.addArrangedSubview(smallButton(title: "↻ Refresh", tag: 0, action: #selector(refreshClipboardTapped)))
        row.addArrangedSubview(smallButton(title: "🗑 Clear All", tag: 0, action: #selector(clearClipboardTapped)))
        panelStack.addArrangedSubview(row)
        if clipboardHistory.isEmpty {
            let l = UILabel()
            l.text = "Kichu copy kora nei. Onno app e text copy koro, tarpor ekhane Refresh dao."
            l.font = .systemFont(ofSize: 12)
            l.textColor = .secondaryLabel
            l.numberOfLines = 2
            panelStack.addArrangedSubview(l)
        } else {
            for (i, item) in clipboardHistory.prefix(3).enumerated() {
                let short = item.count > 34 ? String(item.prefix(34)) + "…" : item
                let b = smallButton(title: short, tag: i, action: #selector(clipboardItemTapped(_:)))
                b.contentHorizontalAlignment = .left
                b.titleEdgeInsets = UIEdgeInsets(top: 0, left: 8, bottom: 0, right: 8)
                panelStack.addArrangedSubview(b)
            }
        }
    }

    func buildSettingsPanel() {
        panelStack.addArrangedSubview(panelTitle("⚙️ Keyboard Settings"))
        let hapticRow = makeSwitchRow(title: "Haptic (vibration)", isOn: hapticsEnabled, tag: 0, action: #selector(hapticSwitchChanged(_:)))
        let clickRow = makeSwitchRow(title: "Key Click Sound", isOn: keyClickEnabled, tag: 0, action: #selector(clickSwitchChanged(_:)))
        panelStack.addArrangedSubview(hapticRow)
        panelStack.addArrangedSubview(clickRow)
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 6
        row.distribution = .fillEqually
        row.addArrangedSubview(smallButton(title: "Voice: \(voiceLanguageName)", tag: 0, action: #selector(languageTapped)))
        row.addArrangedSubview(smallButton(title: hasFullAccess ? "Full Access: ON ✓" : "Full Access: OFF ⚠️", tag: 0, action: #selector(refreshClipboardTapped)))
        panelStack.addArrangedSubview(row)
    }

    func makeSwitchRow(title: String, isOn: Bool, tag: Int, action: Selector) -> UIStackView {
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 8
        let l = UILabel()
        l.text = title
        l.font = .systemFont(ofSize: 14)
        l.textColor = themeTextColor()
        let sw = UISwitch()
        sw.isOn = isOn
        sw.tag = tag
        sw.addTarget(self, action: action, for: .valueChanged)
        row.addArrangedSubview(l)
        row.addArrangedSubview(sw)
        return row
    }

    func buildThemePanel() {
        panelStack.addArrangedSubview(panelTitle("🎨 Theme — ekta chap dao"))
        let row1 = UIStackView()
        row1.axis = .horizontal
        row1.spacing = 6
        row1.distribution = .fillEqually
        let row2 = UIStackView()
        row2.axis = .horizontal
        row2.spacing = 6
        row2.distribution = .fillEqually
        for (i, title) in themeTitles.enumerated() {
            let b = smallButton(title: title, tag: i, action: #selector(themeTapped(_:)))
            if themes[i] == themeName { b.backgroundColor = .systemBlue; b.setTitleColor(.white, for: .normal) }
            if i < 4 { row1.addArrangedSubview(b) } else { row2.addArrangedSubview(b) }
        }
        panelStack.addArrangedSubview(row1)
        panelStack.addArrangedSubview(row2)
    }

    func buildResizePanel() {
        panelStack.addArrangedSubview(panelTitle("↕️ Keyboard Size — key boro/choto koro"))
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 6
        row.distribution = .fillEqually
        for (i, title) in sizeTitles.enumerated() {
            let b = smallButton(title: title, tag: i, action: #selector(sizeTapped(_:)))
            if sizes[i] == keyHeight { b.backgroundColor = .systemBlue; b.setTitleColor(.white, for: .normal) }
            row.addArrangedSubview(b)
        }
        panelStack.addArrangedSubview(row)
        let l = UILabel()
        l.text = "Ekhon: \(sizeTitles[sizes.firstIndex(of: keyHeight) ?? 1])  •  S=choto, XL=sobcheye boro"
        l.font = .systemFont(ofSize: 12)
        l.textColor = .secondaryLabel
        panelStack.addArrangedSubview(l)
    }

    // MARK: - Clipboard
    func refreshClipboard() {
        guard hasFullAccess else { return }
        if let s = UIPasteboard.general.string {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty && clipboardHistory.first != t {
                clipboardHistory.removeAll { $0 == t }
                clipboardHistory.insert(t, at: 0)
                if clipboardHistory.count > 20 { clipboardHistory = Array(clipboardHistory.prefix(20)) }
                saveClipboardHistory()
            }
        }
    }
    @objc func refreshClipboardTapped() {
        refreshClipboard()
        buildPanel()
    }
    @objc func clearClipboardTapped() {
        clipboardHistory = []
        saveClipboardHistory()
        buildPanel()
    }
    @objc func clipboardItemTapped(_ sender: UIButton) {
        let item = clipboardHistory[sender.tag]
        textDocumentProxy.insertText(item)
        if hapticsEnabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    }

    // MARK: - Settings / Theme / Size actions
    @objc func hapticSwitchChanged(_ sender: UISwitch) {
        hapticsEnabled = sender.isOn
    }
    @objc func clickSwitchChanged(_ sender: UISwitch) {
        keyClickEnabled = sender.isOn
    }
    @objc func themeTapped(_ sender: UIButton) {
        themeName = themes[sender.tag]
        toolbarStack.arrangedSubviews.forEach { ($0 as? UIButton)?.backgroundColor = themeSpecialColor() }
        panelView.backgroundColor = themeSpecialColor().withAlphaComponent(0.6)
        renderKeyboard()
        buildPanel()
    }
    @objc func sizeTapped(_ sender: UIButton) {
        keyHeight = sizes[sender.tag]
        mainStackHeightConstraint.constant = keyHeight * 4 + 33
        renderKeyboard()
        buildPanel()
    }

    // MARK: - Row Builders
    func makeRow(keys: [String], isLetterRow: Bool) -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 6
        stack.distribution = .fillEqually
        for key in keys {
            let title = (isLetterRow && mode == .letters && !isShiftOn && !isCapsLock) ? key.lowercased() : key
            stack.addArrangedSubview(makeKeyButton(title: title, isSpecial: false, action: #selector(keyTapped(_:))))
        }
        return stack
    }

    func makeShiftRow(row: [String]) -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 6
        stack.distribution = .fill
        let shift = makeKeyButton(title: "", isSpecial: true, action: #selector(shiftTapped))
        shift.setImage(UIImage(systemName: isCapsLock ? "capslock.fill" : (isShiftOn ? "shift.fill" : "shift")), for: .normal)
        shift.tintColor = themeTextColor()
        shift.widthAnchor.constraint(equalToConstant: 44).isActive = true
        let delete = makeKeyButton(title: "", isSpecial: true, action: #selector(deleteTapped))
        delete.setImage(UIImage(systemName: "delete.left.fill"), for: .normal)
        delete.tintColor = themeTextColor()
        delete.widthAnchor.constraint(equalToConstant: 44).isActive = true
        stack.addArrangedSubview(shift)
        for key in row {
            let title = (!isShiftOn && !isCapsLock) ? key.lowercased() : key
            stack.addArrangedSubview(makeKeyButton(title: title, isSpecial: false, action: #selector(keyTapped(_:))))
        }
        stack.addArrangedSubview(delete)
        return stack
    }

    func makeSymbolBottomRow(row: [String], leftTitle: String) -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 6
        stack.distribution = .fill
        let left = makeKeyButton(title: leftTitle, isSpecial: true, action: #selector(toggleSymbolsTapped))
        left.widthAnchor.constraint(equalToConstant: 52).isActive = true
        let delete = makeKeyButton(title: "", isSpecial: true, action: #selector(deleteTapped))
        delete.setImage(UIImage(systemName: "delete.left.fill"), for: .normal)
        delete.tintColor = themeTextColor()
        delete.widthAnchor.constraint(equalToConstant: 44).isActive = true
        stack.addArrangedSubview(left)
        for key in row {
            stack.addArrangedSubview(makeKeyButton(title: key, isSpecial: false, action: #selector(keyTapped(_:))))
        }
        stack.addArrangedSubview(delete)
        return stack
    }

    func makeBottomRow() -> UIStackView {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 6
        stack.distribution = .fill
        let modeTitle = mode == .letters ? "123" : "ABC"
        let modeBtn = makeKeyButton(title: modeTitle, isSpecial: true, action: #selector(modeTapped))
        modeBtn.widthAnchor.constraint(equalToConstant: 52).isActive = true
        let globe = makeKeyButton(title: "", isSpecial: true, action: #selector(globeTapped))
        globe.setImage(UIImage(systemName: "globe"), for: .normal)
        globe.tintColor = themeTextColor()
        globe.widthAnchor.constraint(equalToConstant: 40).isActive = true
        langButton = makeKeyButton(title: voiceLocaleIdentifier == "bn-BD" ? "বাং" : "EN", isSpecial: true, action: #selector(languageTapped))
        langButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        langButton.widthAnchor.constraint(equalToConstant: 44).isActive = true
        micButton = makeKeyButton(title: "", isSpecial: true, action: #selector(micTapped))
        micButton.setImage(UIImage(systemName: isListening ? "mic.fill" : "mic"), for: .normal)
        micButton.tintColor = isListening ? .white : themeTextColor()
        micButton.backgroundColor = isListening ? .systemRed : themeSpecialColor()
        micButton.widthAnchor.constraint(equalToConstant: 44).isActive = true
        let space = makeKeyButton(title: "space", isSpecial: false, action: #selector(spaceTapped))
        space.setTitleColor(.clear, for: .normal)
        let ret = makeKeyButton(title: "return", isSpecial: true, action: #selector(returnTapped))
        ret.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        ret.widthAnchor.constraint(equalToConstant: 68).isActive = true
        stack.addArrangedSubview(modeBtn)
        stack.addArrangedSubview(globe)
        stack.addArrangedSubview(langButton)
        stack.addArrangedSubview(micButton)
        stack.addArrangedSubview(space)
        stack.addArrangedSubview(ret)
        return stack
    }

    // MARK: - Key Button Style
    func makeKeyButton(title: String, isSpecial: Bool, action: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: keyFontSize(), weight: .light)
        btn.setTitleColor(themeTextColor(), for: .normal)
        btn.backgroundColor = isSpecial ? themeSpecialColor() : themeKeyColor()
        btn.layer.cornerRadius = 5
        btn.layer.shadowColor = UIColor.black.cgColor
        btn.layer.shadowOpacity = 0.25
        btn.layer.shadowOffset = CGSize(width: 0, height: 1)
        btn.layer.shadowRadius = 0
        btn.addTarget(self, action: action, for: .touchUpInside)
        btn.addTarget(self, action: #selector(keyPressedDown(_:)), for: .touchDown)
        btn.addTarget(self, action: #selector(keyPressedUp(_:)), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        return btn
    }

    @objc func keyPressedDown(_ sender: UIButton) {
        UIView.animate(withDuration: 0.05) { sender.transform = CGAffineTransform(scaleX: 0.92, y: 0.92) }
    }
    @objc func keyPressedUp(_ sender: UIButton) {
        UIView.animate(withDuration: 0.08) { sender.transform = .identity }
    }

    // MARK: - Key Actions
    func playFeedback() {
        if hapticsEnabled { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
        if keyClickEnabled { AudioServicesPlaySystemSound(1104) }
    }

    @objc func keyTapped(_ sender: UIButton) {
        guard let text = sender.title(for: .normal) else { return }
        playFeedback()
        textDocumentProxy.insertText(text)
        if isShiftOn && !isCapsLock {
            isShiftOn = false
            renderKeyboard()
        }
    }
    @objc func shiftTapped() {
        let now = Date()
        if let last = lastShiftTap, now.timeIntervalSince(last) < 0.4 {
            isCapsLock.toggle()
            isShiftOn = isCapsLock
        } else {
            isShiftOn.toggle()
            if !isShiftOn { isCapsLock = false }
        }
        lastShiftTap = now
        renderKeyboard()
    }
    @objc func deleteTapped() {
        textDocumentProxy.deleteBackward()
    }
    @objc func spaceTapped() {
        textDocumentProxy.insertText(" ")
    }
    @objc func returnTapped() {
        textDocumentProxy.insertText("\n")
    }
    @objc func globeTapped() {
        advanceToNextInputMode()
    }
    @objc func modeTapped() {
        mode = (mode == .letters) ? .numbers : .letters
        renderKeyboard()
    }
    @objc func toggleSymbolsTapped() {
        if mode == .numbers { mode = .symbols }
        else if mode == .symbols { mode = .numbers }
        else { mode = .numbers }
        renderKeyboard()
    }

    // MARK: - 🎙️ VOICE TYPING
    @objc func micTapped() {
        if isListening { stopListening() } else { startListening() }
    }
    func startListening() {
        guard hasFullAccess else {
            statusLabel.text = "⚠️ Settings > Keyboard > Allow Full Access ON koro"
            return
        }
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            statusLabel.text = "Speech Recognition ekhon available na"
            return
        }
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            guard status == .authorized else {
                DispatchQueue.main.async { self?.statusLabel.text = "Mic / Speech permission dao" }
                return
            }
            DispatchQueue.main.async { self?.beginRecording() }
        }
    }
    func beginRecording() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            audioEngine = AVAudioEngine()
            recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
            recognitionRequest?.shouldReportPartialResults = true
            guard let engine = audioEngine,
                  let request = recognitionRequest,
                  let recognizer = speechRecognizer else { return }
            let inputNode = engine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                request.append(buffer)
            }
            engine.prepare()
            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                guard let self = self else { return }
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    DispatchQueue.main.async { self.statusLabel.text = "🎙️ Shunchi: \(text)" }
                    if result.isFinal && !text.isEmpty {
                        DispatchQueue.main.async {
                            self.textDocumentProxy.insertText(text + " ")
                            self.statusLabel.text = ""
                        }
                    }
                }
                if error != nil {
                    DispatchQueue.main.async { self.stopListening() }
                }
            }
            try engine.start()
            isListening = true
            statusLabel.text = "🎙️ \(voiceLanguageName) shunchi... bolo"
            renderKeyboard()
        } catch {
            statusLabel.text = "Mic start hoy nai: \(error.localizedDescription)"
        }
    }
    func stopListening() {
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.finish()
        recognitionTask = nil
        recognitionRequest = nil
        audioEngine = nil
        isListening = false
        statusLabel.text = ""
        renderKeyboard()
    }
}
