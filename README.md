# BigGlance

A huge animated digital clock for the KDE Plasma 6 desktop.

<img src="screenshots/BigGlance.png" alt="BigGlance screenshot" width="700">

## Features

- Several digit styles, including solid, outline, neon, glass and retro LCD
- Animated digit changes, such as roll, split-flap and blur morph
- Colors from your Plasma theme, your wallpaper, a built-in palette or your own gradient
- Optional weather, current song, second time zone and progress lines
- Night mode that dims the clock at fixed hours or from sunset to sunrise
- Can fade when windows are open or maximised
- Stopwatch: double-click the clock

## Privacy

Weather is off by default. If you turn it on, the city you enter is sent to [Open-Meteo](https://open-meteo.com/) to look up its location and forecast. Looking up a city for night mode uses the same service.

## Requirements

KDE Plasma 6. The current song uses one of Plasma's private components, so a new Plasma release may occasionally break it.

## Install

```sh
git clone https://github.com/NulaDev/BigGlance.git
cd BigGlance
kpackagetool6 --type Plasma/Applet --install package
```

Then right-click your desktop, choose **Add or Manage Widgets…**, and search for **BigGlance**.

To update, run `git pull`, then the same command with `--upgrade` instead of `--install`, and log out and back in.

To remove it:

```sh
kpackagetool6 --type Plasma/Applet --remove org.glance.bigglance
```

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
