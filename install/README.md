# Install Jathra on a phone

| Phone | Can you install it now? | Read |
|---|---|---|
| Android 7 or newer, 64-bit | **Yes** | Below |
| iPhone | **No, not yet** | [ios/README.md](ios/README.md) |

## What is in this folder

| File | What it is |
|---|---|
| `android/jathra.apk` | The app. Version 0.1.0, about 79 MB. It is not on GitHub: copy it from the laptop. |
| `android/build-apk.ps1` | Builds a new `jathra.apk` from the latest code. |
| `android/install-usb.ps1` | Installs `jathra.apk` on a phone connected by USB. |
| `ios/README.md` | What is missing for iPhone. |

## Android, way 1: send the file (no cable)

1. Send `android/jathra.apk` to the phone. Use Google Drive, Telegram, or a USB file copy.
2. On the phone, open the file.
3. Android asks to allow installs from this source. Allow it. Go back.
4. Tap **Install**.
5. Play Protect can warn about an unknown app. Tap **More details**, then **Install anyway**.
6. Open **Jathra**.
7. Optional: turn off "Install unknown apps" again.

## Android, way 2: USB cable

1. On the phone, open **Settings > About phone**. Tap **Build number** 7 times.
2. Open **Settings > Developer options**. Turn on **USB debugging**.
3. Connect the phone to the laptop. On the phone, tap **Allow**.
4. In PowerShell, in the project folder, run:

```powershell
powershell -ExecutionPolicy Bypass -File install\android\install-usb.ps1
```

## First use

- The app works without an account. The data then stays on that phone only.
- To back up and sync, open **Settings** and sign in with email or Google.
- Photos and Friends need sign-in.
- The maps need an internet connection the first time.

## Update to a newer version

1. In PowerShell, in the project folder, run:

```powershell
powershell -ExecutionPolicy Bypass -File install\android\build-apk.ps1
```

2. Install the new `jathra.apk` over the old app. Your data stays.

## Problems

| Message | What to do |
|---|---|
| "App not installed" | The old app has a different signing key, or is newer. Sign in and let it sync. Uninstall it. Install again. Data that is only on the phone is lost. |
| "There was a problem parsing the package" | The file is damaged, or the phone is older than Android 7. Copy the file again. |
| Google sign-in fails | Use email sign-in. Google sign-in works only for builds made on this laptop. |

## Important limits

- This is a **test build**. It is signed with the laptop's debug key, not a release key. Do not upload it to the Play Store.
- Before a public release, create a release key and `android/key.properties`. Testers must then uninstall once.
- The APK contains the app's public keys for Supabase, Mapbox and Google. Share it only with people you trust.
