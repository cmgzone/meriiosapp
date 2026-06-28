# Merishaw Mail

Merishaw School mail app for Android and iOS.

The mobile app is a branded Flutter WebView wrapper around the official Mailcow/SOGo webmail:

```text
https://mail.merishawschools.sc.ke/SOGo/
```

This keeps login, Inbox, Sent, Junk/Spam, attachments, and sending aligned with the browser webmail.

## App Identity

```text
Name: Merishaw Mail
Package / Bundle ID: com.merishaw.mail
```

## Android Build

```bash
cd mobile
flutter pub get
flutter build apk --release
```

Release signing uses local files that are intentionally not committed:

```text
mobile/android/key.properties
mobile/android/app/merishaw-mail-release.jks
```

## iOS Build With GitHub Actions

The workflow is in:

```text
.github/workflows/ios.yml
```

It can build:

- unsigned iOS artifact for compile testing
- signed installable IPA when Apple signing secrets are configured

Signing setup is documented in:

```text
.github/IOS_SIGNING.md
```
