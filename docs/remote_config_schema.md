# المرجع الرسمي لـ Remote App Configuration

هذا الملف هو المرجع الذي سيُعتمد لاحقاً عند ربط تطبيق `quraan_app` بلوحة التحكم.
المشروع: `quraan-app-18d92` · قاعدة البيانات: `(default)` في المنطقة `europe-west1`.
لا يحتوي هذا الملف على أي أسرار أو مفاتيح خاصة أو بيانات مستخدمين.

---

## 1. المسارات الفعلية في Firestore

كل المسار مركزي في `lib/core/config/dashboard_config.dart` ولا يُكرّر في الشاشات:

| المسار | الغرض | القراءة | الكتابة |
|---|---|---|---|
| `app_config/main` | الإعدادات العامة للتطبيق (Remote Config) | عامة (`allow read: if true`) | أدمن فقط (`isAdmin() && isValidConfig()`) |
| `app_features/{featureId}` | أقسام/مزايا التطبيق وترتيبها وظهورها | عامة | أدمن فقط |
| `notifications/{notificationId}` | مسودات الإشعارات وسجل نتائج الإرسال | أدمن فقط | أدمن فقط |
| `admin_audit_log/{logId}` | سجل التدقيق (Append-only) | أدمن حسب القاعدة* | أدمن فقط، بلا تعديل/حذف |
| `config_snapshots/{snapshotId}` | نسخة سابقة قبل كل حفظ (Append-only) | أدمن حسب القاعدة* | أدمن فقط، بلا تعديل/حذف |
| `admin_allowlist/{uid}` | قائمة الأدمن المكمّلة للـ Custom Claim | مستند المستخدم نفسه | حامل Custom Claim `admin` فقط |
| `dashboard_settings/general` | إعدادات اللوحة نفسها (`app_name`) | مسجّلون | أدمن فقط |

> *ملاحظة دقيقة: القاعدة المنشورة حالياً تجمع `allow read, create` مع شرط يستخدم
> `request.resource.data`، وحقل `request.resource` غير متاح لعمليات القراءة، لذا تفشل
> قراءة `admin_audit_log` و`config_snapshots` بـ `403` حتى للأدمن. اللوحة تكتب فقط ولا تقرأ
> هاتين المجموعتين، والمراجعة تعمل من Firebase Console / Admin SDK. الإصلاح يتطلب فصل
> `allow read: if isAdmin();` عن `allow create:` وإعادة نشر القواعد عند الموافقة.

الخلفية الافتراضية هي **Firestore** (`CONFIG_BACKEND=firestore`). يوجد بديل اختياري
`CONFIG_BACKEND=realtime` يقرأ/يكتب `app_config` في Realtime Database، لكن Realtime
Database غير منشأة في المشروع الحالي.

---

## 2. Schema الكامل للـ Config (`app_config/main`)

المفاتيح العلوية الحالية في المستند الحيّ محفوظة بالكامل، ويُضاف إليها `seasonal_features`:

```json
{
  "api": {
    "base_url": "",
    "base_url_test": "",
    "image_base_url": "",
    "image_base_url_test": ""
  },
  "app_mode": {
    "force_update": false,
    "is_dev": false,
    "is_maintenance": false,
    "show_dialog": true
  },
  "android": {
    "force_update": false,
    "show_dialog": true,
    "latest_version": "",
    "min_supported_version": "",
    "store_url": ""
  },
  "ios": {
    "force_update": false,
    "show_dialog": false,
    "latest_version": "",
    "min_supported_version": "",
    "store_url": ""
  },
  "features": {
    "enable_payment": false
  },
  "integrations": {
    "maps_api_key": "",
    "socket_url": "",
    "socket_url_test": ""
  },
  "messages": {
    "forceUpdateMessage": "",
    "maintenanceMessage": "",
    "updateMessage": "",
    "welcomeMessage": ""
  },
  "version": {
    "latest_version_android": "",
    "latest_version_ios": "",
    "min_supported_version_android": "",
    "min_supported_version_ios": "",
    "android_store_url": "",
    "ios_store_url": ""
  },
  "seasonal_features": {
    "ramadan": {"enabled": false},
    "eid_fitr": {"enabled": false},
    "eid_adha": {"enabled": false},
    "nisf_shaban": {"enabled": false},
    "fasting": {"enabled": false}
  },
  "updated_at": "<Firestore Timestamp>",
  "updated_by_uid": "<admin uid>",
  "updated_by_email": "<admin email>"
}
```

قاعدة الحفظ في `AppConfigModel.toMap()`: تُحفظ جميع المفاتيح العلوية غير المعروفة كما هي في
`unknownTopLevelKeys`، وتُحفظ الحقول الإضافية داخل كل ميزة موسمية (مثل `label` أو أي حقل
مستقبلي) دون حذف، ولا يُعاد بناء الـ Schema عند تعديل حقل واحد.

---

## 3. أنواع البيانات وحدود التحقق

| الحقل | النوع | التحقق |
|---|---|---|
| `api.*`, `integrations.socket_url*` | `string` (≤1000 في القواعد) | `https://` أو `http://localhost` للتطوير |
| `app_mode.*` | `bool` | قيمة منطقية حقيقية |
| `android.*` / `ios.*` (`force_update`, `show_dialog`) | `bool` | قيمة منطقية حقيقية |
| `android.latest_version`, `min_supported_version`, `ios.*` | `string` | فارغ أو `major.minor.patch` |
| `android.store_url`, `ios.store_url` | `string` | فارغ أو رابط صالح |
| `features` | `map<string, bool>` | مفاتيح ثابتة + أي مفاتيح إضافية محفوظة |
| `messages.*` | `string` (≤2000 في القواعد) | `maintenanceMessage` مطلوب عند تفعيل الصيانة، و`forceUpdateMessage` مطلوب عند تفعيل Force Update |
| `version.*` | `string` | الإصدارات `x.y.z` والروابط `https` |
| `seasonal_features` | `map<string, map>` | ≤40 ميزة؛ كل مفتاح يطابق `^[a-z][a-z0-9_]*$`؛ `enabled` يجب أن يكون `bool`؛ `label` اختياري `string` ≤80 |
| `updated_at` | `Timestamp` (أو `int` ملي ثانية في RTDB) | يُضبط تلقائياً عند الحفظ |
| `updated_by_uid`, `updated_by_email` | `string` | يُضبطان من جلسة الأدمن |

---

## 4. Default Values

عند غياب المستند أو غياب قسم `seasonal_features` تُستخدم قيم آمنة فارغة/معطّلة فقط،
**ولا تُخترع روابط أو أرقام أو إحصاءات**:

- كل حقول الروابط والإصدارات والرسائل: `""`.
- كل مفاتيح `app_mode` و`android.force_update` و`ios.force_update`: `false`.
- `features`: `{"enable_payment": false}`.
- المزايا الموسمية الخمسة الثابتة: `{"enabled": false}` لكل منها.
- `updated_at`: غير متوفر حتى أول حفظ؛ `updated_by_*`: `""`.

---

## 5. شرح كل Feature

### أ) Features العامة (`features` و`app_features`)

| المفتاح | المعنى |
|---|---|
| `enable_payment` | ميزة الدفع داخل التطبيق؛ معطّلة افتراضياً ولا تُفعّل إلا بقرار صريح. |

مستند `app_features/{featureId}` (إدارة الأقسام من اللوحة):

```json
{
  "title": "اسم القسم",
  "description": "وصف مختصر",
  "is_visible": true,
  "is_enabled": true,
  "sort_order": 1,
  "platforms": ["android", "ios"],
  "updated_at": "<Firestore Timestamp>"
}
```

القواعد تشترط `title` نص ≤120، و`is_visible`/`is_enabled` منطقيين، و`sort_order` عدد صحيح.

### ب) المزايا الموسمية (`seasonal_features`)

المفاتيح الخمسة **ثابتة ولا تُحذف ولا تُغيّر**؛ يمكن تعديل اسم العرض (`label`) وحالة
`enabled` فقط، بينما يمكن إضافة مزايا مخصصة جديدة بأي مفتاح يطابق النمط أعلاه:

| المفتاح الثابت | الاسم المعروض الافتراضي | الاستخدام المقترح في التطبيق |
|---|---|---|
| `ramadan` | رمضان | تفعيل قسم/شعار/جدول رمضان |
| `eid_fitr` | عيد الفطر | تفعيل محتوى عيد الفطر |
| `eid_adha` | عيد الأضحى | تفعيل محتوى عيد الأضحى |
| `nisf_shaban` | نصف شعبان | تفعيل محتوى نصف شعبان |
| `fasting` | الصيام | تفعيل أدوات/تذكيرات الصيام |

`label` اختياري داخل كل عنصر؛ إذا وُجد يُعرض في اللوحة بدل الاسم الافتراضي **دون تغيير المفتاح**.

---

## 6. أمثلة JSON للـ Response

### مثال `app_config/main` (قيم افتراضية/فارغة فقط)

```json
{
  "api": {
    "base_url": "",
    "base_url_test": "",
    "image_base_url": "",
    "image_base_url_test": ""
  },
  "app_mode": {
    "force_update": false,
    "is_dev": false,
    "is_maintenance": false,
    "show_dialog": true
  },
  "android": {
    "force_update": false,
    "show_dialog": true,
    "latest_version": "",
    "min_supported_version": "",
    "store_url": ""
  },
  "ios": {
    "force_update": false,
    "show_dialog": false,
    "latest_version": "",
    "min_supported_version": "",
    "store_url": ""
  },
  "features": {"enable_payment": false},
  "integrations": {
    "maps_api_key": "",
    "socket_url": "",
    "socket_url_test": ""
  },
  "messages": {
    "forceUpdateMessage": "",
    "maintenanceMessage": "",
    "updateMessage": "",
    "welcomeMessage": ""
  },
  "version": {
    "latest_version_android": "",
    "latest_version_ios": "",
    "min_supported_version_android": "",
    "min_supported_version_ios": "",
    "android_store_url": "",
    "ios_store_url": ""
  },
  "seasonal_features": {
    "ramadan": {"enabled": false},
    "eid_fitr": {"enabled": false},
    "eid_adha": {"enabled": false},
    "nisf_shaban": {"enabled": false},
    "fasting": {"enabled": false}
  },
  "updated_at": "2026-12-29T20:42:36.486Z",
  "updated_by_uid": "XV6xOEjBeiNo5wSPU69uXQfHsQB3",
  "updated_by_email": "islam@admin.com"
}
```

### مثال مستند `app_features/{featureId}`

```json
{
  "title": "الأذكار",
  "description": "قسم الأذكار اليومية",
  "is_visible": true,
  "is_enabled": true,
  "sort_order": 2,
  "platforms": ["android", "ios"],
  "updated_at": "2026-12-29T20:42:36.486Z"
}
```

---

## 7. طريقة إضافة Feature جديدة

### من لوحة التحكم (موصى به)
1. افتح «إعدادات التطبيق» ← قسم **المزايا الموسمية (Seasonal Features)**.
2. أدخل **المفتاح الثابت** (مثل `eid_adha_2027`؛ يبدأ بحرف إنجليزي صغير ثم أحرف صغيرة/أرقام/شرطة سفلية)، واسم العرض العربي، وحالة التفعيل.
3. اضغط «إضافة ميزة موسمية» ثم **«حفظ»** في شريط الحفظ السفلي (لا يوجد حفظ تلقائي).
4. عند الحفظ يُسجَّل سجل تدقيق + نسخة سابقة، وتُقرأ النسخة المحفوظة من الخادم لإعادة بناء النموذج.

المفاتيح الخمسة الثابتة لا تظهر لها زر حذف؛ المزايا المخصصة يمكن حذفها قبل الحفظ.
أي مفتاح غير معروف موجود مسبقاً في المستند يُحفظ كما هو عند الحفظ.

### مباشرة في Firestore
أضف مفتاحاً جديداً تحت `app_config/main.seasonal_features` بالشكل `{"enabled": false, "label": "..."}`،
أو أنشئ مستنداً تحت `app_features` يستوفي شروط القواعد (`title`, `is_visible`, `is_enabled`, `sort_order`).
لا تُعِد تسمية مفتاح ثابت لأن التطبيق سيعتمد عليه.

---

## 8. Notification Payload Structure

### مستند `notifications/{notificationId}`

```json
{
  "title": "عنوان الإشعار",
  "body": "نص الإشعار",
  "target_audience": "all_users",
  "platform": "all",
  "topic": "all_users",
  "image_url": "https://example.com/banner.png",
  "type": "general",
  "action_type": "navigate",
  "action_value": "ramadan",
  "status": "draft",
  "created_at": "<Timestamp>",
  "created_by_uid": "<admin uid>",
  "created_by_email": "<admin email>"
}
```

الحالات المسموحة بالقاعدة: `draft`, `scheduled`, `sent`, `failed`.
بعد استجابة FCM الفعلية فقط تُحدَّث الحالة إلى `sent` مع `fcm_message_id` و`sent_at`،
وعند فشل حقيقي تُحدَّث إلى `failed` مع `failure_reason`.

### رسالة FCM v1 (عبر Cloud Function `sendNotification`)

المواضيع المسموحة فقط: `all_users`, `android_users`, `ios_users`.

```json
{
  "topic": "all_users",
  "notification": {
    "title": "عنوان الإشعار",
    "body": "نص الإشعار",
    "imageUrl": "https://example.com/banner.png"
  },
  "data": {
    "type": "general",
    "topic": "all_users",
    "platform": "all",
    "action_type": "navigate",
    "action_value": "ramadan"
  }
}
```

- كل قيم `data` نصوص فقط (`string`) لضمان وصولها في **Foreground** و**Background** و**Terminated**.
- لا تُرسل إشعارات من Flutter Web مباشرة، ولا يُستخدم FCM HTTP Legacy API؛ الإرسال عبر
  `firebase-admin` (FCM HTTP v1) داخل Cloud Function Callable محمية.
- يتحقق الخادم من `request.auth != null` ومن Custom Claim `admin === true` أو وجود
  `admin_allowlist/{uid}`، ويرفض أي Topic أو مسار تنقل غير مسموح، ويرفض `scheduled_at`.

---

## 9. Navigation Keys المسموح بها

| المفتاح | الاسم العربي |
|---|---|
| `home` | الرئيسية |
| `quran` | القرآن الكريم |
| `azkar` | الأذكار |
| `tasbeeh` | التسبيح |
| `ramadan` | رمضان |
| `settings` | الإعدادات |

مثال عند اختيار «فتح شاشة رمضان»:

```json
{"action_type": "navigate", "action_value": "ramadan"}
```

اللوحة تسمح بهذه القائمة فقط ولا تقبل مسارات حرة أو Deep Links أو روابط خارجية،
والـ Cloud Function تتحقق من القائمة نفسها على الخادم. **تنفيذ التنقل مسؤولية تطبيق الموبايل**،
ولا تُنفَّذ أي خطوة تنقل داخل اللوحة.

---

## 10. طريقة ربط تطبيق Flutter بالـ Config

التطبيق يقرأ `app_config/main` بصلاحية القراءة العامة وفق القواعد المنشورة:

```dart
final doc = await FirebaseFirestore.instance
    .collection('app_config')
    .doc('main')
    .get(const GetOptions(source: Source.server)); // عند التحديث اليدوي لتفادي Cache القديم
final data = doc.data();
if (data == null) return; // استخدم القيم الافتراضية الآمنة

final seasonal = Map<String, dynamic>.from(
  (data['seasonal_features'] as Map?) ?? const {},
);
final ramadanEnabled = (seasonal['ramadan'] as Map?)?['enabled'] == true;
final maintenance = data['app_mode']?['is_maintenance'] == true;
final forceUpdate = data['app_mode']?['force_update'] == true;
```

التوصيات عند التنفيذ لاحقاً في `quraan_app`:
- استخدم قراءة null-safe مع قيم افتراضية عند غياب أي مفتاح أو قسم جديد.
- تعامل مع `seasonal_features` كخريطة مفتوحة (لا تفترض ثبات عدد المفاتيح) واحتفظ بأي مفاتيح غير معروفة.
- للاستماع الحيّ: `FirebaseFirestore.instance.collection('app_config').doc('main').snapshots()`.
- للاستجابة للإشعارات في الحالات الثلاث، اقرأ `message.data['action_type']` و`message.data['action_value']`
  من FCM ثم وجّه التطبيق داخلياً إلى الشاشة المقابلة.
- **لم يُعدَّل `quraan_app` في هذه المرحلة**؛ هذا الملف هو المرجع لتلك الخطوة القادمة.

---

## ملاحظات أمنية (Phase 6)

- صلاحية الأدمن مزدوجة: Custom Claim `admin: true` **أو** مستند `admin_allowlist/{uid}`،
  وتُفرض مجدداً في `firestore.rules` وفي `sendNotification` على الخادم.
- الكتابة العامة مرفوضة في كل المجموعات؛ `admin_audit_log` و`config_snapshots` Append-only
  (يُمنع التعديل والحذف).
- عند منح أدمن جديد يُنصح بالتحقق من قيمة `is_admin: true` داخل مستندAllowlist،
  لأن القاعدة الحالية تتحقق من وجود المستند فقط (`exists`)؛ ولا يُنصح بمنح صلاحية
  عن طريق تعديل القواعد قبل مراجعة أثرها.
- لا توجد أسرار أو Service Account JSON أو FCM Server Key في هذا المشروع أو في Git.
