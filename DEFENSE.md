# Қорғауға арналған шпаргалка — MoodDrop Courier

## Идея
MoodCart (iOS) — дүкен. MoodDrop (Android) — сол тапсырыстарды жеткізетін **курьер** қосымшасы.
Тапсырыстар API-ден келеді, курьер қабылдайды → дүкеннен алады → клиентке фото + GPS-пен тапсырады.

## ⭐ Негізгі фича: нөмірі 5-ке аяқталатын тапсырыс тегін
- Курьер тапсырысты қабылдағанда оған келесі нөмір беріледі: #1, #2, #3 …
- Нөмір 5-ке аяқталса (#5, #15, #25) — клиент үшін **тегін**, курьер «FREE — don't collect cash» көреді.
- Логика: `models/free_order_rule.dart` → `isFree(n) => n % 10 == 5`
- Нөмір беретін жер: `blocs/delivery_bloc.dart` → `_onAccept`:
  `isFree: FreeOrderRule.isFree(number)`
- Санауыш дискіде: `StorageService.orderCounter` (қосымшаны жапсаң да жоғалмайды)
- Көрінетін жерлер:
  - **Free** табы (`screens/free_orders_screen.dart`): үлкен блок «Free order in N», 10 ұяшықты штамп карта (`widgets/stamp_card.dart`), клиенттер үнемдеген сома, тегін тапсырыстар тізімі
  - Orders тізімінің үстіндегі банер (басса Free табына өтеді)
  - Free табындағы жасыл «5» badge — келесі тапсырыс тегін болса
  - Тапсырыс бетінде: «Accept it and it becomes order #15 — FREE»
- Тест: `test/free_order_rule_test.dart`, `test/delivery_bloc_test.dart`

## Рубрика → код

| Пункт | Қайда |
|---|---|
| Папкалар | `blocs/ core/ models/ providers/ screens/ services/ widgets/` |
| 3+ экран, навигация | GoRouter, `StatefulShellRoute` 5 таб + order, deliver, login, register |
| Overflow жоқ | `Expanded`, `ellipsis`, `Wrap`, `LayoutBuilder` (штамп карта, статистика) |
| Hero | `widgets/order_card.dart` ↔ `order_detail_screen.dart`, tag `order-<id>` |
| PageView | `_PhotoCarousel` — тапсырыстағы тауар фотолары, нүктелер + «1 / 4» |
| Pull-to-refresh | `orders_screen.dart` |
| Global state | `DeliveryBloc` (BLoC) + `OrdersFeedProvider`, `ThemeProvider` (Provider) |
| Экрандар синхроны | Detail-де **Accept** → төменгі панельдегі *Active* badge бірден өзгереді, тапсырыс Orders тізімінен жоғалады, картада қызғылт сары болады |
| watch / read | `build` ішінде `context.watch` / `BlocBuilder`, батырмада `context.read<DeliveryBloc>().add(...)` |
| HTTP | `services/api_service.dart`: `/carts` + `/users` `Future.wait` арқылы қатар |
| fromJson | `OrderItem.fromJson`: `(json['price'] as num).toDouble()` |
| 3 күй | `OrdersFeedProvider.state`: loading → success → error + Retry. Желі жоқ болса — сақталған тізім + «Offline» |
| Тема runApp алдында | `main.dart`: `await StorageService.init()` |
| Кэш | `saveJobs`, `saveOrderCounter`, `saveCachedOrders` (`jsonEncode`) |
| Kill & restart | қабылданған тапсырыстар, статустар, фото, санауыш, тема сақталады |
| Secure storage | `services/session_store.dart` — логин (Keychain / KeyStore) |
| Deep link | `narxoz://delivery/order/12` → `/order/12` (логин жоқ болса, логиннен кейін ашылады) |
| Debounce | `orders_screen.dart` → `_onSearchChanged`, 400 мс |
| Icon + Splash | `assets/icon/`, `pubspec.yaml` |

## Қосымша фичалар
- **Карта** (`screens/map_screen.dart`, `widgets/delivery_map.dart`): `flutter_map` + OpenStreetMap. Сұр — жаңа, қызғылт сары — менікі, жасыл — менікі және тегін. «Locate me» → көк нүкте және ең жақын тапсырысқа сызық (`latlong2` `Distance`).
- **Қоңырау / SMS / Навигация** (`services/contact_service.dart`): `url_launcher`, `tel:`, `sms:`, Google Maps сілтемесі.
- **Статистика** (`models/courier_stats.dart`, Profile): бүгін және барлығы — жеткізілгені, жиналған ақша, тегін тапсырыстар, орташа уақыт.
- **Фото + GPS** (`delivery_proof_screen.dart`): рұқсаттар (`permission_handler`), «Don't ask again» → SETTINGS.

## Мүмкін сұрақтар

**watch пен read айырмашылығы?**
`watch` — тыңдайды, өзгерсе `build` қайта шақырылады (тек `build` ішінде). `read` — бір рет алады, тыңдамайды (батырма басылғанда).

**Неге `(json['price'] as num).toDouble()`?**
API бағаны `2` (int) немесе `4.99` (double) деп береді. `as double` int-те құлайды, `num` екеуін де қабылдайды.

**Неге Bloc, Cubit емес?**
Курьерде бірнеше әрекет бар (Accept, PickUp, CompleteDelivery) — әрқайсысы бөлек event, логика бір жерде, тестілеу оңай. Логинге Cubit жеткілікті.

**Неге координаттар Алматыда?**
dummyjson координаттары бүкіл әлемге шашылған. Демо үшін әр клиентті id бойынша Алматы ішіне тұрақты түрде орналастырамыз (`Customer.demoLocation`).

**Картадағы сызық нақты жол ма?**
Жоқ, түзу бағыт сызығы. Нақты маршрут үшін ақылы API керек, сондықтан «Navigate» батырмасы Google Maps-ті ашады.

**Тапсырыс беті интернетсіз ашыла ма?**
Қабылданған тапсырыс — иә, ол `DeliveryJob` ішінде дискіде толық сақталған.

**Құпиясөз қалай сақталады?**
Өзі сақталмайды: salt + PBKDF2-SHA256 (10 000 итерация), SQL параметрмен (`email = ?`).

## MoodCart ↔ MoodDrop байланысы (Firebase + QR)
**Негізгі жол — Firebase Firestore (интернет бар кезде):**
- MoodCart төлемнен кейін тапсырысты `orders` коллекциясына жазады (MoodCart: `lib/services/cloud_orders.dart`). Құжат id = тапсырыс id → қайта жіберсе жаңарады, қайталанбайды.
- MoodDrop `snapshots()` арқылы тыңдайды — бұл **stream**, сұрау жібермейді, тапсырыс ~1 секундта келеді (`lib/services/cloud_orders_listener.dart`).
- Жаңа тапсырыс келгенде кез келген экранда «🔔 New order from MoodCart» + **OPEN** батырмасы шығады (`main.dart` → `_announce`).
- `feed.upsertOrder()` — бар тапсырысты жаңартады, жоқ болса қосады (тест: `test/moodcart_link_test.dart`).

**Қосалқы жол — QR код / deep link (интернетсіз):**
- MoodCart: **Send to courier** терезесі → QR код + «Open MoodDrop» (`narxoz://delivery/import?d=<base64url(JSON)>`).
- MoodDrop: Orders → 📷 → сканерлеу (`scan_screen.dart`, `mobile_scanner`) немесе deep link → `import_screen.dart`.
- Екі жолда да **бір формат**: `models/moodcart_link.dart` оқиды.

**Ешқашан құламайды:** `main.dart`-та `Firebase.initializeApp()` `try/catch` + 5 секунд `timeout` ішінде. Firebase жоқ болса (Windows, интернет жоқ) қосымша қалыпты ашылады, QR жұмыс істей береді.

**Мүмкін сұрақтар:**
- «Неге stream, неге әр 5 секунд сайын сұрамайсың?» → Stream жаңа дерек келгенде өзі хабарлайды: жылдам, батареяны үнемдейді, артық сұрау жоқ.
- «Интернет өшсе не болады?» → Firestore listener қатесін жұтамыз (`onError`), курьер QR арқылы жұмыс істей береді; қабылданған тапсырыстар дискіде.
- «Бір тапсырыс екі рет келмей ме?» → Құжат id = тапсырыс id, ал MoodDrop `upsertOrder` қолданады.
- «Қауіпсіздік?» → Бұл демо: Firestore ережелері ашық. Нақты өнімде Firebase Auth + әр пайдаланушыға ереже болар еді.

## 3 минуттық демо (сценарий)
Интернет бар болса тапсырыс Firebase арқылы бірден келеді. Интернет болмаса: бір эмулятор/телефонда «Open MoodDrop», екі құрылғыда QR сканерлеу.

| Уақыт | Не көрсетесің | Не айтасың |
|---|---|---|
| 0:00–0:20 | Екі қосымшаның иконкасы | «MoodCart — дүкен, MoodDrop — курьер. Екеуі бірін-бірі толықтырады.» |
| 0:20–0:50 | MoodCart: тауар қосу → Cart → Pay → **Send to courier** | «Тапсырыс Firebase-ке жазылды. Интернет болмаса — QR код.» |
| 0:50–1:10 | MoodDrop-та «🔔 New order from MoodCart» → OPEN | «Firestore stream: тапсырыс бір секундта келді, MoodCart белгісі бар.» |
| 1:10–1:40 | Orders → банер «N more orders until a FREE one» → Free табы, штамп карта | «Нөмірі 5-ке аяқталатын тапсырыс клиент үшін тегін.» |
| 1:40–2:10 | Тапсырысты ашу (Hero + PageView) → **Accept** → Active badge | «Bloc-қа event жіберілді, badge басқа экранда бірден жаңарды.» |
| 2:10–2:35 | Picked up → Confirm delivery → фото + GPS | «Камера, GPS, рұқсаттар; фото дискіде сақталады.» |
| 2:35–2:50 | Map → Locate me; Profile → статистика, қараңғы тема | — |
| 2:50–3:00 | Қосымшаны жауып, қайта ашу | «Бәрі сақталды: тема runApp алдында, тапсырыстар jsonEncode-пен.» |

**Демо алдында дайындап қой:** логин жасалған болсын, 4 тапсырыс қабылданған болсын (сонда келесісі #5 — тегін), эмуляторда GPS координаты қойылған болсын, интернет қосулы болсын.
