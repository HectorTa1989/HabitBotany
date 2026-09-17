#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

xcrun swift test --package-path HabitBotanyCore
xcodebuild -project HabitBotany.xcodeproj \
  -scheme HabitBotany \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath DerivedData \
  CODE_SIGNING_ALLOWED=NO build

echo "Core tests and the iOS app/widget simulator build passed."
