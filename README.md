# Configurator for the Razer Naga

An unofficial, native macOS app for the 2014 Razer Naga (USB `1532:0040`), written in Swift and SwiftUI.

> [!IMPORTANT]
> This project is not affiliated with, endorsed by or supported by Razer. Razer and Naga are trademarks of their owner.
> The repository contains no Razer software, artwork or firmware. Use it at your own risk.

## Status

Early development, no releases. Tested on one mouse. See [docs/FEASIBILITY.md](docs/FEASIBILITY.md) for how it works.

| Feature | State |
|---|---|
| Read firmware, DPI and polling rate | Works |
| Read lighting state | Works in the probe only |
| Change DPI | Works from `nagactl`, read back after each write; the app's control is not tested on hardware |
| Change polling rate, lighting | Planned; not tested |
| Remap the side buttons to single keys without Karabiner-Elements | Works through the app, and restored after a replug with the app open. Games not tested |
| Open at login | Implemented, not tested |
| Check for updates | Implemented; there are no releases yet |
| Key combinations, macros, per-app profiles | Planned; needs Accessibility permission |
| Store button bindings on the mouse | No evidence the mouse supports it |

Only the 2014 Naga is in scope.

## Build and run

Needs macOS 14 or later and Xcode with Swift 6.

```sh
swift test
./build-app.sh
open "build/Configurator for the Razer Naga.app"
```

Bindings are off until you turn them on.

- **Input Monitoring:** macOS ignores the bindings without it. The app never reads your typing. Each ad hoc rebuild needs
  the permission again: run `tccutil reset ListenEvent com.roboticsnailsoftware.naga-mac`, then grant it. Setting `SIGN_IDENTITY`
  to a certificate of yours avoids that.
- **Karabiner-Elements:** it must not modify the Naga at the same time. The app warns you and leaves Karabiner's settings alone.
- **Where bindings live:** in macOS, not on the mouse. The app sets them again after a replug or restart if it is running, so turn
  on **Open at login**. Keep the app in one place, such as Applications, so macOS can find it.
- **Quitting:** bindings stay until the mouse is unplugged or the Mac restarts. Turn them off first to remove them. Turning them
  on replaces any other per-device key mapping on the mouse's keyboard, and turning them off clears it.

The profile is stored in `~/Library/Application Support/Configurator for the Razer Naga`.

### Updates

Once a day the app asks GitHub whether there is a newer release. GitHub sees your IP address, as with any web request;
nothing about your mouse is sent. Turn it off in Settings. It opens the release page and installs nothing.

### Command line

```sh
swift run nagactl            # list commands
swift run nagactl status
```

## Releases

Releases will be ZIP files on GitHub, signed with a Developer ID and notarized by Apple. `./release.sh <version>` makes one in `dist/`
and publishes nothing; with `DRAFT=1` it also makes a draft release to review. No release has been made yet.

## Running the probe

Needs the Xcode command line tools. It sends only an allowlist of read queries, but they do go to the mouse.

```sh
clang -Wall -o naga-probe probe/naga-probe.c -framework IOKit -framework CoreFoundation
./naga-probe
```

## Contributing

- Do not add Razer's installers, firmware, artwork or code. The local `source/` folder is ignored for this reason.
- Do not copy code from OpenRazer or other GPL projects; this project is MIT licensed. Protocol facts are fine, with a note of
  where they came from.
- Remove serial numbers from captures.

## License

[MIT](LICENSE). Copyright 2026 Robotic Snail Software LLC.

The license covers this project's code only. It grants no rights to Razer's names, software or firmware.
