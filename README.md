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
    notifications/# منشئ الإشعارات + المعاينة + السجل + Navigation الآمن
    settings/     # إعدادات الاتصال واسم التطبيق
  firebase_options.dart  # مولّد رسمياً بـ flutterfire configure
assets/                 # صور وخطوط منسوخة من quraan_app (الهوية البصرية نفسها)
firestore.rules          # قواعد منشورة على quraan-app-18d92
database.rules.json      # قواعد مقترحة لـ RTDB (لم تُنشر)
functions/               # Cloud Function آمنة لإرسال FCM v1 (لم تُنشر)
.github/workflows/       # نشر يدوي على GitHub Pages (معطّل افتراضياً)
docs/remote_config_schema.md # المرجع الرسمي لـ Schema والـ Payload
```

إدارة الحالة: **Riverpod 3.5 فقط**. التوجيه: **GoRouter 18**.

### الهوية البصرية من تطبيق الموبايل
نُسخت هذه الأصول من `quraan_app/assets` (دون تعديل التطبيق) واستُخدمت في شاشة الدخول،
الشريط الجانبي، وترويسة النظرة العامة:

| الملف في اللوحة | المصدر في `quraan_app` | الاستخدام |
|---|---|---|
| `assets/png/app_icon.png` | `assets/png/app_icon.png` | شعار اللوحة (الدخول، الشريط الجانبي، AppBar، النظرة العامة) |
| `assets/png/img_bismillah.png` | `assets/png/img_bismillah.png` | البسملة ملوّنة بالذهبي الهادئ |
| `assets/jpg/time.jpg` | `assets/jpg/time.jpg` | خلفية زخرفية خفيفة خلف شاشة الدخول وترويسة النظرة العامة |
| `assets/fonts/font_*.ttf` | `assets/fonts/` | الخط العربي الموحّد مع التطبيق |

المسارات مجمّعة في `lib/core/resources/app_assets.dart`، ومكوّنات العرض في
`lib/core/widgets/brand_assets.dart`.

## التشغيل المحلي

```bash
cd /Users/emad/StudioProjects/quraan_admin_dashboard
flutter pub get
flutter analyze
flutter run -d chrome --no-web-resources-cdn
```

> `--no-web-resources-cdn` (مُضاف أيضاً لـ `.idea/runConfigurations/main_dart.xml` و
> `web/flutter_bootstrap.js`) يجعل Flutter يحمّل CanvasKit من ملفات المشروع المحلية
> بدل `www.gstatic.com`، لتجنّب شاشة بيضاء عند حجب CDN على بعض الشبكات.

`lib/firebase_options.dart` مُولّد بالفعل لمشروع `quraan-app-18d92` (Web App: `quraan_admin_dashboard`).
إذا أردت إعادة توليده:

```bash
flutterfire configure --project=quraan-app-18d92 --platforms=web --out=lib/firebase_options.dart
```

> ملف Firebase Web config **ليس** وسيلة حماية؛ الحماية الحقيقية في Custom Claims / Allowlist
> وقواعد الأمان على الخادم.

## حالة الإعداد على `quraan-app-18d92` (تم فعلياً)

- ✅ Authentication: مزوّد Email/Password مفعّل وحساب الأدمن موجود.
- ✅ Cloud Firestore: قاعدة `(default)` أُنشئت في `europe-west1`.
- ✅ `firestore.rules` **نُشرت** على المشروع.
- ✅ صلاحية الأدمن مُنحت لحساب المالك عبر **Custom Claim `{"admin": true}`**
  **و** مستند `admin_allowlist/<uid>` (`is_admin: true`) معاً.
- ⬜ Realtime Database: **غير منشأة** (غير مطلوبة مع الخلفية الافتراضية `firestore`).
- ⬜ Cloud Function `sendNotification`: **غير منشورة** (زر الإرسال يظل معطّلاً).
- ⬜ قراءة الـ Config من تطبيق الموبايل: **غير مضافة** بعد.

> عند تغيير صلاحية الأدمن لحساب جديد، استخدم Admin SDK أو Console ثم اضغط
> «إعادة التحقق من الصلاحيات» أو أعد تسجيل الدخول ليُحدَّث الـ ID Token.

## إعدادات Firebase Console عند إعادة التهيئة من الصفر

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

## قواعد الأمان

`firestore.rules` **منشورة** على المشروع. ملف `database.rules.json` ما زال مقترحاً
ولم يُنشر لأن Realtime Database غير مُنشأة أصلاً. لإعادة نشر قواعد Firestore:

```bash
firebase deploy --project=quraan-app-18d92 --only firestore:rules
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
الإجراء المتاح عند الضغط على الإشعار هو `navigate` بمفاتيح مسموحة فقط
(`home`, `quran`, `azkar`, `tasbeeh`, `ramadan`, `settings`)، والتنقل يُنفّذه تطبيق الموبايل.
المرجع الكامل للـ Schema والـ Payload: `docs/remote_config_schema.md`.

## Build Web والنشر

```bash
# محلياً
flutter build web --release --no-web-resources-cdn

# على GitHub Pages (مسار المستودع مثال، عدّله)
flutter build web --release --no-web-resources-cdn --base-href=/quraan_admin_dashboard/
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
- **واجهة فقط / غير مكتمل**: الإرسال الفعلي للإشعارات (ينتظر تفعيل Blaze ونشر
  الـ Function `sendNotification`)، الجدولة، Rollback. لا توجد واجهة Analytics.
- **لا توجد بيانات وهمية** في أي شاشة متصلة بـ Firebase.
