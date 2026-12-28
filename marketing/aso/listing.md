# EmberState: new App Store listing (draft, 28 December 2026)

Nothing here has been submitted. Every keyword is **unscored**: there is no keyword tool export, so no popularity, difficulty or rank is claimed.

## The result, and what blocks launch

The listing is drafted for 10 locales (a locale is one language version of the store page), with a 7-slot English screenshot set. Ramadan 2027 is computed by the app to start on 8 February (London; moon sighting can move it), six weeks from now, so timing is tight.

Fix these before submitting:

1. **No privacy policy or support page exists**, and the app has no privacy policy link inside it. Apple requires the link both in App Store Connect and in the app (guideline 5.1.1(i)). This needs an app change.
2. **Decide the name.** "Ember" is used by several fasting timers and by other brands. "EmberState" has not been trademark-cleared. The name also appears inside the screenshots, so decide before recapturing.
3. **iPad 13-inch screenshots are required** (the app runs on iPad). The existing iPad captures are 11-inch (1668 x 2420), so none are composed here.

## 1. Snapshot

- **Job:** show how long since your last meal, with an estimated stage, at a glance.
- **Single-purpose**, with three audiences: daily timed fasting, Ramadan, Jewish fast days (plus custom windows).
- **Search moment:** "I want to know when my window ends" or "when is iftar / when does the fast start".
- **State:** not live, version 1.0, no ranks. iPhone and iPad (iOS 17+), Apple Watch app (watchOS 10+).
- **Languages in the app:** English only (`Shared/Localizable.xcstrings` has `en`; project regions `en`, `Base`). So all non-English locales are tier 3 and their descriptions open by saying the app is in English.
- **Business model:** free with one non-consumable unlock, `lifetime_unlock` (about $1.99). No subscription, ads or accounts.
- **Category (recommended):** primary Health & Fitness (where timer rivals sit), secondary Lifestyle (the religious side). Health & Fitness triggers the medical device declaration below.

### Free and paid, checked in code

| Free | One-time unlock |
|---|---|
| Timer, estimated stages, all fasting styles (including 36 to 72 hour ones), Ramadan / Jewish / custom windows, backdating, default reminders (including suhoor and iftar), safety notes, buddy, sounds, watch app | Live Activity, widgets including Lock Screen and StandBy, Siri, Control Center and Action button, timeline wallpaper, green screen skin, custom hours for the salt and water pings |

**Not built, never claim:** watch complications, Smart Stack widget, pixel StandBy clock (StandBy shows the small widget). Lent, Navratri and Orthodox are information only. Ekadashi and Paryushan have no date calendar. There is no history, so the listing never says "tracker" or "log".

## 2. Metadata

Source files: `metadata.json` (the master), `metadata.csv` (spreadsheet), `check.py` (run `python3 check.py metadata.json`: **0 to fix**). Its only CHECK line is unused characters in ar-SA (Arabic letters take 2 bytes, and Apple's page states 100 **bytes** for keywords).

| Locale | Tier | Reaches | Name (chars) | Subtitle (chars) | Keywords (chars / bytes) | Why it differs |
|---|---|---|---|---|---|---|
| en-US | 1 | United States (default), Japan | Fasting Timer: EmberState (25) | Intermittent, Ramadan, Jewish (29) | `16:8,clock,eating,window,omad,iftar,suhoor,yom,kippur,tisha,meal,since,times,widget,watch,offline` (97 / 97) | Name holds the core phrase; subtitle holds the three biggest angles. |
| en-GB | 1 | UK, India, Ireland and about 130 more; also offered in Australia, New Zealand | Fasting Timer: EmberState (25) | Intermittent & Ramadan clock (28) | `16:8,18:6,sehri,iftar,suhoor,roza,eating,window,omad,jewish,yom,kippur,widget,watch,offline,times` (97 / 97) | Adds sehri, roza, 18:6 (UK and India wording); "Ramadan clock" instead of Jewish in the subtitle. |
| en-CA | 1 | Canada | Fasting Timer: EmberState (25) | 16:8, Ramadan & Jewish fasts (28) | `intermittent,18:6,iftar,suhoor,yom,kippur,omad,countdown,overnight,dawn,sunset,nightfall,times,meal` (99 / 99) | Canada does not read US keywords, so core words (iftar, suhoor, yom, kippur, omad) repeat and the rest is different; 16:8 moves to the subtitle. |
| en-AU | 1 | Australia, New Zealand | Fasting Timer: EmberState (25) | Ramadan, Jewish & custom fasts (30) | `intermittent,countdown,overnight,14:10,20:4,last,meal,dawn,sunset,nightfall,times,day,hours` (91 / 91) | Read together with en-GB, so mostly different words (countdown, dawn, sunset, 14:10, 20:4). |
| es-MX | 3 | Mexico + 15 Latin American stores; indexed in US | Contador de ayuno: EmberState (29) | Intermitente, Ramadán y más (27) | `overnight,break,countdown,ate,hours,daily,custom,sunset,dawn,nightfall,14:10,20:4,last,light` (92 / 92) | Spanish name and subtitle; keyword field is English overflow for the US store. |
| pt-BR | 3 | Brazil; indexed in US | Jejum intermitente: EmberState (30) | Cronômetro para o Ramadã (24) | `fast,days,esther,gedaliah,tevet,tammuz,times,reminder,jewish,taanit,tzom,simple,private,glow` (92 / 92) | Portuguese name and subtitle; keyword field is English overflow (fast-day names, tzom, taanit) for the US. |
| fr-FR | 3 | France and francophone stores; indexed in US | Jeûne intermittent: EmberState (30) | Minuteur, Ramadan, Kippour (26) | `16:8,ftour,shour,iftar,heure,juif,horloge,sablier,hors,ligne,pixel,widget,montre,repas,aube` (91 / 91) | French words plus Maghrebi ftour and shour. |
| fr-CA | 3 | Canada (second language) | Jeûne intermittent: EmberState (30) | Horloge et minuteur 16:8 (24) | `ramadan,compteur,horaire,rupture,kippour,juif,fenêtre,repas,hors,ligne,montre,coucher,soleil,aube` (97 / 98) | Canada only: compteur, horaire, rupture, coucher, soleil, aube. Iftar and suhoor are already read from en-CA. |
| ar-SA | 3 | Offered in Saudi Arabia, UAE, Egypt, US and others | صيام متقطع: EmberState (22) | مؤقت رمضان: السحور والإفطار (27) | `صوم,عداد,ساعة,الفجر,المغرب,وقت,مواعيد,الغروب,iftar,suhoor` (57 / 94) | Suhoor and iftar in the subtitle; dawn and sunset wording in keywords; no امساكية (a timetable the app does not have). |
| id | 3 | Indonesia (second language) | Puasa Intermiten: EmberState (28) | Timer, Ramadan & offline (24) | `intermittent,fasting,16:8,hitung,mundur,buka,iftar,sahur,jam,makan,subuh,maghrib,tanpa,iklan` (92 / 92) | "Intermittent fasting" in English (typed that way) plus local Ramadan words. |

### Promotional text (not searched; change any time)

| Locale | Promotional text | Chars |
|---|---|---|
| en-US | A pixel-art light for your fast. Time since your last meal, Ramadan and Jewish fast times, no account and no ads. | 113 |
| en-GB | Ramadan is coming. Sehri and iftar times are worked out on your phone, even offline. Confirm them with your mosque. | 115 |
| en-CA | See the time since your last meal at a glance. Ramadan, Jewish fast days or your own window. No account, no ads. | 112 |
| en-AU | A small pixel light for your fast. Countdowns to sunset or nightfall, your own window, no account and no ads. | 109 |
| es-MX | Un temporizador de ayuno sencillo, sin cuenta ni anuncios. La app está en inglés. | 81 |
| pt-BR | Um timer de jejum simples, sem conta e sem anúncios. O app é em inglês. | 71 |
| fr-FR | Un minuteur de jeûne sans compte ni publicité, avec les horaires du Ramadan calculés hors ligne. App en anglais. | 112 |
| fr-CA | Un minuteur de jeûne sans compte ni publicité, même hors ligne. L’application est en anglais. | 93 |
| ar-SA | مؤقت صيام بسيط بلا حساب ولا إعلانات، ويحسب مواقيت رمضان دون إنترنت. التطبيق باللغة الإنجليزية. | 94 |
| id | Timer puasa sederhana tanpa akun dan iklan. Waktu Ramadan dihitung di ponsel. Aplikasi berbahasa Inggris. | 105 |

The en-GB and Ramadan lines are seasonal: replace them after about 9 March 2027.

### Locale choices

- **Tier 1 = the four English locales**, because the app works fully there.
- **Tier 3 = six more.** es-MX and pt-BR are used mainly to give the US store extra English keywords; fr-FR, fr-CA, ar-SA and id carry Ramadan or local wording.
- **Held for later, not drafted:** de-DE, es-ES, tr, ms, he, ja, ko, pl, hi. Filling them without a native reader or an app translation risks one-star reviews. Skip Ramadan wording in Turkish: the app has no Diyanet method. Hebrew "צום לסירוגין" looks neglected, but the app is left-to-right English.
- **US extra locales:** tools' tests (not Apple) say the US store also indexes these. Words only combine inside one locale. Apple may push back on English words in foreign locales.

### Descriptions

#### en-US (2047 characters)

```
A small pixel-art light that shows how long it has been since your last meal, and an estimated stage based on that time alone.

Tap when you finish eating. Tap when you eat again. That is the whole routine. Forgot to tap? Set the time you actually stopped.

FASTING TIMER
- Time since your last meal, with an estimated stage as pixel art
- Styles such as 12:12, 14:10, 16:8, 18:6, 20:4 and one meal a day, or your own target
- Optional reminders

RELIGIOUS FASTS
- Ramadan, Jewish fast days, or a window you set yourself.
- Suhoor ends at dawn and iftar is at sunset.
- Jewish fast days include Yom Kippur, Tisha B'Av and the Fast of Esther
- Times are worked out on your phone, even offline, from your location or a city you pick
- Choice of five calculation methods for Ramadan, and a one-day moon sighting adjustment
- Custom windows from sunrise, sunset, nightfall or set times, with or without water
- All times are estimates. Confirm them with your mosque, rabbi or community.

YOURS ALONE
- No account, no ads, no tracking, no history, no streaks
- No food logging and no calorie counting

FREE
The timer and estimated stages, every fasting style, religious times, backdating, the default reminders, safety notes, the ember buddy, sounds and the Apple Watch app.

ONE-TIME UNLOCK (in-app purchase, no subscription)
- Home Screen, Lock Screen and StandBy widgets
- Live Activity on the Lock Screen (up to 8 hours at a time)
- Siri, Control Center and Action button (Control Center needs iOS 18)
- Timeline wallpaper
- Green screen skin, a handheld-style color theme
- Your own times for the salt and water reminders

PLEASE READ
EmberState is not a medical app or a medical device. Its stages are general estimates from elapsed time, not measurements of your body. Check with a doctor before fasting, especially if you are pregnant or breastfeeding, have diabetes or another health condition, take medicines, have had an eating disorder, or are under 18. If you feel faint, confused or very unwell, stop and get help.

The app is in English.
```

#### en-GB (2046 characters)

```
A small pixel-art light that shows how long it has been since your last meal, and an estimated stage based on that time alone.

Tap when you finish eating. Tap when you eat again. That is the whole routine. Forgot to tap? Set the time you actually stopped.

FASTING TIMER
- Time since your last meal, with an estimated stage as pixel art
- Styles such as 12:12, 14:10, 16:8, 18:6, 20:4 and one meal a day, or your own target
- Optional reminders

RELIGIOUS FASTS
- Ramadan, Jewish fast days, or your own window.
- Sehri (suhoor) ends at dawn and iftar is at sunset.
- Jewish fast days include Yom Kippur, Tisha B'Av and the Fast of Esther
- Times are worked out on your phone, even offline, from your location or a city you pick
- Choice of five calculation methods for Ramadan, and a one-day moon sighting adjustment
- Custom windows from sunrise, sunset, nightfall or set times, with or without water
- All times are estimates. Confirm them with your mosque, rabbi or community.

YOURS ALONE
- No account, no ads, no tracking, no history, no streaks
- No food logging and no calorie counting

FREE
The timer and estimated stages, every fasting style, religious times, backdating, the default reminders, safety notes, the ember buddy, sounds and the Apple Watch app.

ONE-TIME UNLOCK (in-app purchase, no subscription)
- Home Screen, Lock Screen and StandBy widgets
- Live Activity on the Lock Screen (up to 8 hours at a time)
- Siri, Control Center and Action button (Control Center needs iOS 18)
- Timeline wallpaper
- Green screen skin, a handheld-style colour theme
- Your own times for the salt and water reminders

PLEASE READ
EmberState is not a medical app or a medical device. Its stages are general estimates from elapsed time, not measurements of your body. Check with a doctor before fasting, especially if you are pregnant or breastfeeding, have diabetes or another health condition, take medicines, have had an eating disorder, or are under 18. If you feel faint, confused or very unwell, stop and get help.

The app is in English.
```

#### en-CA (2043 characters)

```
A small pixel-art light that shows how long it has been since your last meal, and an estimated stage based on that time alone.

Tap when you finish eating. Tap when you eat again. That is the whole routine. Forgot to tap? Set the time you actually stopped.

FASTING TIMER
- Time since your last meal, with an estimated stage as pixel art
- Styles such as 12:12, 14:10, 16:8, 18:6, 20:4 and one meal a day, or your own target
- Optional reminders

RELIGIOUS FASTS
- Ramadan, Jewish fast days, or a window of your own.
- Suhoor ends at dawn and iftar is at sunset.
- Jewish fast days include Yom Kippur, Tisha B'Av and the Fast of Esther
- Times are worked out on your phone, even offline, from your location or a city you pick
- Choice of five calculation methods for Ramadan, and a one-day moon sighting adjustment
- Custom windows from sunrise, sunset, nightfall or set times, with or without water
- All times are estimates. Confirm them with your mosque, rabbi or community.

YOURS ALONE
- No account, no ads, no tracking, no history, no streaks
- No food logging and no calorie counting

FREE
The timer and estimated stages, every fasting style, religious times, backdating, the default reminders, safety notes, the ember buddy, sounds and the Apple Watch app.

ONE-TIME UNLOCK (in-app purchase, no subscription)
- Home Screen, Lock Screen and StandBy widgets
- Live Activity on the Lock Screen (up to 8 hours at a time)
- Siri, Control Center and Action button (Control Center needs iOS 18)
- Timeline wallpaper
- Green screen skin, a handheld-style colour theme
- Your own times for the salt and water reminders

PLEASE READ
EmberState is not a medical app or a medical device. Its stages are general estimates from elapsed time, not measurements of your body. Check with a doctor before fasting, especially if you are pregnant or breastfeeding, have diabetes or another health condition, take medicines, have had an eating disorder, or are under 18. If you feel faint, confused or very unwell, stop and get help.

The app is in English.
```

#### en-AU (2045 characters)

```
A small pixel-art light that shows how long it has been since your last meal, and an estimated stage based on that time alone.

Tap when you finish eating. Tap when you eat again. That is the whole routine. Forgot to tap? Set the time you actually stopped.

FASTING TIMER
- Time since your last meal, with an estimated stage as pixel art
- Styles such as 12:12, 14:10, 16:8, 18:6, 20:4 and one meal a day, or your own target
- Optional reminders

RELIGIOUS FASTS
- Ramadan, Jewish fast days, or your own custom window.
- Suhoor ends at dawn and iftar is at sunset.
- Jewish fast days include Yom Kippur, Tisha B'Av and the Fast of Esther
- Times are worked out on your phone, even offline, from your location or a city you pick
- Choice of five calculation methods for Ramadan, and a one-day moon sighting adjustment
- Custom windows from sunrise, sunset, nightfall or set times, with or without water
- All times are estimates. Confirm them with your mosque, rabbi or community.

YOURS ALONE
- No account, no ads, no tracking, no history, no streaks
- No food logging and no calorie counting

FREE
The timer and estimated stages, every fasting style, religious times, backdating, the default reminders, safety notes, the ember buddy, sounds and the Apple Watch app.

ONE-TIME UNLOCK (in-app purchase, no subscription)
- Home Screen, Lock Screen and StandBy widgets
- Live Activity on the Lock Screen (up to 8 hours at a time)
- Siri, Control Center and Action button (Control Center needs iOS 18)
- Timeline wallpaper
- Green screen skin, a handheld-style colour theme
- Your own times for the salt and water reminders

PLEASE READ
EmberState is not a medical app or a medical device. Its stages are general estimates from elapsed time, not measurements of your body. Check with a doctor before fasting, especially if you are pregnant or breastfeeding, have diabetes or another health condition, take medicines, have had an eating disorder, or are under 18. If you feel faint, confused or very unwell, stop and get help.

The app is in English.
```

#### es-MX (764 characters)

```
Importante: la app está en inglés.

Un temporizador de ayuno sencillo en pixel art. Toca cuando termines de comer y vuelve a tocar cuando comas. Muestra el tiempo desde tu última comida y una etapa estimada solo a partir de ese tiempo.

Gratis: temporizador, estilos de ayuno, Ramadán, días de ayuno judíos, ventana propia, avisos predeterminados, notas de seguridad y app para Apple Watch.
Compra única (sin suscripción): widgets, Actividad en vivo, Siri, Centro de control, botón de acción, fondo de pantalla, aspecto de pantalla verde y horarios propios para los avisos de agua y sal.

Sin cuenta, sin anuncios y sin seguimiento. No es una app médica. Consulta a un médico antes de ayunar. Los horarios religiosos son estimaciones: confírmalos con tu comunidad.
```

#### pt-BR (737 characters)

```
Importante: o app é em inglês.

Um timer de jejum simples em pixel art. Toque quando terminar de comer e toque de novo quando comer. Ele mostra o tempo desde a última refeição e uma fase estimada apenas com base nesse tempo.

Grátis: timer, estilos de jejum, Ramadã, dias de jejum judaicos, janela personalizada, lembretes padrão, avisos de segurança e app para Apple Watch.
Compra única (sem assinatura): widgets, Atividade ao Vivo, Siri, Central de Controle, botão de ação, papel de parede, visual de tela verde e horários próprios para os lembretes de água e sal.

Sem conta, sem anúncios e sem rastreamento. Não é um app médico. Consulte um médico antes de jejuar. Os horários religiosos são estimativas: confirme com sua comunidade.
```

#### fr-FR (862 characters)

```
Important : l’application est en anglais.

Un minuteur de jeûne simple en pixel art. Touchez quand vous avez fini de manger, puis de nouveau quand vous mangez. L’app affiche le temps écoulé depuis votre dernier repas et une étape estimée à partir de ce seul temps.

Gratuit : minuteur, styles de jeûne (16/8 et autres), Ramadan (heures du shour et de l’iftar), jeûnes juifs, plage personnalisée, rappels par défaut, consignes de sécurité et app Apple Watch.
Achat unique, sans abonnement : widgets, activité en direct, Siri, centre de contrôle, bouton Action, fond d’écran, habillage écran vert et heures personnalisées pour les rappels d’eau et de sel.

Sans compte, sans publicité, sans pistage. Ce n’est pas une application médicale. Consultez un médecin avant de jeûner. Les horaires religieux sont des estimations : confirmez-les auprès de votre communauté.
```

#### fr-CA (829 characters)

```
Important : l’application est en anglais.

Un minuteur de jeûne simple en pixel art. Touchez quand vous avez fini de manger, puis de nouveau quand vous mangez. L’application affiche le temps écoulé depuis votre dernier repas et une étape estimée à partir de ce seul temps.

Gratuit : minuteur, styles de jeûne, Ramadan, jeûnes juifs, plage personnalisée, rappels par défaut, consignes de sécurité et application Apple Watch.
Achat unique, sans abonnement : widgets, activité en direct, Siri, centre de contrôle, bouton Action, fond d’écran, habillage écran vert et heures personnalisées pour les rappels d’eau et de sel.

Sans compte, sans publicité, sans pistage. Ce n’est pas une application médicale. Consultez un médecin avant de jeûner. Les horaires religieux sont des estimations : confirmez-les auprès de votre communauté.
```

#### ar-SA (617 characters)

```
مهم: التطبيق باللغة الإنجليزية.

مؤقت صيام بسيط برسوم البكسل. اضغط عند انتهائك من الأكل، واضغط مرة أخرى عند الأكل. يعرض الوقت منذ آخر وجبة ومرحلة تقديرية محسوبة من الوقت وحده.

مجانًا: المؤقت وأنماط الصيام ومواقيت رمضان (السحور والإفطار) وأيام الصيام اليهودية ونافذة مخصصة والتذكيرات الأساسية وملاحظات السلامة وتطبيق Apple Watch.
شراء لمرة واحدة دون اشتراك: الأدوات المصغّرة والأنشطة المباشرة وSiri ومركز التحكم وزر الإجراء وخلفية الشاشة ومظهر الشاشة الخضراء وأوقات مخصصة لتذكيرات الماء والملح.

بلا حساب ولا إعلانات ولا تتبع. التطبيق ليس طبيًا، فاستشر طبيبك قبل الصيام. المواقيت محسوبة تقديريًا، فتأكد منها من مسجدك.
```

#### id (746 characters)

```
Penting: aplikasi ini berbahasa Inggris.

Timer puasa sederhana bergaya pixel art. Ketuk saat selesai makan, ketuk lagi saat makan. Menampilkan waktu sejak makan terakhir dan tahap perkiraan yang dihitung hanya dari waktu tersebut.

Gratis: timer, gaya puasa, waktu Ramadan (sahur dan berbuka), hari puasa Yahudi, jendela puasa sendiri, pengingat bawaan, catatan keselamatan, dan aplikasi Apple Watch.
Sekali beli, tanpa langganan: widget, Aktivitas Langsung, Siri, Pusat Kontrol, tombol Tindakan, wallpaper, tampilan layar hijau, dan jam pengingat air dan garam sendiri.

Tanpa akun, tanpa iklan, tanpa pelacakan. Ini bukan aplikasi medis. Konsultasikan dengan dokter sebelum berpuasa. Waktu ibadah adalah perkiraan: pastikan dengan masjid Anda.
```


## 3. Keyword notes

All **unscored**. H = Apple search suggestion (unofficial endpoint), S = competitor names or subtitles from search results and product pages, R = reasoning. Source: research pass of 28 December 2026. **Not checked in the in-app store search.**

| Term | Locale | Source | Placed |
|---|---|---|---|
| fasting timer | en-* | H, S | Name |
| intermittent | en-US, en-GB (subtitle); en-CA, en-AU (keywords) | H, S | Subtitle / keywords |
| Ramadan | en-*, fr, id, pt-BR, ar | H, S | Subtitle / keywords |
| Jewish | en-US, en-CA, en-AU, en-GB | H (US "jewish fasting tracker"), S | Subtitle / keywords |
| 16:8, 18:6, omad | en | H, S | Subtitle or keywords. "omad" also hits router apps |
| clock, eating window | en-US, en-GB | H | Subtitle / keywords |
| iftar, suhoor | en, fr, id, ar | H, S | Keywords |
| sehri, roza | en-GB | H, S (India) | Keywords |
| yom, kippur, tisha | en | R (no suggestion returned for "yom kippur") | Keywords |
| countdown, overnight, dawn, sunset, nightfall | en-AU, en-CA, es-MX | R | Keywords |
| tzom, taanit | pt-BR (US overflow) | R (Hebrew words for a fast) | Keywords |
| meal, since, last | en | R (weak demand; food apps lead) | Keywords |
| pixel | fr-FR | R (no demand evidence; it is the difference) | Keywords. Removed from the English fields: next to "watch" it could match "Pixel Watch", a Google product name |
| widget, watch | en, fr | H ("fasting widget" has many small rivals) | Keywords. Widgets are paid, and the description says so |
| contador de ayuno, intermitente | es-MX | H | Name / subtitle |
| jejum intermitente, cronômetro | pt-BR | H, S | Name / subtitle |
| jeûne intermittent, minuteur | fr | H, S | Name / subtitle |
| ftour, shour | fr-FR | H, S | Keywords |
| صيام متقطع, مؤقت | ar-SA | H, S | Name / subtitle |
| puasa intermiten, timer | id | H, S | Name / subtitle |

**Kept out on purpose:** competitor names; Apple product names as features (Siri, StandBy, Live Activity); weight loss, fat burn, ketosis, autophagy, detox; tracker, log, calendar, prayer times; prices and "free". "Warrior" and "eat-stop-eat" appear as style names in the app and may be other people's marks: get them checked.

**Ten terms to type by hand in the App Store first:** fasting timer, intermittent fasting timer, ramadan fasting, iftar time, sehri iftar, jewish fast times, yom kippur fast, fasting widget, jeûne intermittent, مؤقت الصيام.

## 4. Screenshots

Files: `screenshots/en-US/iphone/` (1320 x 2868), `screenshots/en-US/iphone-medium/` (1206 x 2622), `screenshots/en-US/watch/` (416 x 496). All are RGB with no alpha. Rebuild with `python3 marketing/aso/screenshots/compose.py <captures folder>`.

**Scaling:** the iPhone source captures are 1206 x 2622 (medium iPhone), not large-iPhone captures. Inside the composed frames they are **scaled down** to 86.2% (large set) and 78.8% (medium set). Nothing is scaled up. Watch captures are used at native size, only converted to remove alpha.

Apple's screenshot page currently lists the **medium** Dynamic Island size (1179 x 2556 or 1206 x 2622) as the required iPhone set, so upload `iphone-medium` too, not only the large set.

| Slot | Headline | Small line | App screen |
|---|---|---|---|
| 01 | A FASTING TIMER AT A GLANCE | Time since your last meal, in pixel art | Home at 9h |
| 02 | RAMADAN, JEWISH & CUSTOM FASTS | Times worked out on your phone | Religious fasts list |
| 03 | COUNT DOWN TO RAMADAN | Suhoor and iftar reminders. Confirm locally. | Ramadan countdown |
| 04 | YOUR WINDOW, COUNTED DOWN | Sunrise, sunset or your own times | Your window screen (custom dry window) |
| 05 | JEWISH FAST DAYS AHEAD OF TIME | Start times for your city. Confirm locally. | Fast of Esther |
| 06 | FORGOT TO TAP? SET THE TIME | Start from your last bite | Backdate |
| 07 | NO ACCOUNT. NO ADS. | No history kept. Works offline. | Home while eating |

The same set serves en-GB, en-CA, en-AU and, for tier 3, falls back from the primary language. For a later en-GB version, change slot 03's line to "Sehri and iftar reminders".

Draft limits to fix on the next capture pass:

- Slot 03 shows "42 days" and slot 05 "84 days": true on the capture date only. Recapture near submission if you prefer.
- Onboarding shows the label "EMBER LCD" (no longer in a screenshot). Rename it in the app if "Ember" goes.
- The home and watch screens use the Ramadan moon and lantern art for any dry custom window (watch screenshot 02 shows it). Consider neutral art in the app.
- The source captures sit in a temporary folder. Copy them somewhere durable, or recapture with `ci/screenshots.sh`, before rebuilding.
- No widget, Live Activity or Lock Screen picture exists. Capture real ones and add them as slot 07 or 08, labelled "with one-time unlock" (guideline 2.3.2). Do not mock them up.
- The simulator status bar shows no mobile signal. Harmless, but set a status bar override when recapturing.

## 5. Custom product pages

A custom product page is an alternative store page tied to some keywords. You can only create them after the app is live, but the keywords are already in the keyword fields. The check script confirms each sits in its locale's field.

| Page | For | Keywords | Slot order | Promotional text | Link used in |
|---|---|---|---|---|---|
| Ramadan | Muslim users | en-US: iftar, suhoor. en-GB: sehri, iftar, suhoor, roza | 03, 02, 04, 01 | "Suhoor and iftar times worked out on your phone. Confirm them with your mosque." | Ramadan posts, mosque or community newsletters |
| Jewish fast days | Jewish users | en-US: yom, kippur, tisha. en-GB: jewish, yom, kippur | 05, 02, 04, 01 | "Fast day start and nightfall times for your city. Confirm them with your rabbi." | Posts before each fast day |

The app has no deep link to these screens, so leave the deep link empty.

## 6. Events, promoted purchase, review moment

**In-app event (create once the app is approved; submit by mid-January):**

| Field | Text | Chars |
|---|---|---|
| Name (30) | Ramadan 2027 Fasting Times | 26 |
| Short (50) | Suhoor and iftar times on your phone | 36 |
| Long (120) | Turn on Ramadan mode for dawn and sunset times and reminders. Confirm them with your mosque. | 92 |

Dates: from about 8 February to about 9 March 2027, adjusted to the announced sighting; start promoting 14 days before. A second event for Yom Kippur later in 2027: take the date from the app and confirm it.

**Promoted in-app purchase:** name "Lifetime Unlock" (15), description "Widgets, Siri, Live Activity and more" (37). Needs its own 1024 x 1024 picture, not a screenshot. The local test file's description is longer than 45 characters; do not copy it across. The first in-app purchase must be submitted together with the app version.

**Review moment (needs an app change):** ask with Apple's own prompt after the third time a fast under 24 hours or an iftar ends normally. Never after a long fast, a dry-fast warning, "Feeling unwell", onboarding or the unlock screen. Add a "Rate the app" row in Settings.

## 7. Store setup to-dos

### Privacy policy and support URL (neither exists)

- [ ] **Privacy policy URL** (required for all iOS apps): a public page saying what is collected (nothing), that location is read once when the user asks and stays on the device, that settings and the current fast are stored on the device and synced to the user's own watch, that purchases go through Apple, that there are no third-party SDKs or analytics, and how to make contact.
- [ ] **Same link inside the app**, for example on the About screen (app change).
- [ ] **Support URL** (required): a public page with real contact details. Apple's page says it must lead to actual contact information (legal address, email, telephone) as local law may require.
- [ ] Use a role address and business contact details you are happy to publish.
- [ ] Marketing URL: optional. Copyright line: required.
- [ ] **EU trader status (Digital Services Act):** an app with a paid unlock very likely makes you a trader, and Apple then shows an address, phone number and email on the EU store page.

### App privacy answers

"Data Not Collected". Apple's page says data processed only on the device is not "collected". Recheck if any SDK or server is ever added.

### Age rating

| Question | Answer |
|---|---|
| Health or Wellness Topics | Yes |
| Medical or Treatment Information | Infrequent (safety notes, medicine cautions, stage explanations) |
| User-generated content, messaging, advertising, web access, social media | No |
| Shared Location, Dating (new questions, needed for all apps by 12 January 2027) | No (location never leaves the device and is not shared with other people) |
| Violence, sexual content, gambling, profanity and the rest | None |

Expected result: **13+** from "infrequent medical". Recommendation: keep it. The app's own wording tells under-18s to ask a doctor first, so raising it to 16+ is an owner decision. Do not answer "Frequent": it gives 16+ and is inaccurate.

### Regulated medical device declaration

Required in the EU, UK and US for Health & Fitness apps (App Information or App Compliance). Answer **No**, assuming the owner agrees the app is not a medical device.

### App Review notes (paste into "Notes")

```
EmberState is a timer showing time since the user's last meal, with an estimated stage from elapsed time only. It reads no sensors or health data and does not diagnose or treat anything. It is not a medical device.

No account or sign-in. Works offline.

In-app purchase: one non-consumable, lifetime_unlock. Open Settings and tap any item under "Part of unlock". Restore Purchases is on the unlock screen and the About screen. It unlocks widgets, Live Activity, Siri, Control Center and Action button, timeline wallpaper, green screen skin and custom ping times. Everything else is free, including all safety screens.

Religious fasts: Settings > Religious fasts. Times are calculated on the device from a city picked from a built-in list, or from one optional "When In Use" location read that stays on the device. Every religious screen asks the user to confirm with their mosque, rabbi or community and notes that many traditions exempt people who are ill, pregnant or nursing.

Safety: safety notes are shown before the first start and remain in Settings. A fast of 24 hours or more cannot be ended by one tap. No progress meter or preview toward 24 hours or beyond (a fixed religious fast such as Yom Kippur shows the time until nightfall). Fasting styles go up to 72 hours; choosing one over 24 hours that allows water asks the user to check with a doctor first. No drink or salt prompts during a dry window. Past 30 hours without water, or 72 hours, the app asks the user to stop. Stage explanations show how certain they are and their sources under "How sure is this?", and tell users to check with a doctor.

Apple Watch: the companion app starts and ends the same fast.
```

Before pasting, run through each path once on the release build. The "Part of unlock" wording and safety statements were read from code and captures, not run here.

### App Review risks

- **1.4.1 (medical scrutiny):** the in-app stages "fat burn" and "ketosis", the 36 to 72 hour styles and the salt and water pings are the likely questions. Keep them out of metadata and screenshots (done) and keep the sources visible.
- **5.1.1(ix):** apps in highly regulated fields such as healthcare should come from a legal entity. A timer is unlikely to count, but it can come up for an individual account.
- **4.3 / 4.2:** fasting timers are a crowded field. Point to the religious windows and offline times in the notes.
- **In-app wording conflict:** the unlock screen says "every style" is free while listing "Green screen skin" as paid. Change to "every fasting style".
- The fast day screen says "One quiet notification", but window reminders are scheduled with a sound (`NotificationScheduler.swift`). Fix the wording or the sound. The listing no longer says "quiet".
- The widget gallery name is "Ember" (`Widgets/EmberWidgets.swift`). Change it to the final brand.

## 8. Dates and limits rechecked on Apple's pages (28 December 2026)

- Name 30, subtitle 30, promotional text 170, description 4,000 characters; keywords 100 bytes, each longer than two characters.
- Locale table: en-GB default in UK and India; Australia and New Zealand default to en-AU with en-GB offered; US extra locales as listed above.
- iPhone required set: medium Dynamic Island. iPad 13-inch required if the app runs on iPad. Watch screenshots required (416 x 496 is accepted). No alpha.
- 12 January 2027: Shared Location and Dating age rating declarations for all apps.
- April 2027: iPhone Duo screenshots, for apps built with the iOS 27.1 SDK or later (specification page wording).
- Uploads must be built with Xcode 26 or later (since 28 April 2026).

## Do this next

1. Publish the privacy and support pages; add the privacy link in the app. Then App Store Connect > your app > App Information (Privacy Policy URL) and the version page (Support URL).
2. Settle the name (search the US, UK, EU trademark registers), then Apps > + New App to reserve it, and set Business > Agreements (Paid Apps, tax, banking, trader status).
3. App Information: category, age rating, medical device declaration. App Privacy: Data Not Collected.
4. Version page: add the locales, paste from `metadata.csv`, upload screenshots (medium, large, watch, plus new iPad ones), attach `lifetime_unlock`, paste review notes, submit by about mid-January.
5. After approval: In-App Events (Ramadan), then Custom Product Pages in the first week.

Review ranks and product page numbers every three to four weeks and log each change (date, locale, old, new, reason).

## Not checked

- All keywords are unscored; nothing was searched by hand in the App Store app.
- No native speaker has read the Spanish, Portuguese, French, Arabic or Indonesian text.
- Trademarks: "EmberState" is not cleared anywhere. Name availability in App Store Connect is untested.
- Whether "16:8", "14:10" and other colon terms index as written.
- The app was not built or run in this pass; features come from code and existing simulator captures.
- Calculated times were not compared with official timetables in any country.

## Three extra ideas

1. **Ramadan widget screenshot and page:** "iftar countdown" rivals mostly have few ratings, and the widget and Siri "time until iftar" already exist (paid).
2. **A simple web page per fast** (Ramadan, Yom Kippur) on the support site, linking to the matching custom page; web search can bring people the store does not.
3. **Arabic app translation** before Ramadan 2028: the listing could then move from tier 3 to tier 1.
