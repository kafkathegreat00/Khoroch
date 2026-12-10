# Khoroch

Banglay bole khoroch lekho. Salman universe er app — quiet canvas,
editorial headline, prottek categoryr nijer ink colour, ar
prottek chhoto action e animation.

Bolo: **"ajke 120 taka rickshaw"** — khoroch lekha hoye jabe,
category nije bujhe nibe.

## Features

- Voice input (Bangla, `bn_BD`) + likhe input, niche boro mic pill
- Groq API diye Bangla/Banglish bojha; key na thakle ba offline
  hole local parser — app sobsomoy kaj korbe
- Aaj + ei masher total, category breakdown, masher budget
- Search, category filter, pin, swipe kore delete + undo
- Add/edit/settings — dedicated full page
- Dark mode, sob data phone ei thake (net lage na khoroch lekhte)

## Groq key bosano

1. [console.groq.com](https://console.groq.com) theke free API key nao
2. App e upore tune icon → Settings → key paste → **Test koro**
3. Key shudhu tor phone e save thake. Code ba repo te kokhono na.

Key na dileo cholbe — local parser Bangla digit, shobdo diye
number ("pachsho taka"), ar category keyword bujhe.

## APK banano (GitHub Actions)

`main` branch e push korlei Actions APK baniye artifact hisebe
rekhe dey:

1. Repo → **Actions** tab → shesh run ta kholo
2. Niche **khoroch-apk** artifact download koro
3. Phone e install dao (unknown source allow korte hote pare)

Nije banate chaile:

```sh
flutter pub get
flutter create --platforms=android --org com.salman --project-name khoroch .
# AndroidManifest e RECORD_AUDIO + INTERNET permission lagbe
flutter build apk --release
```

> Note: repo te `android/` scaffold rakha hoy nai — CI build er
> somoy `flutter create` diye baniye ney, manifest e mic/internet
> permission bosiye. Local build eo eki kaj korte hobe.

## Design

Salman design system onujayi: bottom pill primary, press-shrink
(ripple na), borders er bodle space, accent shudhu kajer jaygay,
instant state change manei unfinished.
