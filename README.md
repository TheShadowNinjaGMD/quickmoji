# Quickmoji

<!-- badges:begin -->
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Top language](https://img.shields.io/github/languages/top/TheShadowNinjaGMD/quickmoji)
[![Stars](https://img.shields.io/github/stars/TheShadowNinjaGMD/quickmoji?style=flat)](https://github.com/TheShadowNinjaGMD/quickmoji/stargazers)
<!-- badges:end -->

Free, open-source emoji and kaomoji autocomplete for macOS. Type `:rocket` or `\happy` in any app, or press ⌘⇧E / ⌘⇧K for a picker.

```
./all.sh              # build, install to /Applications, publish, release, clean up (KEEP_CACHE=1 keeps .build)
./scripts/setup.sh     # checks tools, builds the app, creates the repo, pushes, enables GitHub Pages, cuts a release
./scripts/build_app.sh # just build build/Quickmoji.app
```
On first launch grant **Accessibility** and **Input Monitoring** (System Settings > Privacy & Security), then relaunch.
**Features:** inline `:emoji`, `~kaomoji` and `;gif` suggestions anchored to the text cursor; ⌘⇧E / ⌘⇧K / ⌘⇧G boards with recents; custom keywords; open at login (menu bar 🚀 > Settings).
GIFs use the Giphy API: add a free key in Settings > GIFs. Click a GIF to paste its link, ⌘-click to paste the file.
Also: favourites (right-click an emoji), emoji categories, starred GIFs with your own keywords (star in the picker, edit keywords in Settings > Starred GIFs), animated GIF previews, and per-app memory of link vs file (click uses what that app last got, ⌘-click flips it).
Website lives in `docs/`.

**1.3:** first-run permissions walkthrough, Liquid Glass UI (macOS 26+, material before), emoji pill / kaomoji grid popups with arrow-key navigation, `\` triggers kaomoji, GIFs from Giphy + Tenor (add keys in Settings > GIFs).

**1.4:** signed as `com.anay.patro.quickmoji` (build script auto-discovers your Developer ID, falls back to Apple Development, then ad-hoc; set `NOTARY_PROFILE` to notarize). After the signing identity changes, re-grant Accessibility and Input Monitoring once.
Emoji styles (Settings > General): Apple, [Twemoji](https://github.com/jdecked/twemoji), [OpenMoji](https://openmoji.org/), [Noto animated](https://googlefonts.github.io/noto-emoji-animation/), loaded from CDNs on demand. GIF sources: Giphy, Tenor, and the keyless [snipe/animated-gifs](https://github.com/snipe/animated-gifs) repo.

## Credits and licences
Code: MIT. OpenMoji graphics: CC BY-SA 4.0. Twemoji graphics: CC BY 4.0. Noto Emoji animations: CC BY 4.0. Check the licence of any GIF you redistribute.

**1.5:** `;word` now offers emoji and GIFs together (Settings > General > "; trigger" to choose emoji only or GIFs only). Auto-updates with [Sparkle](https://sparkle-project.org): `setup.sh` creates your update key, `release.sh` publishes `docs/appcast.xml` and a GitHub release. Menu: Check for Updates…

**1.5.1:** Liquid Glass settings and onboarding (with a "Try it" box), SF Symbol menu bar icon with a GIF preview in the menu, GIFs auto-fit their preview zone, Tenor removed (Giphy + snipe/animated-gifs only).

**1.6:** `:rocket:` inserts on the closing colon; triggers only start at a word boundary (no URLs, times, terminals); real emoji keywords, shortcodes and skin tones (emojibase, downloaded at build); frequency-ranked suggestions; Accessibility-based insertion with paste fallback; GIF Trending/Recent/Starred tabs with disk cache; settings export/import; unit tests (`swift test`).

**1.6.1:** GIF suggestions and the board show live previews (sizes measured from the real GIF); the menu bar menu is now a scrollable list of GIFs; snipe/animated-gifs listing loads via jsDelivr (GitHub API fallback).

**1.6.2:** menu bar GIF list removed. Built-in GitHub API limiter: on first launch it checks GitHub's limit and caps our use at 10 below it (or 0 if the check fails); usage shows in the menu and Settings > GIFs. GIF files themselves load from raw.githubusercontent.com / jsDelivr and don't use the API.

**1.6.3:** click suggestions with the mouse (hover highlights, clicking elsewhere cancels); GIFs paste as the file itself by default (Settings > General > Paste GIFs as; ⌘-click flips it once). The GIF is written to a temp file and put on the clipboard as a file plus raw GIF data.

<!-- license:begin -->
## License

Released under the [MIT License](LICENSE).
<!-- license:end -->

<!-- more-projects:begin -->
## Check Out My Other Projects

| Project | Type |
|---|---|
| [SwiftNote](https://github.com/TheShadowNinjaGMD/SwiftNote) | macOS app |
| [Timely.app](https://github.com/TheShadowNinjaGMD/Timely.app) | Web app |
| [cobra-chess](https://github.com/TheShadowNinjaGMD/cobra-chess) | Chess tool |
| [Focus-Shade](https://github.com/TheShadowNinjaGMD/Focus-Shade) | macOS app |
| [remindersmenubar](https://github.com/TheShadowNinjaGMD/remindersmenubar) | macOS app |
| [All projects](https://theshadowninjagmd.github.io/) | Portfolio |
<!-- more-projects:end -->
