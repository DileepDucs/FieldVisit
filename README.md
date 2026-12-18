# FieldVisit

An offline-first iOS app for field agents. Log shop visits, review today's visits, and track synchronization without requiring a live backend.

## Screenshots

| Today's visits | Log a visit |
| :---: | :---: |
| <img src="Demo/Screenshots/Visits.png" alt="Today's visits showing synchronized records" width="300"> | <img src="Demo/Screenshots/LogVisit.png" alt="Log visit form with shop name, outcome and note" width="300"> |

## Screen recording

[Watch the 53-second FieldVisit demo](Demo/FieldVisit-Demo.mp4) showing visit creation, offline retry status, and automatic synchronization after reconnecting.

## Run

Requires Xcode and an iOS 17+ simulator or device.

Open `FieldVisit.xcodeproj`, select an iPhone simulator, and press Run (⌘R). Run the tests with ⌘U, or from the repository root:

```sh
xcodebuild test -scheme FieldVisit -destination 'platform=iOS Simulator,name=iPhone 17'
```

Select an installed simulator if its name differs.

## Try offline mode

Turn on **Simulate offline**, log a visit, and note its retry status. Turn offline mode off to synchronize it. Quit and reopen the app to verify local persistence. The simulation resets to online on relaunch. The fake API deliberately fails while offline and replaces records by UUID to model an idempotent endpoint.

## Architecture

SwiftUI reads from SwiftData. A main-actor repository persists changes before synchronization. The sync engine serializes uploads, retries with capped exponential backoff, and recovers interrupted visits on launch. A protocol isolates the API and a local actor implements the mock server.

## Next step

Connect a real authenticated API, including server-side idempotency and integration tests for network interruptions. The current demo retries while the app is active and on relaunch.
