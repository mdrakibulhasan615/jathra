# iPhone: not possible yet

There is no iPhone version of Jathra. The project is Android only: it has no `ios` folder.
An iPhone app also cannot be built on Windows.

## What you need

1. A Mac with Xcode, or a paid cloud build service that uses Macs.
2. An Apple ID.
   - Free: install on your own iPhone only. The app stops after 7 days, then you install it again.
   - Apple Developer Program (99 USD each year): needed for TestFlight and the App Store.
3. Development work to add iOS:
   - Create the iOS project: `flutter create --platforms=ios .`
   - Set up the two maps (Mapbox and MapLibre) for iOS.
   - Create a Google sign-in client for iOS.
   - Add the permission texts for photos and camera.
   - Test every screen on an iPhone.
   - For the App Store: add "Sign in with Apple", because the app offers Google sign-in.

These steps are not tested. Treat them as a starting list.

## Install on your own iPhone, after the iOS work is done

1. Connect the iPhone to the Mac.
2. On the iPhone, turn on **Settings > Privacy & Security > Developer Mode**.
3. In Xcode, open `ios/Runner.xcworkspace`. Under **Signing & Capabilities**, select your Apple ID.
4. Run:

```bash
flutter run --release --dart-define-from-file=env.local.json
```

5. On the iPhone, trust your developer profile in **Settings > General > VPN & Device Management**.
