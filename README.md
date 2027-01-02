# jinsb-tweaks

Tweaks for [jinsb](https://github.com/34306/jinsb).

| tweak | what it does |
|---|---|
| EndlessDock | as many apps in the dock as you like; swipe left or right through them |
| BadgeWords | words instead of red badges: the name under an icon turns into "3 emails" |
| EveryButton | Camera, Action, lock and volume buttons: presses, holds and combinations open apps, run Shortcuts and more |

Address for the Sources tab of jinsb:

    https://raw.githubusercontent.com/jzmxl/jinsb-tweaks/main/repo

EndlessDock was tested in the Home Screen of the iOS 27.0 and 26.5 simulators (iPhone Pro Max), not on a real iPhone.
After a respring iOS moves all but the first four dock apps to the Home Screen; the tweak puts them back when jinsb
injects again. Folders are not put back.

BadgeWords is the idea of GoodGes, written anew. It was tested in the Home Screen of the iOS 27.0 simulator (iPhone Pro
Max), not on a real iPhone.

Every Button is based on [Triggr Lite](https://github.com/Jond-ie/jinsb-repo) 1.0.6 by Jond_ie and is under the same licence,
GPL-3.0 (`source/tweaks/EveryButton/LICENSE`). New are Camera Control, three presses of the Action button, Shortcuts, and an app,
Shortcut or link for each trigger. Running Shortcuts in the background follows CameraClick by taney (GPL-3.0); the idea for the
camera button is from Camera Remap by xandergreer. It was tested against a stand-in, not on a real iPhone. Use no other button
tweak next to it.

- `source/` the tweaks
- `repo/` what jinsb downloads, made from `source/` with jinsb's `tools/make_source.py source -o repo`
- `test/` quick checks against a stand-in dock
- `sim/` tests in the Home Screen of the iOS simulator (GitHub Actions)
