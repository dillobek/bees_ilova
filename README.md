# Bee's Medical — bemor mobil ilovasi

Flutter (iOS / Android / web). Kirish API'ga ulangan; qolgan ma'lumotlar hozircha `lib/data.dart` dagi namunaviy ro'yxatlar.

## Ekranlar

- Kirish: til → telefon raqam (Kirish / Ro'yxatdan o'tish) → SMS kod → profil.
  Ro'yxatdan o'tmoqchi bo'lgan raqam bazada bo'lsa — "Raqam ro'yxatdan o'tgan" → Kirish.
- Asosiy: Bee's Plus banneri, jonli navbat, tezkor tugmalar, shifokorlar, mutaxassisliklar.
- Shifokorlar (jonli navbat), shifokor sahifasi, navbat olish.
- Bees AI, Navbat (chipta), Profil, Sozlamalar (yorug'/qorong'i, UZ/EN/RU).
- Bee's Plus: taklif, oila a'zolari, to'lov (demo), a'zolik.
- Tahlillar, Retseptlar, Klinikalar.

Demo rejimi (API_URL yo'q): ro'yxatdan o'tgan raqam — `90 123 45 67`, SMS kod — istalgan 6 ta raqam.

## Ishga tushirish

```bash
flutter pub get
flutter run -d chrome          # yoki: flutter build web --release
flutter test
```

## API

Kirish (telefon + SMS kod) `bees_medical` API'siga ulangan — `lib/api.dart`.
API manzili build paytida beriladi; bo'sh bo'lsa ilova demo rejimda ishlaydi.

```powershell
# app.bees.uz uchun (nginx /api ni API'ga uzatadi va mobil kalitni o'zi qo'shadi)
flutter build web --release --dart-define=API_URL=/api
```

> Git Bash'da `/api` yo'lga aylantirilib yuboriladi — buildni PowerShell'da qiling
> yoki oldidan `MSYS_NO_PATHCONV=1` qo'ying.

Server sozlamasi: `bees_medical/deploy/nginx/bees-app.conf` (ichida qadamlar yozilgan).

- `POST /api/users/auth/phone/start` — `{ phone: "+998901234567", mode: "login" | "register" }`
  - `409 PHONE_EXISTS` → kirishga, `404 PHONE_NOT_REGISTERED` → ro'yxatdan o'tishga yo'naltiriladi
- `POST /api/users/auth/phone/verify` — `{ challengeId, code }` → token yoki `registrationToken`
- `POST /api/users/auth/phone/register` — `{ registrationToken, firstName, ... }` → token

Shifokorlar, navbat, tahlillar va boshqa bo'limlar hali namunaviy ma'lumotlarda.
