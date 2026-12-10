# Khoroch

Speak Bangla, track in English. Say **"ajke 120 taka rickshaw"** —
or correct yourself mid-sentence, **"gari bhara na na, cigarette
60 taka"** — and the AI keeps only your final intent, picks or
creates the category, and logs it. Debts too: **"Rahim ke 500 taka
dhar dilam."**

By **Salman Groovin**. Part of the Salman universe: quiet canvas, editorial headlines,
every category carries its own ink colour, and everything moves —
splash, page transitions, kinetic buttons, ticking numbers,
animated charts, a waveform that reacts to your voice.

## Features

- **AI Voice** (Bangla `bn_BD`): manual start/stop, editable
  transcript, retry — nothing auto-saves before you tap Save
- **Type to add** alongside voice, live preview, category chips,
  suggestions from your past entries
- **AI commands**: talk to it naturally — "last khoroch ta delete
  koro", "budget 8000 kore dao", "Rahim er debt settle koro" —
  it understands and acts (asks before anything destructive)
- **Category picker** everywhere: add, edit, type, voice review,
  plus create a category inline
- **Smart parsing** via Groq (`openai/gpt-oss-120b`, automatic fallback to `openai/gpt-oss-20b` and `qwen/qwen3.8-27b`): self-
  corrections, multiple expenses in one sentence, amounts in
  words, dates, debts, automatic new categories
- **Offline parser** fallback — no key or no net, it still works
- **Debts**: who owes you / who you owe, per-person net, settle
  with one tap, undo
- **Insights**: category donut, last-7-days chart, daily average,
  vs last month, biggest expense, recurring detection, month
  heatmap calendar, category management (rename/recolour/delete)
- **Budget** with safe-to-spend-per-day and pace warning
- Search, category filter, pin, swipe-delete with undo
- English UI, designed dark mode, all data stays on the phone
- Export everything as CSV

## Groq key

1. Get a free key at [console.groq.com](https://console.groq.com)
2. App → Settings → paste key → **Test key**
3. The key is stored only on your phone. Never in code or repo.

Test shows the real Groq error if something is wrong.

## APK (GitHub Actions)

Every push to `main` builds an APK artifact:

1. Repo → **Actions** → latest run
2. Download the **khoroch-apk** artifact
3. Install on the phone (allow unknown sources if asked)

Local build:

```sh
flutter pub get
flutter create --platforms=android --org com.salman --project-name khoroch .
# AndroidManifest needs RECORD_AUDIO + INTERNET permissions
flutter build apk --release
```

> The repo keeps no `android/` scaffold — CI generates it with
> `flutter create` and injects mic/internet permissions.

## Updating the APK (package error fix)

Old builds were signed with a fresh debug key on every CI runner,
so Android refused to install a new APK over the old one. From v4
the app is signed with one stable release key
(`signing/khoroch-release.p12.b64`, decoded by the workflow), the
package stays `com.salman.khoroch`, and `versionCode` increments
in `pubspec.yaml` — new APKs install over old ones, data intact.

One-time step: the workflow file itself must be updated once
(`.github/workflows/flutter.yml`) so CI uses the stable key. The
first stable-signed build still needs the old app deleted once;
every build after that updates in place.

> Risk note: this is a public repo and the signing key is in it,
> so anyone could sign an APK as Khoroch. Fine for a personal app
> installed manually; never use this key for a Play Store release.
> For that, move the key to GitHub Actions secrets instead.
