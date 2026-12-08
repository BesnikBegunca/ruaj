# Ruaj

Aplikacion muzike për iOS dhe Android, në stilin e OManager dhe Spotify. Kërkon këngë te **Kërko**, i shkarkon me një klik dhe i luan **pa rrjet**.

Ndërtuar me Flutter. Dizajni është në canvas-in "Ruaj – Downloader App (iOS & Android)".

## Çfarë bën

| Ekrani | Funksioni |
|---|---|
| **Kërko** | Kërkim me pamjen e aplikacionit (zhanre, kërkimet e fundit, rezultate me kopertinë). Shigjeta ⬇ e shkarkon menjëherë; mund të ngjitësh edhe një lidhje. |
| **Shkarkimet** | Shkarkimet në progres (përqindja, MB, shpejtësia, anulimi), ato që dështuan (riprovo) dhe skedarët e ruajtur. Mund t'i kërkosh dhe t'i filtrosh: Të gjitha / Video / Muzikë. |
| **Muzika** | Të gjitha këngët e ruajtura dhe butoni "Luaj të gjitha". |
| **Luajtësi** | Luajtës muzike pa rrjet: përziej, i mëparshmi/tjetri, përsërit, shiriti i kohës dhe radha. Videot hapen në luajtës të plotë. |
| **Skedarët** | Hapësira që zë aplikacioni (video/muzikë). Rrëshqit majtas ose shtyp gjatë për të fshirë. |

Pamja ndryshon sipas platformës. Në iOS përdoren CupertinoTabBar, kontrolli me segmente dhe dialogët e iOS. Në Android përdoren Material 3: NavigationBar, FilterChip, FAB i zgjeruar dhe paneli me qoshe 28px.

## Si ta nisësh

Duhet Flutter 3.27 ose më i ri.

```bash
git clone https://github.com/BesnikBegunca/ruaj
cd ruaj

# Krijon skedarët e Android/iOS që mungojnë (nuk prek lib/, AndroidManifest.xml dhe Info.plist)
flutter create --org com.besnikbegunca --project-name ruaj --platforms=android,ios .

flutter pub get
dart run flutter_launcher_icons   # vendos ikonën (logo "Vala")
flutter run                          # versioni për dyqane (pa YouTube)
flutter run -t lib/main_youtube.dart # versioni personal me YouTube
```

APK për Android:

```bash
flutter build apk --release
# build/app/outputs/flutter-apk/app-release.apk
```

iPhone: hap `ios/Runner.xcworkspace` në Xcode, zgjidh ekipin tënd te *Signing & Capabilities* dhe nise në telefon.

## Ku ruhen skedarët

Skedarët ruhen në dosjen e aplikacionit: `Documents/Ruaj/`. Në iPhone duken edhe te aplikacioni **Files → On My iPhone → Ruaj**, sepse në `Info.plist` është aktivizuar `UIFileSharingEnabled`.

## Kufizime që duhet t'i dish

- **Cilësia e videos:** YouTube jep figurë dhe zë në një skedar të vetëm zakonisht vetëm deri në 360p, ndonjëherë 720p. Për 1080p, figura dhe zëri shkarkohen veçmas dhe duhen bashkuar me FFmpeg. Kjo mund të shtohet më vonë me `ffmpeg_kit_flutter_new`.
- **MP3:** audio ruhet si M4A (AAC), sepse kthimi në MP3 kërkon FFmpeg. M4A luhet në çdo telefon dhe kompjuter.
- **Muzika në sfond:** në iOS muzika vazhdon kur fiket ekrani (`UIBackgroundModes: audio`). Për kontrollet në ekranin e kyçur dhe njoftimin në Android shtohet më vonë `just_audio_background`.
- **Store-t:** Google Play dhe App Store nuk i pranojnë aplikacionet që shkarkojnë nga YouTube. Versioni për Android shpërndahet si APK. Në iPhone instalohet nga Xcode/TestFlight vetëm për përdorim personal.
- Nëse YouTube ndryshon diçka dhe shkarkimi fillon të dështojë, përditëso paketën: `flutter pub upgrade youtube_explode_dart`.

## Struktura

```
lib/
  main.dart                 – aplikacioni dhe navigimi poshtë (iOS/Android)
  theme.dart                – ngjyrat e dizajnit dhe formatimi i MB/kohës
  models/download_item.dart – të dhënat e një shkarkimi
  services/
    youtube_service.dart    – lexon formatet e videos (youtube_explode_dart)
    download_manager.dart   – shkarkimi, progresi dhe lista e ruajtur
  screens/
    search_screen.dart      – kërkimi dhe shkarkimi me një klik
    music_screen.dart       – muzika
    files_screen.dart       – skedarët dhe hapësira
    player_screen.dart      – luajtësi i muzikës dhe i videos
  widgets/
    mini_player.dart        – luajtësi i vogël mbi menunë
    spotify.dart            – titujt, çipat, kopertina, butoni play
    media_tiles.dart        – rreshtat e listave
```
