# Merishaw Mail Mobile

Flutter WebView client for Merishaw School email.

The current app opens the official Mailcow/SOGo webmail at:

```text
https://mail.merishawschools.sc.ke/SOGo/
```

This means login, Inbox, Sent, Spam/Junk, attachments, and sending use the same webmail path that already works in the browser.

## Android Package

```text
Application ID: com.merishaw.mail
App label: Merishaw Mail
```

## Build

```bash
flutter pub get
flutter build apk --release
```

The release APK is generated at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Signing

Release signing is configured through:

```text
android/key.properties
android/app/merishaw-mail-release.jks
```

Both files are ignored by Git. Keep a secure backup of them; future updates must be signed with the same key.
