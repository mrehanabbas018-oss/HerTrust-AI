# Configured Android prototype build and device checks

## Local configuration

Open `config/supabase.local.json` in your editor. Enter your existing Supabase
project URL as `SUPABASE_URL` and the project's publishable key as
`SUPABASE_PUBLISHABLE_KEY`. Get these from that project's Connect dialog or
Settings > API Keys. The publishable key begins `sb_publishable_`.
See the [official Supabase API key guide](https://supabase.com/docs/guides/getting-started/api-keys).

Do not paste values into chat, screenshots, tracked files, or build logs.
The local JSON file is Git-ignored. Use only these two entries: never add a
service-role key, a secret key, or `GEMINI_API_KEY`. Gemini's key stays in
Supabase Secrets. Client publishable keys are embedded in APKs by design; they
are not server credentials, and database access still depends on existing RLS.

Build from the project directory:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-debug.ps1
```

The execution-policy override applies only to that PowerShell process; it does
not change Windows policy. The script validates the two entries, uses `flutter build apk --debug` with
`--dart-define-from-file`, suppresses Gradle command echo, redacts configuration
values, and disables automatic SDK installation for this invocation.

Output: `build/app/outputs/flutter-apk/app-debug.apk`. An APK from the earlier
plain build is unconfigured; its existence does not prove a configured build.

## Android device checklist

Use your own approved test account and disposable prototype records. These are
manual checks; the assistant has not executed live database writes.

- **Startup/login:** Install the configured debug APK; launch on Wi-Fi/mobile
  data. Confirm login, logout, invalid-password feedback, and session restoration
  after restarting. Missing configuration must not occur.
- **Expenses:** Add, edit, and delete a test expense; refresh and restart to
  confirm persistence. Check Dashboard totals and Profit overheads reflect it.
  Turn off connectivity and confirm an error appears rather than false success.
- **Delivery safety:** Validate empty/invalid fields, save a test delivery, and
  confirm its cloud badge and persistence after refresh/restart. Offline saves
  must clearly show session-only status; reconnect and test Retry Cloud.
- **Gemini AI:** Generate marketing text through the existing authenticated
  Supabase backend. Check loading/error feedback offline. Never place Gemini's
  key on the device or in the JSON configuration.
- **CSV export:** Export your expenses from Settings; open the attachment in a
  spreadsheet and check count, amounts, dates, Urdu text, quotes, and commas.
  Confirm another seller's records are absent.
- **Sharing:** Share delivery text and CSV to an app you control. Test send,
  cancellation, and returning to HerTrust. Opening a share sheet does not prove
  a message was sent; confirm the recipient yourself.

## Existing Android configuration

The main manifest includes `android.permission.INTERNET` and SEND/SEND_MULTIPLE
share queries. Supabase uses HTTPS; no cleartext exception is needed. This is a
debug prototype: the template application ID and release signing are unchanged.
