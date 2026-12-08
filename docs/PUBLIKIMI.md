# Si publikohet Ruaj

GitHub ndërton në çdo ndryshim (faqja **Releases**):

| Skedari | Për çfarë |
|---|---|
| `Ruaj.apk` | Versioni për dyqane (pa YouTube) – për testim në Android |
| `Ruaj.aab` | Paketa për **Google Play** |
| `Ruaj-YouTube.apk` | Versioni personal me YouTube – **mos e ngarko në asnjë dyqan** |

## 1. Politika e privatësisë (e detyrueshme në të dy dyqanet)
GitHub → repo `ruaj` → **Settings → Pages** → Source: *Deploy from a branch*, Branch: `main`, Folder: `/docs` → Save.
Pas 1–2 minutash: `https://besnikbegunca.github.io/ruaj/privacy.html`

## 2. Google Play
1. Play Console → **Create app** → emri "Ruaj", kategoria *Music & Audio*, Free.
2. **Çelësi i ngarkimit** (një herë): `keytool -genkey -v -keystore ruaj-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
   Ruaje mirë, pa të nuk mund ta përditësosh aplikacionin. Pastaj shtoje në GitHub Secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`) që `Ruaj.aab` të nënshkruhet vetë.
3. **App content**: politika e privatësisë (lidhja më lart), Data safety → "No data collected", Ads → No.
4. **Foreground service** (Android 14+): deklaro *Media playback* – "Luajtja e muzikës në sfond që zgjedh përdoruesi".
5. **Internal testing** → ngarko `Ruaj.aab` → pastaj Production.

## 3. App Store
1. App Store Connect → Apps → **+** → Bundle ID `com.besnikbegunca.ruaj`, emri "Ruaj".
2. App Store Connect → Users and Access → Integrations → **App Store Connect API** → çelës me rolin *App Manager*.
   Shto te GitHub → Settings → Secrets and variables → Actions:
   - `ASC_KEY_ID` – Key ID
   - `ASC_ISSUER_ID` – Issuer ID
   - `ASC_KEY_P8` – gjithë përmbajtja e skedarit `AuthKey_XXXX.p8`
   - `APPLE_TEAM_ID` – Team ID (developer.apple.com → Membership details)
   Pastaj: GitHub → Actions → **iOS → TestFlight / App Store** → *Run workflow*. Build-i del te TestFlight pas ~15 min; nga aty e dërgon për rishikim.
3. App Privacy → **Data Not Collected**. Privacy Policy URL → lidhja më lart.
4. Rishikimi: përshkruaj aplikacionin si luajtës muzike për skedarët e përdoruesit (shih tekstin më poshtë). Mos përmend YouTube.

## Teksti për dyqanet

**Emri:** Ruaj – Luajtës muzike offline
**Nëntitulli (iOS, 30 shkronja):** Muzika jote, kudo, pa rrjet

**Përshkrimi i shkurtër (Play, 80 shkronja):**
Luajtës muzike offline: importo këngët e tua dhe dëgjoji kudo, edhe pa internet.

**Përshkrimi:**
Ruaj është luajtësi i muzikës tënde, i bukur dhe i thjeshtë.

• Importo këngët nga Files, iCloud, Google Drive ose nga kompjuteri
• Shkarko skedarë audio nga lidhje direkte (mp3, m4a, wav, flac…)
• Dëgjo pa internet, kudo
• Muzika vazhdon me ekran të fikur, me kontrollet në ekranin e kyçur
• Luajtës i vogël dhe disk që sillet kur luan muzika
• Përziej, përsërit, të preferuarat dhe radha e këngëve
• Pa llogari, pa reklama, pa mbledhje të dhënash

**Fjalët kyçe (iOS):** muzike,offline,mp3,luajtes,player,kenge,audio,m4a,flac,shqip
**Kategoria:** Music · **Mosha:** 4+
