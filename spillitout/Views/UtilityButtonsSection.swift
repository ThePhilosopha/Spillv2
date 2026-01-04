import SwiftUI

struct UtilityButtonsSection: View {
    @Binding var timeRemaining: Int
    @Binding var timerIsRunning: Bool
    @Binding var showingSidebar: Bool
    @ObservedObject var speechService: SpeechService
    @ObservedObject var preferencesService: PreferencesService
    @ObservedObject var backspaceService: BackspaceService
    let text: String
    let onNewEntry: () -> Void
    let onReflect: () -> Void
    let onBottomNavHover: (Bool) -> Void
    
    @State private var isHoveringNewEntry = false
    @State private var isHoveringThemeToggle = false
    @State private var isHoveringDictation = false
    @State private var isHoveringClock = false
    @State private var isHoveringReflect = false
    @State private var isHoveringBackspace = false
    @State private var isHoveringSettings = false
    @State private var isHoveringAI = false
    @State private var showSettings = false
    @State private var showAIResult = false
    @State private var aiResultText = ""
    @State private var isAILoading = false
    @StateObject private var aiService = AIService()

    @Environment(\.colorScheme) var colorScheme
    
    private var textColor: Color {
        colorScheme == .light ? Color.gray : Color.gray.opacity(0.8)
    }
    
    private var textHoverColor: Color {
        colorScheme == .light ? Color.black : Color.white
    }
    
    var body: some View {
        HStack(spacing: 8) {
            Button(action: onReflect) {
                Text("Reflect")
                    .font(.system(size: 13))
                    .foregroundColor(isHoveringReflect ? textHoverColor : textColor)
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHoveringReflect = hovering
                onBottomNavHover(hovering)
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }
            
            Text("•")
                .foregroundColor(.gray)
            
            TimerButtonView(timeRemaining: $timeRemaining, timerIsRunning: $timerIsRunning)
            
            Text("•")
                .foregroundColor(.gray)
            
            Button(action: onNewEntry) {
                Text("New Entry")
                    .font(.system(size: 13))
            }
            .buttonStyle(.plain)
            .foregroundColor(isHoveringNewEntry ? textHoverColor : textColor)
            .onHover { hovering in
                isHoveringNewEntry = hovering
                onBottomNavHover(hovering)
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }
            
            Text("•")
                .foregroundColor(.gray)
            
            Button(action: {
                preferencesService.toggleColorScheme()
            }) {
                Image(systemName: colorScheme == .light ? "moon.fill" : "sun.max.fill")
                    .foregroundColor(isHoveringThemeToggle ? textHoverColor : textColor)
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHoveringThemeToggle = hovering
                onBottomNavHover(hovering)
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }

            Text("•")
                .foregroundColor(.gray)
            
            Button(action: {
                if speechService.isRecording {
                    speechService.stopDictation()
                } else {
                    speechService.startDictation(currentText: text)
                }
            }) {
                Image(systemName: speechService.isRecording ? "mic.fill" : "mic")
                    .foregroundColor(speechService.isRecording ? .red : (isHoveringDictation ? textHoverColor : textColor))
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHoveringDictation = hovering
                onBottomNavHover(hovering)
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }
            
            Text("•")
                .foregroundColor(.gray)
            
            Button(action: {
                backspaceService.toggleBackspaceDisabled()
            }) {
                Image(systemName: backspaceService.isBackspaceDisabled ? "lock.fill" : "lock.open")
                    .foregroundColor(backspaceService.isBackspaceDisabled ? .orange : (isHoveringBackspace ? textHoverColor : textColor))
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHoveringBackspace = hovering
                onBottomNavHover(hovering)
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }
            
            Text("•")
                .foregroundColor(.gray)
            
            Button(action: {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showingSidebar.toggle()
                }
            }) {
                Image(systemName: "clock.arrow.circlepath")
                    .foregroundColor(isHoveringClock ? textHoverColor : textColor)
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHoveringClock = hovering
                onBottomNavHover(hovering)
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }

            Text("•")
                .foregroundColor(.gray)

            // AI Action Button
            Button(action: {
                if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    isAILoading = true
                    showAIResult = true
                    Task {
                        do {
                            let result = try await aiService.generateText(
                                prompt: "Please reflect on the following journal entry. Provide insights, connections, and gentle challenges. Keep it conversational.",
                                systemPrompt: AppSettings.aiChatPrompt
                            )
                            DispatchQueue.main.async {
                                aiResultText = result
                                isAILoading = false
                            }
                        } catch {
                            DispatchQueue.main.async {
                                aiResultText = "Error: \(error.localizedDescription)"
                                isAILoading = false
                            }
                        }
                    }
                }
            }) {
                Image(systemName: "sparkles")
                    .foregroundColor(isHoveringAI ? textHoverColor : textColor)
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHoveringAI = hovering
                onBottomNavHover(hovering)
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }
            .popover(isPresented: $showAIResult) {
                VStack(alignment: .leading) {
                    HStack {
                        Text("AI Reflection")
                            .font(.headline)
                        Spacer()
                        Button(action: { showAIResult = false }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.bottom, 8)

                    if isAILoading {
                        ProgressView("Reflecting...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ScrollView {
                            Text(aiResultText)
                                .font(.body)
                                .lineSpacing(4)
                                .padding(.vertical, 4)
                        }
                    }
                }
                .padding()
                .frame(width: 400, height: 500)
            }

            Text("•")
                .foregroundColor(.gray)

            // Settings Button
            Button(action: {
                showSettings = true
            }) {
                Image(systemName: "gear")
                    .foregroundColor(isHoveringSettings ? textHoverColor : textColor)
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHoveringSettings = hovering
                onBottomNavHover(hovering)
                if hovering {
                    NSCursor.pointingHand.push()
                } else {
                    NSCursor.pop()
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(preferencesService: preferencesService, aiService: aiService)
            }
        }
        .padding(8)
        .cornerRadius(6)
        .onHover { hovering in
            onBottomNavHover(hovering)
        }
    }
} 