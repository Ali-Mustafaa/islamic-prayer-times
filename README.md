# صلاتي – Salati

Shia prayer-times app (Flutter, Android first, iOS-ready).

## What it does
- **Prayer times** (Imsak, Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha, Islamic midnight), calculated on the device.
  The "Lebanon" method is fitted to al-Manar's published 2026 timetables (Beirut/Tyre/Baalbek within ±1 min);
  Tehran and Qum (Leva) methods are also available, plus per-prayer minute adjustments. Works offline, any city or GPS.
- **Azan** at each prayer with a per-prayer on/off and a per-prayer voice. Voices = files in `source/assets/azan/`
  (picked up automatically) + files the user uploads from their phone. Plays even when the app is closed
  (exact alarm → media foreground service), with a Stop button in the notification.
- **Ta'qibat** after each prayer: a reminder notification X minutes after the azan opens that prayer's ta'qibat
  (common + specific) with a Tasbih al-Zahra counter.
- **Du'a & ziyarat library** (Kumayl, Tawassul, al-Ahd, al-Sabah, Iftitah, Abu Hamza, Simat, Nudba, Ashura, Warith,
  Aminullah, Arbaeen, …), weekday du'as and ziyarat; long-press a paragraph to bookmark where you stopped,
  favourites, search, font size, tap counters for repeated lines (e.g. the 100 la'n of Ziyarat Ashura).
- **Shia Hijri calendar** with occasions and recommended acts; Hijri offset to follow your marja's moon sighting.
- **Tools**: Qibla compass, tasbih counter, monthly timetable (imsakiya), Ramadan (imsakiya + 30 daily du'as).
- Arabic (default) / English, dark mode.

## Adding azan voices
Drop `.mp3`/`.m4a`/`.ogg`/`.wav` files into `source/assets/azan/` and rebuild. The file name becomes the voice name.
Users can also add their own from Settings → Azan voices.

## Build
```
cd source
flutter pub get
flutter test
flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
```
Flutter SDK is at `C:\src\flutter` (add `C:\src\flutter\bin` to PATH).
Release builds are signed with the debug key for now — create an upload keystore before publishing to Play.

## Layout
- `source/lib/core/` – calculation (`prayer_calc.dart`), Hijri + occasions, settings, content loader, azan/alarms.
- `source/lib/ui/` – screens (home, library, reader, ta'qibat, tools, calendar, settings).
- `source/assets/content/` – texts (JSON) from Mafatih al-Jinan; `content_build/` holds the collected sources and fit scripts.
- `source/test/` – checks the calculation against al-Manar's timetables and that all content loads.
