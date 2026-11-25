# Configurator for the Razer Naga

An unofficial, native macOS app for the 2014 Razer Naga (USB `1532:0040`), planned in Swift and SwiftUI.

> [!IMPORTANT]
> This project is not affiliated with, endorsed by or supported by Razer. Razer and Naga are trademarks of their owner.
> The repository contains no Razer software, artwork or firmware. Use it at your own risk.

## Status

Feasibility study. There is no app yet, only a read-only probe. See [docs/FEASIBILITY.md](docs/FEASIBILITY.md).

| Feature | State |
|---|---|
| Read firmware, DPI, polling rate, lighting state | Works in the probe, tested on one mouse |
| Change DPI | Write and restore tested on one mouse; not in the probe |
| Change polling rate, lighting | Planned; not tested |
| Remap the side buttons to single keys without Karabiner-Elements | One button tested; needs Input Monitoring permission |
| Key combinations, macros, per-app profiles | Planned; needs Accessibility permission |
| Store button bindings on the mouse | No evidence the mouse supports it |

Only the 2014 Naga is in scope.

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
