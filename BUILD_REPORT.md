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
