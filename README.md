# SOLACE 🌿

A mindful mental wellness and journaling app for iOS, crafted with SwiftUI.

SOLACE blends daily reflection, guided breathing, and mood analytics into a peaceful, distraction-free environment to help you reflect, ground yourself, and build daily calm.

---

## ✨ Features

- **Journal**: write with daily prompts, tag, search, edit, delete and export. Saved on the device.
- **Mood check-in**: one tap a day, with streak and 30-day mood charts.
- **Breathing and grounding**: 4-7-8, box and even breathing, 5-4-3-2-1 senses, press-and-hold.
- **Sounds**: rain, ocean and singing bowl, generated in code.
- **Vitals**: heart rate, steps and calorie rings from Apple Health (read only).
- **Sleep**: last night from Apple Health, or typed in.
- **Name your friend**: the blob asks what to call it.
- **Friend**: private chat with the blob, answered on the device (Apple Intelligence phones; simple replies otherwise).
- **First-launch tour** led by the blob.
- **Interactive blob**: walks, reacts to taps, points at what needs attention.
- **Extras**: daily rituals, reminder, Face ID lock, helpline link, and a furry blob mascot.

---

## 🛠️ Project Structure

```
SOLACE/
├── SolaceApp.swift             # Application entry point
├── MainTabView.swift           # Primary navigation tabs
├── JournalView.swift           # Journaling interface
├── Views/                      # Reusable SwiftUI views and dashboard cards
├── Models/                     # Data models (e.g., JournalEntry)
├── Services/                   # Generated sounds and haptic feedback
├── Sources/DesignSystem/       # Prompts and quotes
└── Assets.xcassets             # App icons, colors, and media assets
```

---

## 🚀 Getting Started

### Prerequisites

- **macOS** with **a recent Xcode**
- **iOS 18.0+** (Simulator or physical device)
- **Swift 5**

### Running the App

1. Clone the repository:
   ```bash
   git clone https://github.com/VibecoderAaditiya/SOLACE.git
   cd SOLACE
   ```

2. Open the project in Xcode:
   ```bash
   open SOLACE.xcodeproj
   ```

3. Select an iOS simulator or connected device running iOS 18.0 or later.
4. Press **⌘ + R** (or click the **Run** button) to build and run.

---

## 📄 License

This project is licensed under the MIT License.
