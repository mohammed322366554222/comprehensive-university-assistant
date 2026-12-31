# بناء APK عبر GitHub Actions

1. ارفع محتويات هذا المشروع إلى جذر مستودع GitHub (وليس مجلد المشروع كطبقة إضافية).
2. افتح تبويب Actions وفعّل GitHub Actions إذا طلب GitHub ذلك.
3. شغّل سير العمل «بناء تطبيق أندرويد APK» من زر Run workflow، أو ادفع commit جديداً إلى main/master.
4. بعد نجاح التشغيل افتح صفحة التشغيل الناجح، وانزل إلى Artifacts.
5. نزّل `comprehensive-university-assistant-android-apk` ثم فك ضغط الملف لتحصل على `app-release.apk`.

هذا المشروع يبني APK فقط ولا يحتاج إلى تفعيل GitHub Pages. أول بناء ينشئ مجلد Android تلقائياً بواسطة `flutter create --platforms=android .`.
