# لوحة تحكم تطبيق القرآن الكريم (Flutter Web + Firebase)

لوحة إدارة عربية مستقلة (RTL بالكامل) لإدارة تطبيق الموبايل الموجود في
`/Users/emad/StudioProjects/quraan_app` عبر نفس مشروع Firebase:
`quraan-app-18d92`.

> **مهم:** هذا مشروع مستقل تماماً عن تطبيق الموبايل. لا يعدّل ملفات التطبيق ولا يخزّن
> أي Service Account أو FCM Server Key أو أسرار في الكود أو المستودع.

## البنية

```text
lib/
  app/            # app.dart + router + theme
  core/           # config (مسارات_non-secret), services, providers, widgets, errors
  features/
    auth/         # تسجيل دخول الأدمن والتحقق من الصلاحية
    dashboard/    # نظرة عامة ببيانات حقيقية فقط
    app_config/   # إعدادات التطبيق (Domain + Repository + Form)
    features_management/ # إدارة ظهور/تفعيل/ترتيب الأقسام
    notifications/# منشئ الإشعارات + السجل + واجهة Backend آمنة
    analytics/    # واجهة جهّزت فقط (لا أرقام وهمية)
    settings/     # إعدادات الاتصال واسم التطبيق
  firebase_options.dart  # مولّد رسمياً بـ flutterfire configure
firestore.rules          # قواعد مقترحة (لم تُنشر)
database.rules.json      # قواعد مقترحة (لم تُنشر)
functions/               # هيكل Cloud Function آمنة لإرسال FCM v1 (لم تُنشر)
.github/workflows/       # نشر يدوي على GitHub Pages (معطّل افتراضياً)
docs/analytics_events.md # الأحداث المطلوبة مستقبلاً
```

إدارة الحالة: **Riverpod 3.5 فقط**. التوجيه: **GoRouter 18**.

## التشغيل المحلي

```bash
cd /Users/emad/StudioProjects/quraan_admin_dashboard
flutter pub get
flutter analyze
flutter run -d chrome
```

`lib/firebase_options.dart` مُولّد بالفعل لمشروع `quraan-app-18d92` (Web App: `quraan_admin_dashboard`).
إذا أردت إعادة توليده:

```bash
flutterfire configure --project=quraan-app-18d92 --platforms=web --out=lib/firebase_options.dart
```

> ملف Firebase Web config **ليس** وسيلة حماية؛ الحماية الحقيقية في Custom Claims / Allowlist
> وقواعد الأمان على الخادم.

## إعدادات Firebase Console المطلوبة يدوياً

1. **Authentication**: تفعيل مزوّد «Email/Password»، وإنشاء حساب الأدمن.
2. **Cloud Firestore** و/أو **Realtime Database**: إنشاء قاعدة البيانات (اختر واحدة؛
   الافتراضي في اللوحة `firestore`، ويمكن التبديل بـ `--dart-define=CONFIG_BACKEND=realtime`).
3. **منح صلاحية الأدمن** (بدون كتابة أي UID في الكود):
   - الطريقة الأسهل للبدء (مع الخلفية الافتراضية Firestore): في Firestore Console أنشئ
     المستند `admin_allowlist/<admin-uid>` بأي حقل (مثل `is_admin: true`)؛ يكفي وجود المستند.
     التعديل يدوياً من Console يتجاوز القواعد ويُستخدم مرة واحدة فقط للتهيئة.
   - إذا اخترت خلفية RTDB (`--dart-define=CONFIG_BACKEND=realtime`): أنشئ المفتاح
     `admin_allowlist/<admin-uid> = true` في Realtime Database بدلاً من Firestore،
     لتطابق القواعد هناك (أو استخدم Custom Claim).
   - الأفضل إنتاجياً: منح Custom Claim عبر Admin SDK:
     `await admin.auth().setCustomUserClaims(uid, { admin: true });`
     ثم إعادة تسجيل الدخول أو الضغط على «إعادة التحقق من الصلاحيات».
   - بدون إحدى الطريقتين: اللوحة تفتح صفحة تعليمات الإعداد و**لا تسمح بأي كتابة**.
4. **Hosting / GitHub Pages**: اختر واحدة عند النشر (انظر أسفل).

## قواعد الأمان المقترحة

الملفات `firestore.rules` و`database.rules.json` مقترحة **ولم تُنشر**.
راجع أسماء المسارات الفعلية في `lib/core/config/dashboard_config.dart` ثم:

```bash
firebase deploy --project=quraan-app-18d92 --only firestore:rules database:rules
```

القواعد تمنع القراءة العامة لبيانات الإشعارات وسجلات الإدارة، وتحصر الكتابة في
الأدمن (Custom Claim `admin == true` أو وجود `admin_allowlist/{uid}`)، وتتحقق من
أنواع الحقول الأساسية. الاختبار:

```bash
firebase emulators:start --only firestore,database
# أو استخدم Rules Playground في Firebase Console:
#   قراءة /app_config/main بدون auth => مسموح (يحتاجه الموبايل)
#   كتابة /app_config/main بدون auth => مرفوض
#   كتابة /notifications/{id} بأدمن => مسموح، بغير أدمن => مرفوض
```

> ملاحظة: تطبيق الموبايل الحالي لا يقرأ بعدُ هذا الـ Schema عن بُعد؛ ربطه بالـ Config
> يحتاج تعديلاً صريحاً في `quraan_app` (لم يُنفّذ احتراماً لطلب عدم تعديل التطبيق).

## مسارات البيانات الافتراضية (قابلة للضبط)

| الغرض | Firestore | Realtime Database |
|---|---|---|
| إعدادات التطبيق | `app_config/main` | `app_config` |
| الأقسام | `app_features/{id}` | — |
| الإشعارات | `notifications/{id}` | — |
| سجل التدقيق | `admin_audit_log/{id}` | `admin_audit_log/{id}` |
| نسخ سابقة قبل التعديل | `config_snapshots/{id}` | `config_snapshots/{id}` |
| قائمة الأدمن | `admin_allowlist/{uid}` | `admin_allowlist/{uid}` |
| اسم التطبيق | `dashboard_settings/general` | — |

تُسجّل سجلات التدقيق `admin_uid` و`action` و`resource` و`timestamp` و**أسماء**
الحقول المتغيرة فقط، دون قيم المفاتيح أو كلمات المرور.

## الإشعارات: لماذا زر الإرسال معطّل؟

لا يُرسل FCM HTTP v1 مباشرة من Flutter Web، ولا تُستخدم Legacy Server Key.
الإرسال يتم عبر Callable Cloud Function محمية في `functions/src/index.ts` باستخدام
Admin SDK (FCM v1) مع التحقق من صلاحية الأدمن على الخادم:

```bash
cd functions && npm install && npm run build && cd ..
firebase deploy --project=quraan-app-18d92 --only functions:sendNotification
```

بعد نشر الدالة وتأكيد اشتراك تطبيق الموبايل في الـ Topics (`all_users`,
`android_users`, `ios_users`)، فعّل الإرسال عند بناء الويب:

```bash
flutter build web --dart-define=NOTIFICATION_BACKEND_READY=true
```

قبل ذلك تُحفظ المسودات فقط، ويظهر زر الإرسال معطّلاً برسالة توضيحية، ولا يُعرض
أي نجاح وهمي. الجدولة الحقيقية غير منفّذة وتحتاج Backend موثوقاً.

## Build Web والنشر

```bash
# محلياً
flutter build web --release

# على GitHub Pages (مسار المستودع مثال، عدّله)
flutter build web --release --base-href=/quraan_admin_dashboard/
```

- `.github/workflows/deploy-pages.yml` يعمل **يدوياً فقط** (`workflow_dispatch`) بعد
  تفعيل GitHub Pages من إعدادات المستودع وضبط `base_href` الصحيح.
- **GitHub Pages** يستضيف ملفات الواجهة فقط، ولا يشغّل Cloud Functions.
- إذا احتجنا لاحقاً Firebase Hosting:
  `firebase init hosting` ثم `firebase deploy --only hosting`، وهو الأنسب للربط
  بنفس مشروع Firebase وCloud Functions، ولا يُنشر تلقائياً.
- استخدم HTTPS دائماً.

## حالة التنفيذ بصدق

- **مربوط فعلياً بـ Firebase**: تسجيل الدخول، التحقق من صلاحية الأدمن،
  قراءة/كتابة إعدادات التطبيق، إدارة الأقسام، سجل الإشعارات، سجل التدقيق، اسم التطبيق.
- **واجهة فقط / غير مكتمل**: الإرسال الفعلي للإشعارات (ينتظر نشر الـ Function،
  والـ Function المرفقة هيكل جاهز للمراجعة لم يُنشر ولم يُختبر)، شاشة Analytics
  (Empty State + توثيق الأحداث)، الجدولة، Rollback.
- **لا توجد بيانات وهمية** في أي شاشة متصلة بـ Firebase.
# quraan_app_dashboard
