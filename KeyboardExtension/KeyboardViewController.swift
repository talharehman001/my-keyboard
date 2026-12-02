import UIKit
import Speech
import AVFoundation
class KeyboardViewController: UIInputViewController {
    enum KeyboardMode { case letters, numbers, symbols }
    var mode: KeyboardMode = .letters
    var isShiftOn = false
    var isCapsLock = false
    var lastShiftTap: Date?
    var isListening = false
    var audioEngine: AVAudioEngine?
    var speechRecognizer: SFSpeechRecognizer?
    var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    var recognitionTask: SFSpeechRecognitionTask?
    let speechLocale = Locale(identifier: "en-US")
    var mainStack: UIStackView!
    var statusLabel: UILabel!
    var micButton: UIButton!
    let letterRows: [[String]] = [["Q","W","E","R","T","Y","U","I","O","P"],["A","S","D","F","G","H","J","K","L"],["Z","X","C","V","B","N","M"]]
    let numberRows: [[String]] = [["1","2","3","4","5","6","7","8","9","0"],["-","/",":",";","(",")","$","&","@","\""],[".",",","?","!","'"]]
    let symbolRows: [[String]] = [["[","]","{","}","#","%","^","*","+","="],["_","\\","|","~","<",">","€","£","¥","•"],[".",",","?","!","'"]]
    override func viewDidLoad() {
        super.viewDidLoad()
        speechRecognizer = SFSpeechRecognizer(locale: speechLocale)
        SFSpeechRecognizer.requestAuthorization { _ in }
        setupUI()
    }
    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        renderKeyboard()
    }
    func setupUI() {
        view.backgroundColor = .systemGray5
        statusLabel = UILabel()
        statusLabel.text = ""
        statusLabel.textAlignment = .center
        statusLabel.font = .systemFont(ofSize: 13, weight: .medium)
        statusLabel.textColor = .systemRed
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.spacing = 11
        mainStack.distribution = .fillEqually
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)
        view.addSubview(mainStack)
        NSLayoutConstraint.activate([
            statusLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            statusLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
            statusLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
            statusLabel.heightAnchor.constraint(equalToConstant: 18),
            mainStack.topAnchor.constraint(equalTo: statusLabel.bottomAnchor, constant: 4),
            mainStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            mainStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            mainStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -6)
        ])
        renderKeyboard()
    }
    func renderKeyboard() {
        mainStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        switch mode {
        case .letters:
            for (index, row) in letterRows.enumerated() {
                if index == 2 { mainStack.addArrangedSubview(makeShiftRow(row: row)) } else { mainStack.addArrangedSubview(makeRow(keys: row, isLetterRow: true)) }
            }
        case .numbers:
            for (index, row) in numberRows.enumerated() {
                if index == 2 { mainStack.addArrangedSubview(makeSymbolBottomRow(row: row, leftTitle: "#+=")) } else { mainStack.addArrangedSubview(makeRow(keys: row, isLetterRow: false)) }
            }
        case .symbols:
            for (index, row) in symbolRows.enumerated() {
                if index == 2 { mainStack.addArrangedSubview(makeSymbolBottomRow(row: row, leftTitle: "123")) } else { mainStack.addArrangedSubview(makeRow(keys: row, isLetterRow: false)) }
            }
        }
        mainStack.addArrangedSubview(makeBottomRow())
    }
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
        shift.tintColor = .label
        shift.widthAnchor.constraint(equalToConstant: 44).isActive = true
        let delete = makeKeyButton(title: "", isSpecial: true, action: #selector(deleteTapped))
        delete.setImage(UIImage(systemName: "delete.left.fill"), for: .normal)
        delete.tintColor = .label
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
        delete.tintColor = .label
        delete.widthAnchor.constraint(equalToConstant: 44).isActive = true
        stack.addArrangedSubview(left)
        for key in row { stack.addArrangedSubview(makeKeyButton(title: key, isSpecial: false, action: #selector(keyTapped(_:)))) }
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
        globe.tintColor = .label
        globe.widthAnchor.constraint(equalToConstant: 40).isActive = true
        micButton = makeKeyButton(title: "", isSpecial: true, action: #selector(micTapped))
        micButton.setImage(UIImage(systemName: isListening ? "mic.fill" : "mic"), for: .normal)
        micButton.tintColor = isListening ? .white : .label
        micButton.backgroundColor = isListening ? .systemRed : UIColor.systemGray3
        micButton.widthAnchor.constraint(equalToConstant: 44).isActive = true
        let space = makeKeyButton(title: "space", isSpecial: false, action: #selector(spaceTapped))
        space.setTitleColor(.clear, for: .normal)
        let ret = makeKeyButton(title: "return", isSpecial: true, action: #selector(returnTapped))
        ret.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        ret.widthAnchor.constraint(equalToConstant: 68).isActive = true
        stack.addArrangedSubview(modeBtn)
        stack.addArrangedSubview(globe)
        stack.addArrangedSubview(micButton)
        stack.addArrangedSubview(space)
        stack.addArrangedSubview(ret)
        return stack
    }
    func makeKeyButton(title: String, isSpecial: Bool, action: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        btn.setTitle(title, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 22, weight: .light)
        btn.setTitleColor(.label, for: .normal)
        btn.backgroundColor = isSpecial ? UIColor.systemGray3 : UIColor.systemBackground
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
    @objc func keyPressedDown(_ sender: UIButton) { UIView.animate(withDuration: 0.05) { sender.transform = CGAffineTransform(scaleX: 0.92, y: 0.92) } }
    @objc func keyPressedUp(_ sender: UIButton) { UIView.animate(withDuration: 0.08) { sender.transform = .identity } }
    @objc func keyTapped(_ sender: UIButton) {
        guard let text = sender.title(for: .normal) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        textDocumentProxy.insertText(text)
        if isShiftOn && !isCapsLock { isShiftOn = false; renderKeyboard() }
    }
    @objc func shiftTapped() {
        let now = Date()
        if let last = lastShiftTap, now.timeIntervalSince(last) < 0.4 { isCapsLock.toggle(); isShiftOn = isCapsLock } else { isShiftOn.toggle(); if !isShiftOn { isCapsLock = false } }
        lastShiftTap = now
        renderKeyboard()
    }
    @objc func deleteTapped() { textDocumentProxy.deleteBackward() }
    @objc func spaceTapped() { textDocumentProxy.insertText(" ") }
    @objc func returnTapped() { textDocumentProxy.insertText("\n") }
    @objc func globeTapped() { advanceToNextInputMode() }
    @objc func modeTapped() { mode = (mode == .letters) ? .numbers : .letters; renderKeyboard() }
    @objc func toggleSymbolsTapped() { if mode == .numbers { mode = .symbols } else if mode == .symbols { mode = .numbers } else { mode = .numbers }; renderKeyboard() }
    @objc func micTapped() { if isListening { stopListening() } else { startListening() } }
    func startListening() {
        guard hasFullAccess else { statusLabel.text = "Settings > Keyboard > Allow Full Access ON koro"; return }
        guard let recognizer = speechRecognizer, recognizer.isAvailable else { statusLabel.text = "Speech Recognition ekhon available na"; return }
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            guard status == .authorized else { DispatchQueue.main.async { self?.statusLabel.text = "Mic / Speech permission dao" }; return }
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
            guard let engine = audioEngine, let request = recognitionRequest, let recognizer = speechRecognizer else { return }
            let inputNode = engine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in request.append(buffer) }
            engine.prepare()
            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                guard let self = self else { return }
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    DispatchQueue.main.async { self.statusLabel.text = "Shunchi: \(text)" }
                    if result.isFinal && !text.isEmpty { DispatchQueue.main.async { self.textDocumentProxy.insertText(text + " "); self.statusLabel.text = "" } }
                }
                if error != nil { DispatchQueue.main.async { self.stopListening() } }
            }
            try engine.start()
            isListening = true
            statusLabel.text = "Shunchi... bolo"
            renderKeyboard()
        } catch { statusLabel.text = "Mic start hoy nai: \(error.localizedDescription)" }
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
