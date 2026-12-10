# Khoroch

Speak Bangla, track in English. Say **"ajke 120 taka rickshaw"** —
or correct yourself mid-sentence, **"gari bhara na na, cigarette
60 taka"** — and the AI keeps only your final intent, picks or
creates the category, and logs it. Debts too: **"Rahim ke 500 taka
dhar dilam."**

Part of the Salman universe: quiet canvas, editorial headlines,
every category carries its own ink colour, and everything moves —
splash, page transitions, kinetic buttons, ticking numbers,
animated charts, a waveform that reacts to your voice.

## Features

- **AI Voice** (Bangla `bn_BD`): manual start/stop, editable
  transcript, retry — nothing auto-saves before you tap Save
- **Type to add** alongside voice, same AI understanding
- **Smart parsing** via Groq (`llama-3.3-70b-versatile`): self-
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
