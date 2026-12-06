# بدّل على Google Play — كل اللي بتحتاجه

## الملفات

| شو | وين |
|---|---|
| ملف الرفع (App Bundle) | `build/app/outputs/bundle/release/app-release.aab` |
| أيقونة 512×512 | `store/icon-512.png` |
| صورة الغلاف 1024×500 | `store/feature-graphic.png` |
| صور الشاشات 1080×1920 | حط صور شاشة من تلفونك بمجلد `store/raw/`، وشغّل `flutter test tool/store_assets_test.dart`، فبيطلعوا جاهزين `store/shot-1.png`... |
| سياسة الخصوصية | `https://<عنوان السيرفر>/privacy.html` |
| حذف الحساب | `https://<عنوان السيرفر>/delete-account.html` |

> ⚠️ **مفتاح التوقيع:** `C:\Users\abood\Desktop\badel-keys\` (الملف `upload-keystore.jks` وكلمة السر بـ `key.properties`).
> خذ منه نسخة على فلاشة أو Google Drive. **إذا ضاع ما بتقدر تحدّث التطبيق.** شغّل **Play App Signing** (Google بتحفظ مفتاح التطبيق، وهاد بس مفتاح الرفع).

---

## معلومات التطبيق (Store listing)

**اسم التطبيق (30 حرف):**
- عربي: `بدّل - بدّل أغراضك مجاناً`
- English: `Badel - Swap your stuff`

**وصف قصير (80 حرف):**
- عربي: `بدّل الأغراض اللي ما بتستعملها مع ناس ببلدك، بدون فلوس.`
- English: `Swap things you don't use with people in your country — no money needed.`

**الوصف الكامل — عربي:**

بدّل اللي عندك باللي بتحتاجه! 🔄

عندك جوال قديم، كتب خلصت منها، ألعاب ما حدا بيلعب فيها؟ بدل ما تضل مركونة، بدّلها بشي بتحتاجه فعلاً — بدون ولا قرش.

✨ ليش بدّل؟
• انشر غرضك بثواني: صوّر، اكتب شو بدك مقابله، وخلص.
• كل بلد إله سوق لحاله: بتشوف أغراض بلدك ومدينتك بس.
• 34 قسم: هواتف، إلكترونيات، سيارات، أثاث، ملابس، كتب، ألعاب وأكثر.
• محادثة مباشرة مع صاحب الغرض للاتفاق على التبديل.
• احفظ الأغراض اللي عجبتك وارجعلها بعدين.
• آمن: إبلاغ عن المنشورات المخالفة وحظر أي مستخدم.
• عربي وإنجليزي.

بدّل مجاني بالكامل وبدون إعلانات.

**Full description — English:**

Swap what you have for what you need! 🔄

Got an old phone, books you've finished, toys nobody plays with? Instead of leaving them in a corner, swap them for something you actually need — without spending a penny.

✨ Why Badel?
• Post in seconds: take a photo, say what you want in return, done.
• A marketplace for your country: see items in your country and city only.
• 34 categories: phones, electronics, cars, furniture, clothes, books, toys and more.
• Chat with the owner to agree on the swap.
• Save items you like and come back later.
• Safe: report posts and block any user.
• Arabic and English.

Badel is completely free, with no ads.

**التصنيف (Category):** Shopping (تسوّق) — أو Lifestyle
**إيميل التواصل:** abood.aldeek0@gmail.com

---

## أمان البيانات (Data safety) — شو تجاوب

- **هل التطبيق بيجمع أو بيشارك بيانات؟** نعم بيجمع. **مشاركة مع جهات ثالثة:** لا.
- **هل البيانات مشفّرة أثناء النقل؟** نعم (HTTPS).
- **هل في طريقة لطلب حذف البيانات؟** نعم — من التطبيق ومن رابط صفحة حذف الحساب.

| نوع البيانات | بنجمعها؟ | ليش | إجباري؟ |
|---|---|---|---|
| Personal info → Name | نعم | App functionality, Account management | إجباري |
| Personal info → Email address | نعم | Account management | إجباري |
| Personal info → Phone number | نعم | App functionality | اختياري |
| Location → Approximate location | نعم (البلد والمدينة اللي بيختارهم) | App functionality | إجباري |
| Photos and videos → Photos | نعم | App functionality | إجباري للنشر |
| Messages → Other in-app messages | نعم | App functionality | اختياري |
| App activity → Other user-generated content | نعم (المنشورات) | App functionality | اختياري |

ما في: موقع دقيق، جهات اتصال، معلومات مالية، صحة، تتبّع إعلاني.

## تصنيف المحتوى (Content rating)

- التطبيق: **Social / Communication** — المستخدمين بيتواصلوا مع بعض: **نعم**، بيشاركوا صور ومحتوى: **نعم**.
- عنف / مواد جنسية / مقامرة / مخدرات: **لا**.
- بيتطلب: إبلاغ عن المحتوى (موجود) وحظر المستخدمين (موجود).

## الجمهور المستهدف (Target audience)

- **18+** (أو 13+). مش موجّه للأطفال.

## حساب للمراجعين (App access)

Google بتطلب حساب تجريبي عشان تجرّب التطبيق: اعمل حساب بإيميل ثاني إلك وحطه بـ **App access** مع كلمة السر.

## خطوات النشر

1. Play Console ← **Create app** ← اسم: بدّل، اللغة الافتراضية: العربية، App، Free.
2. عبّي كل البنود تحت **Set up your app** (الخصوصية، الوصول، الإعلانات: لا، التصنيف، الجمهور، أمان البيانات).
3. **Testing ← Closed testing**: ارفع الـ AAB، وضيف **12 شخص على الأقل** وخليهم يجربوه **14 يوم** (شرط للحسابات الشخصية الجديدة).
4. بعدها **Production ← Create release** وارفع نفس الـ AAB أو أحدث.
