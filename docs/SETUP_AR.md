# بدّل · Badel

تطبيق أندرويد (Flutter) لتبديل الأغراض: كل شخص بيعمل حساب، بينشر أغراضه مع صور ويكتب شو بدّه مقابلها، والناس بتتصفح وبتراسل صاحب الغرض بمحادثة خاصة.
An Android app (Flutter) for swapping things: people post items with photos and what they want in return, others browse and chat privately with the owner.

## المميزات / Features
- إنشاء حساب، تسجيل دخول، نسيت كلمة المرور، حذف الحساب
- نشر غرض: لحد 6 صور (بتتصغّر على التلفون)، عنوان، وصف، قسم، حالة، مدينة، "بدّه مقابله"
- الرئيسية: بحث، 10 أقسام، فلاتر (قسم، مدينة، حالة)، تحميل تلقائي عند النزول
- صفحة الغرض: معرض صور مع تكبير، صاحب الغرض، مشاركة، إبلاغ، حفظ
- محادثة خاصة مباشرة (Live) مع "تمت القراءة" وعدّاد الرسائل غير المقروءة
- حسابي: أغراضي (متاحة / تم تبديلها)، تعديل الملف والصورة، اللغة
- عربي وإنجليزي، تصميم كامل بخط Cairo مدمج بالتطبيق

## وضعين للتشغيل / Two modes
1. **وضع التجربة (الحالي):** إذا `keys.json` فاضي، التطبيق بيشتغل ببيانات تجريبية على التلفون نفسه. بتقدر تجرّب كل الشاشات، بس كل تلفون لحاله.
   Demo mode: with an empty `keys.json` the app uses sample data on the phone.
2. **الوضع الحقيقي (أونلاين):** بعد إعداد Supabase، كل المستخدمين بيشوفوا نفس الأغراض وبيحكوا مع بعض من أي مكان.
   Online mode: after the Supabase setup below, everyone shares the same data.

## إعداد Supabase (مرة وحدة، حوالي 10 دقائق) / Supabase setup
1. افتح https://supabase.com واعمل حساب مجاني (بإيميلك)، وبعدين **New project**. اختار اسم `badel` ومنطقة قريبة (مثلاً Frankfurt).
2. من القائمة: **SQL Editor** ← **New query** ← انسخ كل محتوى `supabase/setup.sql` ← **Run**، وبعدها بنفس الطريقة `supabase/002_countries.sql` (كل بلد إله سوق لحاله) و `supabase/003_regions.sql` (المدن صارت المحافظات/المناطق الرئيسية).
3. من **Project Settings** ← **API**: انسخ **Project URL** و **anon / publishable key**، وحطهم في `keys.json`:
   ```json
   { "SUPABASE_URL": "https://xxxx.supabase.co", "SUPABASE_ANON_KEY": "eyJ..." }
   ```
4. (اختياري، أسهل للتجربة) **Authentication** ← **Sign In / Providers** ← **Email** ← أطفي **Confirm email** عشان الحساب يشتغل فوراً بدون رابط تأكيد.
5. ابنِ التطبيق من جديد (تحت).

ملاحظة: مفتاح anon آمن يكون داخل التطبيق؛ الحماية الحقيقية من قواعد الأمان (RLS) اللي بملف setup.sql.

## الأوامر / Commands
```powershell
C:\Users\abood\flutter\bin\flutter.bat build apk --release   # التطبيق: build\app\outputs\flutter-apk\app-release.apk
C:\Users\abood\flutter\bin\flutter.bat test                  # الاختبارات
C:\Users\abood\flutter\bin\flutter.bat test tool\screenshots_test.dart   # صور الشاشات في build\shots
```

## لوحة الإدارة / Admin
من Supabase ← **Table Editor**: جدول `reports` فيه البلاغات، وبتقدر تخفي أي منشور بتغيير `hidden` لـ `true` بجدول `items`.

## النشر على Google Play
1. حساب مطوّر Google Play (25$ مرة وحدة).
2. إعداد Supabase (فوق) عشان التطبيق يشتغل أونلاين.
3. مفتاح توقيع (keystore) ونسخة `flutter build appbundle`، وصفحة سياسة خصوصية.
