# Quick Wagon Filter

![Mod Interface](img/gui.png)

## Overview

Quick Wagon Filter is a Factorio mod designed to streamline the process of setting inventory filters for cargo wagons in trains. It provides a convenient window for selecting an item and applying it as a filter to either a single wagon or all wagons in a train.

## Why?

Manually setting filters for each inventory slot in a wagon can be tedious and time-consuming. Quick Wagon Filter simplifies this process, allowing you to set filters with just a few clicks.

## How to Use

1. Open the inventory of a cargo wagon (Factorio 2.1).
2. Pick an item in the mod's window. Tip: filter a single slot by hand first, the window picks it up automatically.
3. Keep **Any quality** ticked to accept the item whatever its quality, or untick it to only accept the selected quality.
4. Click **Apply to this wagon** or **Apply to all wagons** (every cargo wagon of the train).
5. Use **Clear this wagon** or **Clear all wagons** to remove the filters.

Slots that already hold a different item cannot be filtered; the mod tells you how many were skipped.

## Manual Installation

1. Download the mod from the [Mod Portal](https://mods.factorio.com/mod/quick-wagon-filter) or from the [GitHub releases](https://github.com/Syt-ha/factorio-mod-quick-wagon-filter/releases).
2. Place the downloaded ZIP file into the "mods" folder of your Factorio installation.
3. Launch Factorio and enable the mod in the mod settings.

## Development

- Pushing a tag that matches `info.json` (e.g. `v0.3.0`) builds the mod zip on GitHub Actions and attaches it to a release.
- `.luarc.json` configures the Lua language server; install [FMTK](https://marketplace.visualstudio.com/items?itemName=justarandomgeek.factoriomod-debug) in VS Code for the Factorio API types.

## Feedback and Contributions

Feedback, bug reports, and contributions are welcome! Feel free to [open an issue](https://github.com/Syt-ha/factorio-mod-quick-wagon-filter/issues) or submit a pull request.

## License

This mod is licensed under the [GNU Lesser General Public License](https://www.gnu.org/licenses/lgpl-3.0.en.html).

Happy filtering!