# ytmusic-quest

Run the YouTube Music Android app on **Meta Quest 3 / 3S** (no Google Play Services) as a 2D panel app.

> **This repo contains no Google APKs.** You supply your own YouTube Music APK; the script patches it locally.
> Only the compatibility patch (`GmsCore support`) is applied. No ad-blocking or Premium-feature patches.

## How it works

Quest's Horizon OS has no Google Play Services, so YouTube Music cannot sign in. The
[ReVanced](https://revanced.app) `GmsCore support` patch reroutes the app's Play Services
calls to [ReVanced GmsCore](https://github.com/ReVanced/GmsCore) (a microG fork), which
installs as a normal app.

## Requirements

- Windows 10/11 + PowerShell 7
- Quest with **Developer Mode** enabled (Meta Horizon app → Devices → Developer Mode)
- USB-C cable, plus USB debugging approved in the headset
- A YouTube Music APK (**arm64-v8a**, single APK, not a split `.apks`/`.xapk`)

Everything else (JDK 21, adb, revanced-cli, patches, GmsCore) is downloaded into `tools/` automatically.

## Usage

```powershell
.\build.ps1 -Apk C:\path\to\youtube-music.apk -Install
```

Then, in the headset:

1. Open **GmsCore** (Library → Unknown Sources) → Accounts → add your Google account.
2. Allow the battery-optimisation exception when prompted.
3. Open **YouTube Music** → Sign in.

## Tested

| Device | App version | GmsCore | Result |
|---|---|---|---|
| Quest 3S (Horizon OS, SDK 34) | 9.47.52 | 0.3.13.2.250932 | Launches, GmsCore connects, sign-in screen OK |

`Spoof video streams` fails to apply on 9.47.52 (newer than the supported versions). If playback
breaks, use a supported version (`8.40.54` at the time of writing) and add `-SpoofStreams`.

Check supported versions:

```powershell
.\tools\jdk\*\bin\java.exe -jar .\tools\revanced-cli.jar list-versions -f com.google.android.apps.youtube.music -p .\tools\patches.rvp -b
```

## Disclaimer

Not affiliated with Google, YouTube, Meta or ReVanced. For personal use with your own account.
Respect YouTube's Terms of Service. Do not redistribute patched APKs.

## License

MIT for the scripts in this repo.
