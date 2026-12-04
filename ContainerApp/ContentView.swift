import SwiftUI
import Speech

// Container App - sudhu keyboard enable korar instruction dekhabe
// Eta main app, keyboard er kaj KeyboardViewController.swift e

struct ContentView: View {
    @State private var speechStatus = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("⌨️ My Keyboard")
                    .font(.largeTitle.bold())
                Text("iOS keyboard + Voice Typing + Clipboard + Themes + Resize")
                    .foregroundColor(.secondary)

                Text("Enable korar niyom:")
                    .font(.headline)

                VStack(alignment: .leading, spacing: 10) {
                    Text("1. Settings kholo")
                    Text("2. General > Keyboard > Keyboards")
                    Text("3. Add New Keyboard > My Keyboard select koro")
                    Text("4. My Keyboard e tap kore Allow Full Access ON koro")
                    Text("5. Mic button e tap kore Speech permission dao")
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)

                Button("Speech Permission Dao") {
                    SFSpeechRecognizer.requestAuthorization { status in
                        speechStatus = "Status: \(status.rawValue) (3 mane authorized)"
                    }
                }
                .buttonStyle(.borderedProminent)

                Button("Settings Kholo") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .buttonStyle(.bordered)

                Text(speechStatus)
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text("Notun v2: Keyboard er upore 📋 Clipboard, ⚙️ Settings, 🎨 Theme, ↕️ Size button ache. Clipboard e ager copy kora text tap korlei paste hobe. Theme e 8 ta color, Size e S/M/L/XL key height. Voice Typing: Mic 🎙️ er age \"বাং\" / \"EN\" button e chap diye Bangla ba English beche nao, tarpor mic e chap dao. Default Bangla.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
        }
    }
}

#Preview {
    ContentView()
}
