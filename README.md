# Bee's Medical — bemor mobil ilovasi

Flutter (iOS / Android / web). Hozircha **demo**: ma'lumotlar `lib/data.dart` dagi namunaviy ro'yxatlar,
API'ga ulanmagan.

## Ekranlar

- Kirish: til → telefon raqam (Kirish / Ro'yxatdan o'tish) → SMS kod → profil.
  Ro'yxatdan o'tmoqchi bo'lgan raqam bazada bo'lsa — "Raqam ro'yxatdan o'tgan" → Kirish.
- Asosiy: Bee's Plus banneri, jonli navbat, tezkor tugmalar, shifokorlar, mutaxassisliklar.
- Shifokorlar (jonli navbat), shifokor sahifasi, navbat olish.
- Bees AI, Navbat (chipta), Profil, Sozlamalar (yorug'/qorong'i, UZ/EN/RU).
- Bee's Plus: taklif, oila a'zolari, to'lov (demo), a'zolik.
- Tahlillar, Retseptlar, Klinikalar.

Demo: ro'yxatdan o'tgan raqam — `90 123 45 67`, SMS kod — istalgan 6 ta raqam.

## Ishga tushirish

```bash
flutter pub get
flutter run -d chrome          # yoki: flutter build web --release
flutter test
```

## API (keyingi qadam)

Telefon + SMS kod endpointlari `bees_medical` repozitoriyasidagi API'da:

- `POST /api/users/auth/phone/start` — `{ phone: "+998901234567", mode: "login" | "register" }`
  - `409 PHONE_EXISTS` → kirishga, `404 PHONE_NOT_REGISTERED` → ro'yxatdan o'tishga yo'naltiriladi
- `POST /api/users/auth/phone/verify` — `{ challengeId, code }`
- `POST /api/users/auth/phone/register` — `{ registrationToken, firstName, ... }`

So'rovlarda `X-API-Key` (mobil kalit, `API_KEY_MOBILE`) bo'ladi. SMS Eskiz.uz orqali yuboriladi.
