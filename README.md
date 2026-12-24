# CALI (iOS / iPadOS Standalone)

Native OLED-black SwiftUI + WidgetKit calisthenics training tracker for iPhone and iPad.

## Features
- **100% local & offline-first**: No server or login required. All workouts, weights, notes, custom plans, and progress photos are stored locally on the device with iOS file protection.
- **Calendar (Mon–Sun)**: Quick workout logging, PR stars, monthly notes, and next-workout rotation suggestions.
- **Skill Progression Tree**: Preloaded with 7 reset skill progression templates (HSPU, Muscle-Up, Pistol Squat, L-Sit, Front Lever, Planche, Human Flag) — fully editable and extensible.
- **Rest & Hold Timer**: Calm audio cues and background timer reconciliation.
- **Progress Photos & Guides**: Local camera/library progress gallery with before/after comparison, plus editable weekly split, nutrition checklist, and training pillars.
- **Analytics & Backup**: Monthly bar chart, 20-week heatmap, push/pull balance, weight trend chart, JSON backup export/import, and local data reset.
- **Home Screen Widgets**: Small, Medium, Large, and Extra Large (iPad) WidgetKit widgets synced locally via App Group.

## Setup & Build

1. Update `bundleIdPrefix`, `PRODUCT_BUNDLE_IDENTIFIER`, `CFBundleURLName`, and `com.apple.security.application-groups` in `project.yml` to your own reverse-domain identifier (replace `com.example`).
2. Generate the Xcode project:
   ```bash
   brew install xcodegen
   xcodegen generate
   ```
3. Open `CALI.xcodeproj` in Xcode 16+ (iOS 17.0+), select your Apple Developer Team under Signing & Capabilities, and build/archive.
4. An unsigned `.ipa` workflow is also included in `.github/workflows/build-ipa.yml`.
