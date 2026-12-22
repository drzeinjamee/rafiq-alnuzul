# تقرير البناء — Build Report (2026-12-20)

## البيئة / Environment

- هذه الآلة (Linux x64 VM): **لا يوجد** Android SDK ولا Xcode —
  بناء APK أو iOS مستحيل هنا هيكلياً، والآيفون بيحتاج Mac أصلاً.
- تم تنزيل Flutter SDK الرسمي (stable 3.50.3 / Dart 3.14.3) إلى
  `~/workspace/tools/flutter/`، لكن عند محاولة تشغيله رفض نظام
  الأمان بالبيئة تنفيذ المحتوى المنزّل (execution-risk check)،
  فتوقفت عن استخدامه احتراماً للقاعدة — وبالتالي:
  - ❌ لم يُشغَّل `flutter analyze` هنا.
  - ❌ لم يُبنَ أي ملف ثنائي (APK/IPA) — ولا يُدّعى وجوده.
  - ✅ الكود مكتوب كاملاً ومراجَع يدوياً سطراً بسطر، ومبني على
    واجهات الحزم القياسية الحالية (shared_preferences 2.3،
    flutter_local_notifications 18، timezone 0.10).

## ما تم بناؤه / What was built

مشروع Flutter كامل بالمصدر في `~/workspace/weight-loss-app/`:
`pubspec.yaml` + `lib/` (15 ملف Dart) + `README.md`.

الشاشات: ترحيب/إخلاء مسؤولية → تقييم أولي → اختبار نمط (7 أسئلة
بنقاط) → نتيجة النمط → رئيسية (BMI/دهون/عضلات/سعرات + رسم وزن +
سلسلة التزام + تحفيز يومي) → خطة النمط → تذكيرات وقراءات العيادة.

المنطق الحقيقي المنفّذ: صيغ BMI وDeurenberg وBoer وMifflin-St Jeor،
تسجيل نقاط الاختبار، خطط الأنماط الأربعة، تخزين محلي كامل،
وجدولة إشعارات محلية (مع صمود التطبيق إذا فشلت التهيئة).

## خطوات الإكمال على جهاز تطوير / To finish on a dev machine

```bash
cd weight-loss-app
flutter create .        # بيولّد مجلدات android/ و ios/ القياسية
flutter pub get
flutter analyze         # أول تشغيل فعلي للتحليل
# إعداد flutter_local_notifications للأندرويد (desugaring + أذونات)
# — موثّق بـ README.md
flutter build apk --release
flutter build ios --release   # Mac فقط
```

## التكاليف المتبقية / Remaining costs

- Apple Developer: ‏99$/سنة — Google Play: ‏25$ مرة واحدة.
- لا خوادم ولا اشتراكات بالنسخة 1 (بيانات محلية فقط).

---

# تحديث النسخة 2 — v2 Update (2026-12-21)

أُضيف بعد تجربة الدكتور زين للنسخة 1 بنجاح على جهاز أندرويد، وبناءً
على طلبه ميزتين جديدتين. لا تغيير باسم التطبيق أو معرّف الحزمة، ولا
حزم جديدة بـ pubspec، والتخزين بعده محلي 100%.

## ما أُضيف / What was added

1. **حاسبة السعرات + سجل أكل يومي**
   - قاعدة أطعمة محلية (`lib/data/foods.dart`): **133 صنفاً** شائعاً
     بوزن كبير للأكل العربي/الخليجي اليومي (كبسة، شاورما، حمص، فلافل،
     تمر، لبنة...) بالإضافة للأصناف العالمية. لكل صنف: اسم عربي، وصف
     حصة قياسية (مثال «حبة متوسطة ~120غ»)، سعرات الحصة، وبروتينها
     بالغرام — قيم مرجعية تقريبية بأسلوب USDA، بدون دقة مخترعة.
   - شاشة «حاسبة السعرات» (`lib/screens/calorie_screen.dart`): بحث
     بالعربي (مع تطبيع همزات/تاء مربوطة) بيصفّي القاعدة، ضغطة على
     الصنف بتفتح اختيار عدد الحصص (أزرار 0.5/1/2/3 + عدّاد بخطوات
     0.5 حتى 6 حصص) مع عرض حي لسعرات وبروتين الكمية، ثم الإضافة
     لسجل اليوم.
   - سجل اليوم محفوظ محلياً بمفتاح تخزين جديد `food_log` (خريطة
     يوم ← إدخالات) بنفس أسلوب سجل الوزن؛ كل إدخال بيخزّن قيمه
     المحسوبة وقت الإضافة، مع إمكانية حذف أي إدخال.
   - الشاشة بتقارن مجموع اليوم بنطاق السعرات المقترح المحسوب أصلاً
     بالتطبيق (BodyMetrics) وبشريط تقدم وهدف بروتين، والرئيسية صارت
     تعرض بطاقة «سعرات اليوم: X من ~Y» بتفتح الحاسبة وبتتحدث
     عند الرجوع منها.

2. **قسم «مشروبات تدعم الحرق»**
   - بيانات (`lib/data/drinks.dart`) وشاشة
     (`lib/screens/drinks_screen.dart`) بتنفتح من الرئيسية ومن شاشة
     الخطة: ماء، شاي أخضر، قهوة سوداء، زنجبيل، قرفة، خل تفاح.
   - لكل مشروب: شو بتشير له الأدلة فعلياً، حجم تأثير بصياغة صادقة
     («تأثير صغير»/«غير مؤكد» — الكافيين وكاتيكين الشاي الأخضر
     بيرفعوا صرف الطاقة ~3–5% مؤقتاً، والماء قبل الوجبات بيساعد
     على الشبع)، استعمال عملي، وتنبيهات (كافيين ونوم، ارتجاع،
     حمل، تداخلات دوائية — «استشر طبيبك» حيث يلزم).
   - خلاصة صريحة بآخر الشاشة: ما في مشروب بيذوّب الدهون؛ هالمشروبات
     أدوات مساعدة على الهامش فقط. لا لغة وعود بنتائج بأي مكان.

## الملفات / Files

- جديد: `lib/data/foods.dart`، `lib/data/drinks.dart`،
  `lib/screens/calorie_screen.dart`، `lib/screens/drinks_screen.dart`
- معدّل: `lib/services/storage.dart` (طرق سجل الأكل + مفتاح
  `food_log` جديد — مفاتيح v1 ما تغيّرت)، `lib/screens/home_screen.dart`
  (بطاقة سعرات اليوم + زر المشروبات)، `lib/screens/plan_screen.dart`
  (زر المشروبات).

## التحقق / Verification

- ❌ لم يُشغَّل `flutter analyze` هنا لنفس سبب النسخة 1 (لا SDK
  قابل للتنفيذ بهالبيئة) — الكود رُوجع يدوياً بعناية على أنماط
  النسخة 1، والتحليل الفعلي بيصير ببناء Codemagic
  (`--no-fatal-infos --no-fatal-warnings`)؛ أي infos/lints
  أسلوبية محتملة مقبولة حسب إعدادات البناء.

---

# تحديث النسخة 3 — v3 Update (2026-12-21)

ثلاث ميزات تفاعلية وافق عليها الدكتور زين بعد تجربة النسخة 2،
وبتنبنى معها ببناء واحد موحّد. لا حزم جديدة بـ pubspec إطلاقاً،
والتخزين بعده محلي 100%، ومفاتيح v1/v2 ما تغيّرت (انضافت مفاتيح
جديدة بس). رُفعت نسخة التطبيق لـ `1.2.0+3` حتى تتميّز النسخة
المدمجة (v2+v3) عند البناء.

## ما أُضيف / What was added

1. **توقّع الهدف «إيمتى بوصل لهدفي؟»**
   - حقل جديد اختياري `targetWeightKg` بنموذج `UserProfile`
     (بينحفظ بنفس سجل الملف الشخصي الحالي؛ ملفات النسخ القديمة
     بدون هالمفتاح بتنقرأ بأمان كـ null). بينسأل عنه اختيارياً
     بالتقييم الأولي، وبيتعدّل بأي وقت من بطاقة الهدف بالرئيسية.
   - منطق التوقّع (`GoalProjection` بـ `calculations.dart`):
     الإيقاع الفعلي (كغ/أسبوع) بينحسب من أول تسجيل لآخر تسجيل
     ضمن آخر 28 يوماً (وإذا النافذة ما فيها يومين مختلفين،
     بينرجع لكل السجل)، وبينحصر بين 0.05 و1.5 كغ/أسبوع حتى ما
     تطلع تواريخ خيالية. التاريخ المتوقع = اليوم +
     (الباقي ÷ الإيقاع × 7) أيام.
   - إذا ما في تسجيلين بيومين مختلفين، البطاقة بتعرض نطاقاً
     افتراضياً محافظاً 0.25–0.75 كغ/أسبوع موسوماً «تقدير أولي»
     وبتدعو المريض يسجّل كم يوم ليظهر توقّعه الأدق.
   - إذا الإيقاع الفعلي صفر أو صاعد، ما بينعرض تاريخ أبداً —
     بدلاً منه رسالة صادقة بتدعو لمراجعة الخطة مع الطبيب. وإذا وصل
     للهدف، البطاقة بتحتفل وبتحوّل التركيز للثبات.
   - الصياغة بكل الحالات: «تقدير تقريبي بيتغيّر مع التزامك —
     ومو وعد بنتيجة». لا لغة ضمان نتائج بأي مكان.

2. **تحديات 7 أيام + شارات**
   - 4 تحديات مدمجة (`lib/data/challenges.dart`): الميزان
     والسعرات (بينحسبوا تلقائياً من سجل الوزن/الأكل)، والماء
     والمشي (تأكيد يدوي ذاتي بضغطة «أنجزت اليوم»). تحدي واحد
     نشط بوقت واحد؛ إكمال الأيام السبعة بينقله تلقائياً لسجل
     المنجزات وبيحرّر شارة، وانتهاء المدة بدون إكمال بيعرض
     خيار إعادة من اليوم.
   - 10 شارات (`lib/data/badges.dart`) مشتقة من بيانات موجودة
     أصلاً: أول خطوة 🌱، أسبوع التزام 🔥 (7 أيام متتالية)،
     أول سجل أكل 🍽️، أسبوع سعرات 📅، نزلت 2/5/10 كغ ⚖️🏅🏆،
     نص الطريق 🎯 (يحتاج هدفاً)، أول تحدٍّ مكتمل 🥇، بطل
     التحديات 👑 (3 تحديات). كل شارة بتاريخ إنجازها المحسوب
     من السجلات نفسها.
   - مفاتيح تخزين جديدة بس: `challenge_active`،
     `challenges_completed`، `manual_checkins`.

3. **بطاقة إنجازي القابلة للمشاركة**
   - شاشة بطاقة بملء الشاشة (`share_card_screen.dart`):
     تدرّج أخضر مائي بنفس هوية التطبيق، النزول بالكيلو بخط
     كبير، الوزن الحالي، أيام الالتزام، السلسلة الحالية،
     النمط، واسم الطبيب المشرف والتاريخ.
   - **قرار المشاركة:** ما انضافت حزمة `share_plus` ولا أي
     حزمة تصيير صور — لأن هالبيئة ما فيها SDK قابل للتنفيذ
     فما في طريقة للتحقق من توافق حزمة جديدة مع نسخة Flutter
     على Codemagic، وفشل `pub get` كان بيكسّر البناء الموحّد
     كله. البديل المنفّذ: البطاقة مصممة كمنطقة لقطة شاشة نظيفة
     مع إرشاد صريح للمريض («خد لقطة شاشة وشاركها»)، وزر «نسخ
     ملخص الإنجاز» بينسخ ملخصاً نصياً جاهزاً للحافظة
     (`Clipboard` المدمج بـ Flutter) ليلصقه مع الصورة.
     إضافة `share_plus` لاحقاً على جهاز تطوير شغل دقائق إذا
     انرادت مشاركة مباشرة بزر واحد.

## الملفات / Files

- جديد: `lib/data/challenges.dart`، `lib/data/badges.dart`،
  `lib/screens/challenges_screen.dart`،
  `lib/screens/share_card_screen.dart`
- معدّل: `lib/data/models.dart` (حقل الهدف)،
  `lib/data/calculations.dart` (`GoalProjection` + منسّق
  تاريخ عربي بدون حزم)، `lib/services/storage.dart` (طرق
  التحديات والتأكيدات اليدوية وأيام سجل الأكل — مفاتيح جديدة
  بس)، `lib/screens/home_screen.dart` (بطاقة الهدف + أزرار
  التحديات وبطاقة الإنجاز)، `lib/screens/assessment_screen.dart`
  (حقل وزن هدف اختياري)، `README.md`، `pubspec.yaml` (النسخة).

## التحقق / Verification

- ❌ لم يُشغَّل `flutter analyze` هنا لنفس سبب النسخ السابقة —
  الكود رُوجع يدوياً سطراً بسطر على أنماط النسخ 1 و2، مع فحص
  توازن أقواس آلي لكل الملفات المعدّلة. التحليل الفعلي بيصير
  ببناء Codemagic الموحّد القادم.

## iOS release path — TestFlight (أُضيف 2026-12-21)

بعد تفعيل حساب Apple Developer عند زين، أُعيد سير العمل الموقّع إلى
`codemagic.yaml` كسير عمل ثانٍ مستقل اسمه **`ios-release`** (وسير
`verify-build` لم يُمسّ):

1. **الربط (Integration):** يصرّح سير العمل عن ربط App Store Connect
   بالاسم المرجعي الدقيق **`RafiqAlnuzul`**:
   `integrations: app_store_connect: RafiqAlnuzul` — لازم زين ينشئ
   الربط بهالاسم بالضبط بإعدادات Codemagic (مفتاح API من
   App Store Connect ← Users and Access ← Keys)، وإلا بيوقف البناء
   عند التحقق.
2. **توليد المنصات + Desugaring:** نفس خطوات verify-build حرفياً
   (`flutter create --project-name rafiq_alnuzul --org com.drzeinjamee .`
   ← بيولّد Bundle ID ‏`com.drzeinjamee.rafiq_alnuzul`، وبعده خطوة ترقيع
   بتفرض `com.drzeinjamee.rafiqalnuzul` — شوف تنبيه الاتساق تحت، وحذف
   مجلد test القالب).
3. **حقن الأيقونة:** الأيقونة المعتمدة (شريط القياس) محفوظة بجذر
   المستودع `app-icon-1024.png`، وخطوة
   `scripts/inject_ios_icon.py` بتقرأ `Contents.json` بمجموعة
   AppIcon المولّدة وتصيّر كل ملف مطلوب بحجمه البكسلي الدقيق
   (20/29/40/60/76/83.5 + تسويقي 1024)، بـ Pillow وبرجوع لـ `sips`
   تبع macOS إذا Pillow مو متوفرة — بدون أي اعتماد pip. السكربت
   مُختبَر محلياً على مجموعة AppIcon مطابقة لقالب Flutter وطلّع
   كل المقاسات صح.
4. **التوقيع:** `keychain initialize` ←
   `app-store-connect fetch-signing-files $BUNDLE_ID --type IOS_APP_STORE --create`
   (بينشئ الشهادة والبروفايل إذا ناقصين) ← `keychain add-certificates`
   ← `xcode-project use-profiles` (بيكتب ExportOptions.plist).
5. **رقم البناء:** إذا مضبوط المتغير `APP_STORE_APP_ID` (المعرّف
   الرقمي للتطبيق بـ App Store Connect) بيجيب آخر رقم بناء
   TestFlight وبيزيد 1؛ إذا مو مضبوط أو فشل الجلب، بيبني برقم 1 —
   حتى ما يفشل أول بناء. المتغير معلّق حالياً بسطر تعليق بـ yaml
   بانتظار إنشاء سجل التطبيق.
6. **البناء والنشر:** `flutter build ipa --release` مع
   `--export-options-plist`، وقسم النشر
   `publishing.app_store_connect` مع `submit_to_testflight: true`
   بيرفع الـ IPA لـ TestFlight تلقائياً. الآلة mac_mini_m2،
   ‏Flutter stable، حد البناء 60 دقيقة.

**تنبيه اتساق (حُسم 2026-12-22):** Apple رفضت تسجيل
`com.drzeinjamee.rafiq_alnuzul` بالشرطة السفلية ("Invalid identifier")،
وسجل التطبيق بـ App Store Connect عم ينشأ بـ
`com.drzeinjamee.rafiqalnuzul` (بدون شرطة سفلية). البناء بيولّد
الشكل بالشرطة السفلية من اسم المشروع، فانضافت خطوة ترقيع بـ
codemagic.yaml (بسيرَي verify-build وios-release، وبسير GitHub
Actions الاحتياطي) بتفرض `PRODUCT_BUNDLE_IDENTIFIER =
com.drzeinjamee.rafiqalnuzul` بمشروع Xcode بعد توليد المنصات،
واتحدّث متغير `BUNDLE_ID` بـ ios-release لنفس القيمة — حتى يطابق
البناء سجل App Store Connect حرفياً.

---

# تحديث — قسم معدل الحرق اليومي TDEE (2026-12-21)

طلب الدكتور زين قسماً صريحاً بيعرض معدل الحرق اليومي TDEE مع
نسبة السعرات اللازمة للنزول. رُفعت النسخة لـ `1.3.0+4`. لا حزم
جديدة، وانضاف مفتاح تخزين جديد واحد بس (`calorie_goal`) —
مفاتيح v1/v2/v3 ما تغيّرت.

## ما أُضيف / What was added

1. **حسابات TDEE التفصيلية (`TdeeResult` بـ `calculations.dart`)**
   - BMR بصيغة Mifflin-St Jeor (نفس دالة `bmr` القائمة أصلاً):
     ‎10×الوزن + 6.25×الطول − 5×العمر + 5 (ذكر) / ‏−161 (أنثى)،
     بالوزن الأحدث مسجّلاً (أو وزن التقييم إذا ما في تسجيلات).
   - TDEE ‏= BMR × معامل نشاط بالمعاملات القياسية الأربع
     (خامل 1.2، خفيف 1.375، متوسط 1.55، عالي 1.725)، مربوطة
     بمستوى نشاط الملف (0 قليل ← 1.2، 1 متوسط ← 1.55،
     2 عالي ← 1.725)؛ أي قيمة غير صالحة بترجع لافتراضي «خفيف»
     1.375 وموسومة assumed وبتظهر للمستخدم كافتراض.
     ملاحظة: معاملات `tdee()` المختصرة القديمة (1.2/1.45/1.65)
     ونطاق السعرات المقترح باقية متل ما هي — مسار مستقل تماماً
     حتى ما يتغيّر أي سلوك قائم.
   - الأهداف: ثبات ‏= TDEE، نزول ‏~0.5 كغ/أسبوع ‏= TDEE−500،
     نزول ‏~1 كغ/أسبوع ‏= TDEE−1000. **حد أمان:** ما بينعرض هدف
     تحت 1200 سعرة (أنثى) / 1500 سعرة (ذكر) أبداً — بينضغط
     للحد وبيظهر تنبيه «حدّ أدنى آمن — أي نزول أسرع بيكون
     بإشراف طبيبك». كل الأرقام موسومة «تقديرية وبتتحدث مع وزنك».

2. **شاشة «معدل حرقك اليومي» (`lib/screens/tdee_screen.dart`)**
   - بطاقتا BMR وTDEE (مع وصف مستوى النشاط والمعامل المستخدم)،
     وثلاثة صفوف أهداف قابلة للاختيار (راديو) بيظهر المختار
     مظلّلاً، ومع كل هدف سعراته والعجز الفعلي عن الحرق وتنبيه
     الحد الآمن إذا انضغط.
   - الاختيار بينحفظ بمفتاح جديد `calorie_goal` (مؤشر
     `CalorieGoal` المضاف بـ `models.dart`: ‏maintain/loseHalf/
     loseOne مع أسماء ووصوف عربية)، بدون لمس أي مفتاح قائم.
   - بتنفتح من بطاقة جديدة بالرئيسية («معدل حرقك اليومي:
     ‏~X سعرة») بتعرض الحرق الكلي، وإذا في هدف مختار بتعرضه
     مع سعراته.

3. **ربط حاسبة السعرات بالهدف المختار**
   - إذا في هدف مختار، بطاقة ملخص اليوم بالحاسبة بتقارن ضد
     رقم الهدف الواحد مباشرة («X من هدفك Y سعرة» + شريط تقدم
     ورسالة تجاوز/باقي + سطر بيذكر اسم الهدف المختار).
   - إذا ما في اختيار، السلوك القديم حرفياً: المقارنة بنطاق
     السعرات المقترح (`BodyMetrics.caloriesMin–Max`).

## الملفات / Files

- جديد: `lib/screens/tdee_screen.dart`
- معدّل: `lib/data/calculations.dart` (`activityFactor` +
  `safetyFloorKcal` + `TdeeResult`)، `lib/data/models.dart`
  (‏`CalorieGoal` ووصوفه)، `lib/services/storage.dart`
  (مفتاح `calorie_goal` + ‏load/save)،
  `lib/screens/home_screen.dart` (بطاقة الحرق اليومي)،
  `lib/screens/calorie_screen.dart` (مقارنة بالهدف المختار)،
  `pubspec.yaml` (النسخة 1.3.0+4).

## التحقق / Verification

- ❌ لم يُشغَّل `flutter analyze` هنا لنفس سبب النسخ السابقة —
  الكود رُوجع يدوياً على أنماط النسخ القائمة مع فحص توازن
  أقواس آلي للملفات المعدّلة. التحليل الفعلي بيصير ببناء
  Codemagic (`--no-fatal-infos --no-fatal-warnings`).

---

# v1.4.0+5 — بطاقة سعرات/حرق مدمجة + توسيع قاعدة الأطعمة

بطلب زين (2026-12-22): دمج بطاقتي السعرات والحرق بالرئيسية
بسطر واحد تحت زر الخطة اليومية، وتكبير قائمة الأطعمة.

## التغييرات / Changes

1. **بطاقة مدمجة بالرئيسية (`home_screen.dart`)**
   - حُذفت بطاقة «سعرات اليوم» وبطاقة «معدل حرقك اليومي»
     المنفصلتان من موضعهما القديم (فوق بطاقة الهدف).
   - بطاقة واحدة جديدة مباشرة تحت زر «خطتي اليومية حسب نمطي»،
     فيها منطقتان قابلتان للضغط مفصولتان بخط:
     - العلوية: «سعرات اليوم: X من هدفك Y سعرة» (إذا في هدف
       سعرات مختار؛ وإلا المقارنة بنطاق السعرات المقترح متل
       قبل) + بروتين اليوم — بتفتح حاسبة السعرات.
     - السفلية: «معدل حرقك اليومي: ~Z سعرة» + هدف السعرات
       المختار أو الحرق الأساسي — بتفتح شاشة TDEE.
   - باقي ترتيب الرئيسية ما تغيّر.

2. **توسيع قاعدة الأطعمة (`foods.dart`)**
   - من 133 لـ **256 صنفاً** (+123)، بنفس صيغة `FoodItem`
     والأصناف القديمة بدون أي تعديل.
   - الإضافات بأقسام جديدة بنهاية القائمة: أطباق خليجية
     (هريس، جريش، مرقوق، مظبي، حنيذ، سليق...)، محاشي ويخنات،
     أطباق مصرية وشامية، شوربات، وجبات سريعة (برجر/بيتزا/
     بطاطس بأحجامها)، بروتينات، فطور، أجبان، خبز ونشويات،
     خضار وفواكه، سلطات، حلويات (بسبوسة، لقيمات، أم علي،
     معصوب...)، ومشروبات (كرك، قهوة عربية، فيمتو، سموذي).
   - القيم تقديرات مقربة بنمط USDA للحصة المذكورة.

## التحقق / Verification

- ❌ لم يُشغَّل `flutter analyze` هنا (نفس قيد البيئة المعروف) —
  الكود رُوجع يدوياً على الأنماط القائمة، والملفان المعدّلان
  اجتازا فحص توازن الأقواس الآلي. أول تحليل فعلي ببناء
  Codemagic الجاي.

---

# v1.4.1+6 — إصلاح تجاوز بلاطات الشارات (2026-12-22)

بملاحظة زين (سكرين شوت من شاشة «تحدياتي وشاراتي»): أشرطة
تصحيح حمراء «BOTTOM OVERFLOWED BY 15 PIXELS» على بلاطات
الشارات المكتسبة و«0.0569 PIXELS» على باقي البلاطات.

## الإصلاح / Fix (`challenges_screen.dart` فقط)

- سبب التجاوز الكبير: تاريخ الحصول (مثل «22 كانون الأول
  2026») كان يلفّ لسطرين داخل البلاطة الضيقة.
- التاريخ صار بسطر واحد دائماً (`maxLines: 1`,
  `softWrap: false`) وملفوف بـ `FittedBox(scaleDown)`
  — بيتصغّر شوي بدل ما يلفّ.
- نسبة أبعاد البلاطات `childAspectRatio` من 0.82 لـ
  0.74 (بلاطات أطول بـ ~10%) — بتشيل التجاوز الكسري
  وبتعطي هامش أمان.
- حشوة البلاطة العمودية من 10 لـ 8.
- التصميم (ألوان/إيموجي 30/خطوط) ما تغيّر.
- فحصت باقي الشاشات: هيدا الـ GridView الوحيد بالتطبيق،
  فما في نمط مماثل بمكان تاني.

## التحقق / Verification

- ❌ لم يُشغَّل `flutter analyze` هنا (نفس قيد البيئة) —
  الكود رُوجع يدوياً واجتاز فحص توازن الأقواس الآلي.
  أول تحليل فعلي ببناء Codemagic الجاي.

## 2026-12-22 — ios-release: switch to automatic code signing
First ios-release run failed at step 9 (fetch-signing-files): "Cannot save Signing Certificates without certificate private key" — the manual CLI signing flow needs a CERTIFICATE_PRIVATE_KEY that was never configured. Fix: removed the manual keychain/fetch/add-certificates/use-profiles steps and the custom export-options-plist flag; ios-release now uses Codemagic automatic signing via the `ios_signing` block (distribution_type: app_store, bundle_identifier: com.drzeinjamee.rafiqalnuzul) backed by the "RafiqAlnuzul" App Store Connect integration, which manages the certificate private key server-side. Note: Codemagic validation requires `ios_signing` under `environment:` — at workflow top level it errors "extra fields not permitted" (hit and fixed same day).
- Second ios-release run (2026-12-22 ~14:18): YAML valid, automatic signing engaged, but failed fast: "No matching profiles found for bundle identifier com.drzeinjamee.rafiqalnuzul and distribution type app_store". Root cause: the App Store Connect API key was created with App Manager access; Codemagic needs an **Admin** API key to create signing certificates/profiles. Fix in progress: generate a new ASC API key with Admin access and replace the Codemagic "RafiqAlnuzul" key with it, then rerun.
- Third ios-release run (2026-12-22 ~14:27, Admin key in place): SAME "No matching profiles found" failure. Conclusion: YAML `ios_signing` automatic mode only fetches existing profiles; it does not create them. Reverted ios-release to the manual CLI flow (keychain initialize → fetch-signing-files --create → add-certificates → use-profiles → build with export-options-plist), which creates the certificate + profile, and added the piece missing in run 1: environment group "signing" with CERTIFICATE_PRIVATE_KEY (RSA key generated 2026-12-22, stored ONLY in Codemagic's secure env store + local cert_private_key.pem, gitignored — never committed).
