# FieldVisit

![Swift](https://img.shields.io/badge/Swift-FA7343?style=flat&logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-007AFF?style=flat&logo=swift&logoColor=white)
![SwiftData](https://img.shields.io/badge/SwiftData-Persistence-5856D6)
![iOS](https://img.shields.io/badge/iOS-17%2B-000000?style=flat&logo=apple&logoColor=white)
![Xcode](https://img.shields.io/badge/Xcode-147EFB?style=flat&logo=xcode&logoColor=white)
![Tests](https://img.shields.io/badge/Tests-2%20passing-brightgreen)

An offline-first native iOS app for field agents who log shop visits in areas with unreliable connectivity.

The app saves each visit to the device before attempting synchronization, so a field agent can continue working when the network is unavailable.

## Screenshots

| Today's visits | Log a visit |
| :---: | :---: |
| <img src="Demo/Screenshots/Visits.png" alt="Today's visits showing synchronized records" width="300"> | <img src="Demo/Screenshots/LogVisit.png" alt="Log visit form with shop name, outcome and note" width="300"> |

## Screen recording

[Watch the 53-second FieldVisit demo](Demo/FieldVisit-Demo.mp4) showing an online visit, an offline visit with retry status, and successful synchronization when the connection returns.

## What's implemented

- **Today's visits** — daily visit list, total and synced counts, and per-visit sync status.
- **Visit form** — shop name, outcome and notes, with validation before saving.
- **Offline-first persistence** — SwiftData stores visits and sync metadata on the device across app launches.
- **Synchronization** — uploads through a protocol-based mock API, including a simulated offline mode.
- **Retry and recovery** — capped exponential backoff, manual retry, automatic retry while active, and recovery of interrupted uploads on relaunch.

## Technology stack

| Technology | How it is used |
| --- | --- |
| Swift | Domain models, value types and protocol-based contracts |
| SwiftUI | Native visit list, form, navigation and reactive UI |
| SwiftData | Persistent visits, timestamps and synchronization metadata |
| Swift Concurrency | Async uploads, actor-isolated mock API and serial sync processing |
| Observation | Observable synchronization state and UI error feedback |
| Swift Testing | Automated tests for upload failures, retries and interruption recovery |
| Xcode & Simulator | Build, run and verify the iOS app |
| OpenAI Codex | Architecture planning, implementation, documentation and test development |

## Architecture

The app is organized into focused layers, with SwiftData as the source of truth for the visit list. Dependencies are passed into the repository and sync engine explicitly.

```
SwiftUI Views
      │
      ▼
VisitRepository ─────────► SwiftData
      ▲
      │
SyncEngine ──────────────► VisitAPI (protocol)
                                  │
                                  ▼
                             MockVisitAPI (actor)
```

| Layer | Responsibility | Source |
| --- | --- | --- |
| Models | Visit details, outcomes, status and API payload | [Visit.swift](FieldVisit/Models/Visit.swift) |
| Persistence | Save locally, fetch outstanding visits and commit changes | [VisitRepository.swift](FieldVisit/Persistence/VisitRepository.swift) |
| Synchronization | Upload scheduling, retries and interrupted task recovery | [SyncEngine.swift](FieldVisit/Sync/SyncEngine.swift) |
| API | A replaceable upload contract and actor-based local server stub | [VisitAPI.swift](FieldVisit/Sync/VisitAPI.swift) |
| UI | Daily visits, sync status and visit entry | [Views](FieldVisit/Views/) |

### How offline synchronization works

1. Save a new visit locally with its unique UUID and `pending` status.
2. The sync engine reads outstanding visits and persists `syncing` before uploading.
3. On success, the visit is marked `synced`.
4. On failure, the visit is preserved as `failed`, with a persisted retry count and next retry time.
5. The engine retries eligible visits periodically. Restoring simulated connectivity or tapping Retry sync requests an immediate pass.
6. On relaunch, any previously interrupted `syncing` visit is requeued.

The mock API stores records in memory by UUID, modeling an idempotent server-side upsert. Retry delays increase exponentially up to 60 seconds. An active synchronization pass prevents concurrent uploads from creating duplicate work.

## Getting started

Requires Xcode 16 or later and an iOS 17+ simulator or device. There are no third-party runtime dependencies.

```sh
git clone https://github.com/DileepDucs/FieldVisit.git
cd FieldVisit
open FieldVisit.xcodeproj
```

Select an iPhone simulator and press **Run (⌘R)**.

### Test offline behavior

1. Log a visit while online and confirm it shows Synced.
2. Turn on **Simulate offline** and log another visit.
3. Confirm the second visit is visible locally with a retry status.
4. Turn offline mode off and watch synchronization complete.
5. Close and reopen the app. Both saved visits should be present.

The simulated connectivity switch resets to online on relaunch; the visit data and retry metadata are persisted.

## Unit tests

Two Swift Testing tests passed on the iPhone 17 Pro simulator.

| Test | Verifies |
| --- | --- |
| [failedUploadIsRetainedAndCanRetry](FieldVisitTests/SyncEngineTests.swift) | A failed upload retains the visit and succeeds after connectivity is restored. |
| [interruptionIsRecovered](FieldVisitTests/SyncEngineTests.swift) | A visit interrupted during synchronization is requeued and uploaded. |

Run the tests with **⌘U** or from the repository root:

```sh
xcodebuild test -scheme FieldVisit -destination 'platform=iOS Simulator,name=iPhone 17'
```

Select an installed simulator if its name differs.

## What I would improve with more time

Connect a real authenticated backend with server-side idempotency and connectivity monitoring, then add integration tests for intermittent network interruptions. The demo currently retries while the app is active and on relaunch.

## Author

Dileep Jaiswal · [GitHub](https://github.com/DileepDucs) · [LinkedIn](https://www.linkedin.com/in/dileepj/)
