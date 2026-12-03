# مكتب السدير – Flutter starter

## المتطلبات
- Flutter 3.35.7 أو أحدث ضمن القناة stable
- Android SDK

## التشغيل محلياً
```bash
flutter create . --platforms=android
flutter pub get
flutter run
```

## بناء APK
```bash
flutter build apk --release
```

ملف APK الناتج:
`build/app/outputs/flutter-apk/app-release.apk`

## تنبيه
هذه نسخة تأسيسية جديدة بقاعدة بيانات SQLite محلية. لا تتضمن حالياً تسجيل دخول حقيقياً أو مزامنة سحابية أو صلاحيات موظفين أو طباعة PDF/باركود. يجب تطوير هذه الميزات واختبارها قبل اعتماد التطبيق للاستخدام التجاري.
