# FieldVisit

An offline-first iOS app for field agents. Log shop visits, review today's visits, and track synchronization without requiring a live backend.

## Run

Requires Xcode and an iOS 17+ simulator or device.

Open `FieldVisit.xcodeproj`, select an iPhone simulator, and press Run (⌘R). Run the tests with ⌘U, or from the repository root:

```sh
xcodebuild test -scheme FieldVisit -destination 'platform=iOS Simulator,name=iPhone 17'
```

Select an installed simulator if its name differs.

## Try offline mode

Turn on **Simulate offline**, log a visit, and note its retry status. Quit and reopen the app to verify local persistence. Turn offline mode off and the visit will synchronize. The fake API deliberately fails while offline and replaces records by UUID to model an idempotent endpoint.

## Architecture

SwiftUI reads from SwiftData. A main-actor repository persists changes before synchronization. The sync engine serializes uploads, retries with capped exponential backoff, and recovers interrupted visits on launch. A protocol isolates the API and a local actor implements the mock server.

## Next step

Connect a real authenticated API, including server-side idempotency and integration tests for network interruptions. The current demo retries while the app is active and on relaunch.
