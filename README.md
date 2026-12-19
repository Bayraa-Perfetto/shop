# Хүнсний дэлгүүр — 21+ барааны онлайн гэрээтэй (Flutter / Dart)

F.CSM317 Мобайл программчлал — бие даалтын ажил.

## Асуудал ба шийдэл
Онлайн дэлгүүрээр согтууруулах ундаа, тамхи зэрэг 21+ бараа зарахад насыг баталгаажуулах
хэрэгтэй. Энэ апп:
1. Бүртгэлийн үед төрсөн огноог авч насыг тооцно (21-ээс бага бол 21+ бараа сагсалж болохгүй).
2. 21+ бараатай захиалгыг баталгаажуулахдаа **онлайн гэрээ** үзүүлж, хэрэглэгч
   зөвшөөрөл өгөөд **гараар гарын үсэг зурна**.
3. Гарын үсгийг PNG болгон SQLite дахь захиалгатай хамт хадгална. Админ, хэрэглэгч хоёр харна.

## Ubuntu Linux дээр ажиллуулах
```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libsqlite3-dev
flutter create --platforms=linux,android .
flutter pub get
flutter run -d linux
```
Вэб хувилбар дэмжихгүй. Flutter 3.35 орчим буюу түүнээс шинэ хувилбар ашиглана.

## Ажиллуулах
```bash
flutter create .          # android/ios хавтас үүсгэнэ (lib, pubspec.yaml-г дарахгүй)
flutter pub get
flutter run
```
Админ нэвтрэх: `99999999` / `admin123`

## Бүтэц
```
lib/
  main.dart                  # эхлэл, Provider
  theme.dart                 # өнгө, фонт, 21+ тэмдэг
  models/models.dart         # AppUser, Product, CartItem, OrderModel
  db/database_helper.dart    # SQLite (sqflite): users, products, orders, order_items
  state/app_state.dart       # ChangeNotifier төлөв, бизнес логик
  widgets/signature_pad.dart # гарын үсгийн самбар (CustomPainter -> PNG)
  screens/
    login_screen.dart        # нэвтрэх + бүртгүүлэх
    shell.dart               # доод навигац
    home_screen.dart         # бараа, хайлт, ангилал
    product_detail_screen.dart
    cart_screen.dart         # сагс, хаяг, захиалах
    contract_screen.dart     # 21+ гэрээ + гарын үсэг
    orders_screen.dart       # миний захиалга
    profile_screen.dart
    admin_screen.dart        # бараа CRUD, захиалгын төлөв
```

## Өгөгдлийн сан (SQLite)
| Хүснэгт | Үндсэн талбар |
|---|---|
| users | id, name, phone, password_hash (SHA-256), birth_date, role |
| products | id, name, price, category, emoji, is_adult, stock, description |
| orders | id, user_id, total, status, created_at, address, signature (BLOB) |
| order_items | id, order_id, product_id, name, price, qty, is_adult |

## UI/UX — дэлгэцийн урсгал
```
Нэвтрэх ─► Бүртгүүлэх
   │
   ▼
[Дэлгүүр] ─► Барааны дэлгэрэнгүй ─► Сагсанд нэмэх
[Сагс] ─► (21+ бараатай бол) Гэрээ + гарын үсэг ─► Захиалга үүснэ
[Захиалга]   [Профайл]   [Админ: бараа CRUD, захиалгын төлөв]
```
Өнгө: үндсэн `#2E7D32` (ногоон), 21+ тэмдэг `#E65100` (улбар), дэвсгэр `#F5F7F5`.
Дизайн: Material 3, 12-16px булантай карт, доод навигац.

### Figma-д дахин бүтээх
Дээрх 9 дэлгэц бүрийг 390×844 frame дээр зур: Material 3 Design Kit (Figma community)
ашиглан дээрх өнгө, карт, товчийг тавь. Prototype-д урсгалын сумыг холбо.

## Анхаарах зүйл
- `sqflite` нь Android/iOS дээр ажиллана (вэб дээр биш).
- Нууц үгийг SHA-256-аар хадгалсан (боловсролын түвшин). Бодит системд salt + bcrypt/argon2 хэрэглэнэ.

## Шинэ хувилбар
Flutter 3.35+ ашиглана. Зургийн HTTPS холбоосыг админ хэсэгт оруулна; холбоосгүй эсвэл ачаалж чадахгүй үед emoji харагдана. Хүргэлтийн дэлгэрэнгүй мэдээлэл захиалгын одоо байгаа address талбарт хадгалагдана. SQLite v1-ээс v2 руу зурагны багана автоматаар нэмэгдэнэ.

## V3
SQLite v3 migration adds per-user favorites and saved delivery addresses. Recommendations use prior purchased product names and quantities (not an AI service). Dashboard totals include delivered orders only. QPay demo is a confirmation simulation, not a payment gateway or QR invoice. Existing image URL support is retained; actual photos must be supplied by admin.

Run from grocery_shop: `flutter create --platforms=linux,android .`, `flutter pub get`, `rm -f test/widget_test.dart`, `flutter analyze`, `flutter run -d linux`.

## V4 — засвар, сайжруулалт
- **Нууц үг**: давстай SHA-256 (`s1$давс$хэш`). Хуучин (давсгүй) бүртгэл нэвтрэх үед автоматаар шинэчлэгдэнэ.
- **SQLite v4**: `orders(user_id)`, `order_items(order_id)` индекс; захиалгын бараануудыг нэг query-гээр уншина (N+1 байхгүй).
- **Нөөц**: захиалга цуцлахад нөөц буцаж нэмэгдэнэ; цуцлалтыг буцаахад нөөц хүрэлцэхгүй бол алдаа өгнө.
- **Хэрэглэгч захиалга цуцлах**: «Шинэ» төлөвтэй захиалгыг «Миний захиалга» хэсгээс цуцална.
- **Сагс**: админ үнэ/нөөц өөрчилсөн, бараа устгасан үед сагс автоматаар шинэчлэгдэнэ; нөөцөөс хэтрүүлж нэмэхгүй.
- **Бүртгэл/нэвтрэлт**: утас зөвхөн 8 орон, нууц үг харуулах/нуух, Enter-ээр нэвтрэх, 21-ээс бага насны сануулга, давхар дарахаас хамгаалалт.
- **Гарын үсэг**: PNG 2x нягтралтай; 21-ээс бага хэрэглэгч гэрээнд гарын үсэг зурах товч идэвхгүй.
- **Админ**: төлөв солих dropdown алдааг харуулна; нөөц багатай барааг улаанаар тэмдэглэнэ; шинэ захиалгын тоо, нөөц багатай барааны нэр.
- **Бусад**: барааны дэлгэрэнгүйд «Дуртай» товч; нүүр хуудсан дээр нөөц дууссан барааны давхар шошго арилж, нэмэх товч саарал болно; нэгж тест (`test/logic_test.dart`).

Шалгах: `flutter analyze` ба `flutter test`.

## V4.1 нэмэлт
Нүүр хуудасны ✨ товчоор төсөвт тохирсон хүнсний сагс болон хоёр хоолны санааг нээнэ. Санал нь локал дүрэмд суурилсан бөгөөд 21+ бараа оруулахгүй, одоогийн сагсны тоо болон нөөцийг харгалзана. Төсөв нь санал болгож буй нэмэлт барааны дүн бөгөөд хүргэлтийн төлбөр ороогүй. Хоол тэжээлийн баталгаатай төлөвлөгөө биш. SQLite схем өөрчлөгдөөгүй. GPS, хугацааны хямдрал, урамшуулал нэмэгдээгүй.

## V4.2 — Газрын зураг
Ubuntu дээр `bash scripts/setup.sh`, дараа нь `flutter run -d linux`.
Android дээр мөн setup script ажиллуулсны дараа төхөөрөмжөө сонгож ажиллуулна.
Сагс → шинэ хүргэлтийн хаяг → газрын зураг дээр хаяг сонгох.
OpenStreetMap зурагт интернет шаардлагатай. Android GPS зөвшөөрөл зөвхөн товч дарахад хүснэ.
Linux дээр GPS plugin дэмжигдээгүй тул гараар цэг сонгоно. Координат нь хаягийн текстэд хадгалагдана; гудамж, байр, тоотыг гараар бөглөнө. Автомат геокодчилол, маршрут, бодит цагийн хүргэлт хянах функц ороогүй.
