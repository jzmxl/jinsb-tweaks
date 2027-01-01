# jinsb-tweaks

Tweaks for [jinsb](https://github.com/34306/jinsb).

| tweak | what it does |
|---|---|
| EndlessDock | as many apps in the dock as you like; swipe left or right through them |
| BadgeWords | words instead of red badges: the name under an icon turns into "3 emails" |

Address for the Sources tab of jinsb:

    https://raw.githubusercontent.com/jzmxl/jinsb-tweaks/main/repo

EndlessDock was tested in the Home Screen of the iOS 27.0 and 26.5 simulators (iPhone Pro Max), not on a real iPhone.
After a respring iOS moves all but the first four dock apps to the Home Screen; the tweak puts them back when jinsb
injects again. Folders are not put back.

BadgeWords is the idea of GoodGes, written anew. It was tested in the Home Screen of the iOS 27.0 simulator (iPhone Pro
Max), not on a real iPhone.

- `source/` the tweaks
- `repo/` what jinsb downloads, made from `source/` with jinsb's `tools/make_source.py source -o repo`
- `test/` quick checks against a stand-in dock
- `sim/` tests in the Home Screen of the iOS simulator (GitHub Actions)
