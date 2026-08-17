# Wake Word Trigger App 🎙️⚡

A modular, cross-platform Flutter application for real-time **custom wake-word detection** (Keyword Spotting / KWS) and automated action dispatching.

---

## 🎯 Project Goal: What We Want to Do

The goal of this project is to build an extensible mobile voice detection platform where saying a custom wake word (default: **`"humbl"`**) triggers specific mobile actions (such as haptic alerts, UI events, webhooks, or device controls).

Key objectives:
1. **Multi-Engine Switching:** Allow users to dynamically switch between different speech detection engines via a dropdown UI.
2. **Native OS STT Integration:** Leverage built-in on-device/cloud speech recognizers provided by **Android** (`SpeechRecognizer`) and **iOS** (`SFSpeechRecognizer`).
3. **Offline Neural Network Detection:** Support offline, low-power keyword spotting models via **Sherpa-ONNX** (and extensible to Picovoice Porcupine or openWakeWord).
4. **Phonetic & Fuzzy Matching:** Handle acoustic variations of custom words (e.g., matching `"humbl"`, `"humble"`, `"humbled"`).
5. **Real-time Feedback & History:** Provide immediate visual indicators, live audio transcript streams, and an actionable detection history log.

---

## ✅ What Has Already Been Done

### 1. Modular Engine Architecture (Strategy Pattern)
* **[`VoiceDetectorService`](file:///lib/services/voice_detector_interface.dart):** Abstract interface providing standard lifecycle methods (`initialize`, `startListening`, `stopListening`, and callbacks).
* **[`NativeSttDetector`](file:///lib/services/native_stt_detector.dart):**
  * Built using `speech_to_text` (wrapping Android `SpeechRecognizer` and Apple `SFSpeechRecognizer`).
  * Continuous listening loop with auto-restart on silent timeouts.
  * Phonetic normalization & debounce filter (prevents multiple duplicate triggers on a single spoken word).
* **[`SherpaOnnxDetector`](file:///lib/services/sherpa_onnx_detector.dart):**
  * Integrated `sherpa_onnx` engine for offline on-device neural network keyword spotting.
* **[`MockDetector`](file:///lib/services/mock_detector.dart):**
  * Simulation test engine allowing instant trigger testing without microphone access.

### 2. State Management & Controllers
* **[`VoiceDetectionController`](file:///lib/controllers/voice_detection_controller.dart):**
  * Central `ChangeNotifier` managing selected engine, listening states, live transcript stream, target keyword configuration, and haptic feedback.
  * Auto-resets highlight alerts and records every detection event with timestamp, confidence, and engine metadata.

### 3. Interactive User Interface
* **[`EngineSelectorCard`](file:///lib/widgets/engine_selector_card.dart):**
  * Dropdown selector to switch dynamically between **Native STT (Android/iOS)**, **Sherpa-ONNX**, and **Simulator Mode**.
  * Custom wake-word editor allowing users to modify the target word on the fly.
* **[`LiveStatusCard`](file:///lib/widgets/live_status_card.dart):**
  * Animated pulsing mic visualizer with status badges (`Listening`, `Idle`, `Error`).
  * Real-time live subtitle stream showing words heard by the engine.
  * "Test Trigger" quick-action button.
* **[`DetectionBanner`](file:///lib/widgets/detection_banner.dart):**
  * Hero visual banner that illuminates green and triggers device haptics when `"humbl"` is spotted.
* **[`DetectionHistoryList`](file:///lib/widgets/detection_history_list.dart):**
  * Real-time list logging every detection event with formatted time (`HH:mm:ss`), confidence level, engine badge, and clear history action.

### 4. Platform Permissions Configured
* **Android (`android/app/src/main/AndroidManifest.xml`):**
  * `RECORD_AUDIO`, `INTERNET`, `BLUETOOTH`, `BLUETOOTH_CONNECT`, and `android.speech.RecognitionService` intent queries.
* **iOS (`ios/Runner/Info.plist`):**
  * `NSSpeechRecognitionUsageDescription` and `NSMicrophoneUsageDescription`.

---

## 🛠️ Architecture Overview

```
lib/
├── controllers/
│   └── voice_detection_controller.dart  # Central state & trigger coordinator
├── models/
│   ├── detection_event.dart             # Model for detection timestamp, confidence, transcript
│   └── engine_type.dart                 # Enum & UI helpers for detection engines
├── screens/
│   └── home_screen.dart                 # Main application dashboard
├── services/
│   ├── mock_detector.dart               # Test simulator engine
│   ├── native_stt_detector.dart         # Android/iOS native STT implementation
│   ├── sherpa_onnx_detector.dart        # Sherpa-ONNX offline KWS implementation
│   └── voice_detector_interface.dart    # Abstract detection engine contract
└── widgets/
    ├── detection_banner.dart            # Glowing trigger alert card
    ├── detection_history_list.dart      # Real-time logged detections list
    ├── engine_selector_card.dart        # Engine dropdown & keyword configuration
    └── live_status_card.dart            # Animated mic visualizer & live subtitles
```

---

## 🚀 How to Run the Project

### Prerequisites
* Flutter SDK (3.12+ recommended)
* Android Studio / Xcode

### Run the App
```bash
# Get dependencies
flutter pub get

# Run on connected device / emulator
flutter run
```

---

## 📋 Roadmap & Next Steps
- [ ] Bundle pre-trained Sherpa-ONNX model files (e.g. streaming Zipformer or KWS encoder) in `assets/`.
- [ ] Add Android Foreground Service for continuous background listening with screen off.
- [ ] Add configurable action triggers (e.g. flashlight toggle, HTTP webhook, custom sound).
