# Repair Link

Two Flutter apps for phone repair technicians, sharing one package.

| Folder | What it is | Android package |
| --- | --- | --- |
| `apps/user` | The app your customers install | `com.gevintech.repairlink` |
| `apps/admin` | The app you use to manage everything | `com.gevintech.repairlink.admin` |
| `packages/repair_core` | Shared data layer, demo data, theme and widgets | |
| `firebase` | Security rules and their tests | |

First time? Follow [FIREBASE_SETUP.md](FIREBASE_SETUP.md).

## Build

```sh
cd apps/user        # or apps/admin
flutter build apk --release
```

Do not add `--target-platform`: the plugins still add folders for the other phone
types, so the app would install on them and then crash when it opens.

Add `--dart-define=DEMO=true` to try an app without Firebase. In demo mode the
data stays on the phone, so the two apps do not share anything.

## Test

```sh
(cd packages/repair_core && flutter test)
(cd apps/user && flutter test)
(cd apps/admin && flutter test)
(cd firebase && npm install && npm test)   # needs Java 25
```

## Ads

The app shows Google's **test ads** until you add your own AdMob IDs:

1. Put your AdMob *app* ID (it has a `~`) in
   `apps/user/android/app/src/main/AndroidManifest.xml`.
2. Build with your ad *unit* IDs (they have a `/`):
   `--dart-define=AD_BANNER=ca-app-pub-xxx/yyy --dart-define=AD_FULLSCREEN=ca-app-pub-xxx/zzz`

You can turn ads off, or change the time between full-screen ads, in the admin
app under **Settings & ads**.

## Good to know

- Searching reads the full parts, phones, files and IC lists. Firebase keeps a
  copy on the phone, but with thousands of groups and many users, watch the
  Firestore usage page.
- Notifications show inside the app. Alerts while the app is closed need a
  Firebase Cloud Function, which is not built yet.
- Release builds are signed with the debug key. Create your own signing key
  before you upload to the Play Store.
