# Glyde Flutter Migration Plan

**Goal:** Modify `glyde_flutter` to exactly emulate the Glyde Expo Go app, including speech recognition, speech (TTS), and displaying what the user says. AI responses will be "Got it." for now.

---

## 1. Source Reference (Expo Go)

| Feature | Location | Notes |
|---------|----------|-------|
| Main chat screen | `glyde/app/(tabs)/index.tsx` | 409 lines, press-to-speak flow |
| Speech recognition | `expo-speech-recognition` | `ExpoSpeechRecognitionModule` with `en-US`, `interimResults`, `continuous` |
| Wavy border | `glyde/components/wavy-border.tsx` | Animated SVG border during recording |
| Streaming text | `glyde/components/streaming-text.tsx` | Word-by-word reveal for assistant messages |
| Theme | `glyde/constants/theme.ts` | Dark green (#009102 primary, #9dff3b accent) |
| Tab layout | `glyde/app/(tabs)/_layout.tsx` | Chat + Explore, floating tab bar |

---

## 2. Dependencies to Add

Add to `pubspec.yaml`:

```yaml
dependencies:
  speech_to_text: ^7.2.0    # Speech recognition (STT)
  flutter_tts: ^4.2.2      # Text-to-speech (TTS)
  flutter_svg: ^2.0.10     # For wavy border animation
```

**Platform setup:**
- **Android:** Add `RECORD_AUDIO` and `INTERNET` permissions in `android/app/src/main/AndroidManifest.xml`
- **iOS:** Add `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription` in `ios/Runner/Info.plist`

---

## 3. Project Structure

```
lib/
├── main.dart                 # App entry, theme, MaterialApp
├── app.dart                 # Root widget with theme provider
├── constants/
│   └── theme.dart           # Colors, typography (match Expo theme.ts)
├── screens/
│   ├── chat_screen.dart     # Main chat with speech (emulates index.tsx)
│   └── explore_screen.dart  # Placeholder "Coming soon"
├── widgets/
│   ├── wavy_border.dart     # Animated border during recording
│   ├── streaming_text.dart  # Word-by-word reveal for assistant
│   └── chat_tab_bar.dart    # Floating bottom tab bar
└── services/
    └── speech_service.dart  # Wrapper for speech_to_text + flutter_tts
```

---

## 4. Theme (Match Expo Exactly)

From `glyde/constants/theme.ts`:

| Token | Dark | Light |
|-------|------|-------|
| text | #dcdcdc | #131313 |
| background | rgb(14,14,14) | #deffdc |
| primary | #009102 | #009102 |
| secondary | #deffdc | #131313 |
| accent / tint | #9dff3b | #009102 |
| tabIconDefault | #6b7a6a | #6b7a6a |
| border | #2a3329 | #b8e0b6 |
| card | rgb(14,14,14) | #c8ffc6 |

---

## 5. Chat Screen – Core Flow (Match Expo)

1. **Header:** "Glyde by ACS" centered, small rounded font, primary color
2. **Message list:** 
   - User messages: right-aligned, secondary color
   - Assistant messages: left-aligned, streaming text animation
   - Max width 88%, horizontal padding 28
3. **Press-to-speak zone:**
   - Large touch area at bottom (height: `insets.bottom + 96 + 100`)
   - Footer text: "Press to speak" / "Press again to stop"
   - On first press → start recording, show wavy border, disable scroll
   - On second press → stop, add user message + assistant "Got it."
4. **Show what we say:**
   - During recording: show live transcript in a temporary bubble or footer area
   - After stop: transcript becomes the user message bubble
5. **No speech detected:** Show dialog with "Try again", "Send anyway", "Cancel"

---

## 6. Speech Recognition (speech_to_text)

- **Config:** `localeId: 'en_US'`, `partialResults: true`, `listenFor: Duration(seconds: 30)` (or longer for continuous)
- **Flow:**
  - `listen()` on first press
  - Accumulate `onResult` partial/final transcripts into a string
  - `stop()` on second press
  - Use accumulated transcript as user message
- **Permissions:** Request before first `listen()`; show alert if denied
- **Live transcript:** Update UI on each `onResult` so user sees what they say in real time

---

## 7. Speech / TTS (flutter_tts)

- **For now:** Optional – AI says "Got it." via TTS after each user message
- **Setup:** `await flutterTts.setLanguage('en-US')`, `await flutterTts.speak('Got it.')`
- **Future:** Can be toggled or extended for full assistant responses

---

## 8. Wavy Border Widget

- **Behavior:** Animated SVG path around screen edges during recording
- **Params:** `primaryColor`, `accentColor`, `width`, `height`
- **Animation:** Sine wave along rectangle, 4s cycle, gradient primary → accent → primary
- **Flutter:** Use `flutter_svg` + `CustomPainter` or `AnimatedBuilder` with `AnimationController`

---

## 9. Streaming Text Widget

- **Behavior:** Word-by-word reveal with slight delay (50–140ms per word, longer after punctuation)
- **Use:** Assistant messages only
- **Flutter:** `Timer` or `Future.delayed` to increment visible word count; last word can have fade-in

---

## 10. Tab Layout

- **Tabs:** Chat (main), Explore (placeholder)
- **Style:** Floating tab bar, 64px height, 28px radius, 24px horizontal margin, 16px bottom inset
- **Icons:** Chat (bubble), Explore (sparkles)
- **Chat tab:** Long-press menu for "New conversation" / "Clear chat" (optional for v1)

---

## 11. Implementation Order

| Step | Task | Files |
|------|------|-------|
| 1 | Add dependencies, platform permissions | `pubspec.yaml`, `AndroidManifest.xml`, `Info.plist` |
| 2 | Create theme constants | `lib/constants/theme.dart` |
| 3 | Create `SpeechService` (STT + TTS) | `lib/services/speech_service.dart` |
| 4 | Create `WavyBorder` widget | `lib/widgets/wavy_border.dart` |
| 5 | Create `StreamingText` widget | `lib/widgets/streaming_text.dart` |
| 6 | Build `ChatScreen` with press-to-speak, live transcript, messages | `lib/screens/chat_screen.dart` |
| 7 | Build `ExploreScreen` placeholder | `lib/screens/explore_screen.dart` |
| 8 | Add tab navigation + floating tab bar | `lib/app.dart` or `lib/main.dart` |
| 9 | Wire TTS to speak "Got it." after each user message | `lib/screens/chat_screen.dart` |
| 10 | Test on iOS/Android, fix permissions and edge cases | — |

---

## 12. Key Code Snippets (Reference)

### Speech recognition start (Expo → Flutter)

**Expo:**
```ts
await ExpoSpeechRecognitionModule.start({
  lang: 'en-US',
  interimResults: true,
  continuous: true,
});
```

**Flutter (speech_to_text):**
```dart
await _speech.listen(
  onResult: (result) => _onResult(result),
  localeId: 'en_US',
  partialResults: true,
  listenFor: Duration(seconds: 30),
);
```

### Add user + assistant reply (Expo logic)

```ts
setMessages(prev => [...prev, { id: userId, role: 'user', content: userContent }]);
setTimeout(() => {
  setMessages(prev => [...prev, { id: assistantId, role: 'assistant', content: 'Got it.' }]);
}, 400);
```

---

## 13. Out of Scope (Phase 1)

- Editable user messages (tap to edit last message)
- Long-press menu on Chat tab
- Full AI integration (only "Got it." for now)
- Explore tab content

---

## 14. Success Criteria

- [ ] Press to speak → recording starts, wavy border visible
- [ ] Live transcript shown while speaking
- [ ] Press again → stop, user message appears with transcript, assistant replies "Got it."
- [ ] TTS speaks "Got it." after each user message
- [ ] No speech detected → dialog with Try again / Send anyway / Cancel
- [ ] Theme matches Expo (dark green)
- [ ] Tab bar with Chat + Explore
- [ ] Works on iOS and Android
