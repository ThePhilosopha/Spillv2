import SwiftUI

struct SettingsView: View {
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject var preferencesService: PreferencesService
    @ObservedObject var aiService: AIService

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Settings")
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                Button("Done") {
                    presentationMode.wrappedValue.dismiss()
                }
            }
            .padding()

            Divider()

            Form {
                Section(header: Text("Appearance").font(.headline)) {
                    Toggle("Dark Mode", isOn: Binding(
                        get: { preferencesService.colorScheme == .dark },
                        set: { _ in preferencesService.toggleColorScheme() }
                    ))
                    .toggleStyle(SwitchToggleStyle())
                }
                .padding(.bottom)

                Section(header: Text("AI Configuration").font(.headline)) {
                    Picker("Provider", selection: $aiService.provider) {
                        ForEach(AIService.Provider.allCases) { provider in
                            Text(provider.rawValue).tag(provider)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())

                    SecureField("API Key", text: $aiService.apiKey)
                        .textFieldStyle(RoundedBorderTextFieldStyle())

                    if aiService.provider == .custom {
                        TextField("Base URL (e.g. https://api.openai.com/v1)", text: $aiService.baseURL)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }

                    TextField("Model Name (e.g. gpt-4o, gemini-1.5-flash)", text: $aiService.model)
                        .textFieldStyle(RoundedBorderTextFieldStyle())

                    Text("Note: API Keys are stored locally on your device.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
        }
        .frame(width: 400, height: 500)
    }
}
