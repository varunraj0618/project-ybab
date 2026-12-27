# Little Bean for iPhone

The current Little Bean, the one built as a Claude artifact, as an iPhone app. A small Swift app shows the same page from files inside the app and adds what the page used Claude for:

| Was in Claude | Now in the app |
|---|---|
| Artifact database | One file on the iPhone (`LogStore.swift`) |
| Google Calendar alert after a feed | iPhone notification (`FeedAlert.swift`) |
| Safari haptic workaround | Real haptics |
| Google Fonts | Font bundled in the app, so it works offline |

There is no account and no sync: logs stay on that iPhone. Use Settings, Export backup before deleting the app. The older SwiftUI app in `ios/` is separate and untouched.

## Install

Needs Xcode 26 or later and an iPhone on iOS 17.5 or later.

1. Open `iphone/LittleBean.xcodeproj`.
2. Select the blue **LittleBean** project, then the **LittleBean** target, then **Signing & Capabilities**, and choose your team.
3. Connect the iPhone, choose it as the run destination, and press Run.

With a free Apple Account the app stops opening after 7 days. Run it from Xcode again, without deleting it, and the logs are still there.

## Update from the artifact

Save the artifact's `index.html`, `learn.js`, `content.json` and `illustrations/` to a folder, then:

```bash
python3 iphone/scripts/import_artifact.py <folder>
```

Do not edit `Web/` by hand. It is generated from the artifact plus `NativeWeb/`.

## Bring logs over

`scripts/artifact_logs_to_backup.py` turns database exports from the artifact into a backup file for Settings, Import logs. Importing adds what is missing and never changes an entry that is already on the phone. This repository is public, so never commit that file.
