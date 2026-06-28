# iOS GitHub Actions Signing

The workflow at `.github/workflows/ios.yml` can always build an unsigned iOS artifact for CI verification.

To build an installable signed IPA, add these GitHub repository secrets:

```text
IOS_CERTIFICATE_P12_BASE64
IOS_CERTIFICATE_PASSWORD
IOS_PROVISIONING_PROFILE_BASE64
```

The certificate must be an Apple Developer signing certificate exported as `.p12`.
The provisioning profile must match this bundle ID:

```text
com.merishaw.mail
```

## Convert Files To Base64

On macOS:

```bash
base64 -i certificate.p12 | pbcopy
base64 -i Merishaw_Mail.mobileprovision | pbcopy
```

Paste those copied values into the matching GitHub secrets.

## Run The Workflow

In GitHub, open:

```text
Actions -> Build Merishaw Mail iOS -> Run workflow
```

Use:

```text
signed = false
```

for a compile-only artifact.

Use:

```text
signed = true
export_method = ad-hoc
```

for an installable IPA using an Ad Hoc provisioning profile.
