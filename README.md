# Center Column Character Select

A client-side mod for **Your Only Move Is HUSTLE** that reworks the character select screen.

- **Roster in a center column.** The character grid moves into a column under the match settings, so both fighters' select art stays visible.
- **Wordmarks.** A picked character's name slides in under their art, as a big wordmark. Mod authors can ship their own wordmark image (see below).
- **Change your pick (local matches).** Click a fighter's side to deselect them: their art and wordmark slide away and that player picks again. GO lights up once both have picked.
- **Readable tiles.** Equal-size tiles with the character's portrait, names trimmed with `..` when they don't fit (hover a tile to scroll the full name), and 1P / 2P tags on picked characters.
- **Fighter sides.** "P1" / "P2" sit above the ring, the in-game sprite shows in the ring when a character has no select art, and the styles buttons move to the bottom row (their menus open upward).

Online play is unchanged apart from the layout: the mod is marked `client_side`, so it's left out of the match mod check, it never sends anything extra over the network, and your opponent's pick is never shown early.

## Install

1. Build the zip: `python tools/pack_mod.py` (creates `CenterColumnCSS.zip`), or zip the `CenterColumnCSS` folder yourself so the zip contains the folder.
2. Put `CenterColumnCSS.zip` in the game's `mods` folder (for Steam: `steamapps/common/YourOnlyMoveIsHUSTLE/mods`).
3. Turn mods on in the game and restart it.

`python tools/pack_mod.py <path to mods folder>` builds the zip and copies it there in one step.

## Mod Options

**Mod Options → Center Column CSS**

| Setting | Values | Default |
|---|---|---|
| Roster columns | 2-4 | 4 |
| Portrait opacity (%) | 0-100 | 70 |
| Portrait framing | Fit to tile / Legacy | Fit to tile |

- **Fit to tile**: every portrait is trimmed to the figure and scaled to fill its tile, so they all line up.
- **Legacy**: portraits are drawn at their real pixel size with their author's own spacing, like the game's original buttons.

Changes apply right away on the character select screen.

## For character mod authors

Put these PNGs next to your character's `.tscn` (the scene you pass to `addCustomChar`). `<Scene>` is the scene's file name without `.tscn`; the plain names work when the folder holds one character.

| File | Used for |
|---|---|
| `<Scene>_wordmark.png` or `wordmark.png` | The wordmark under your character's art. Drawn in one cream colour so every mod's wordmarks match; use white artwork on a transparent background. Scaled to fit 178×40, keeping its shape. |
| `<Scene>_wordmark_color.png` or `wordmark_color.png` | Same, but keeps your own colours. |
| `<Scene>_tile.png` or `tile.png` | The portrait on your roster tile in **Fit to tile** framing. Drawn whole and scaled into the tile, so you choose the crop and pose. Without it, your normal portrait is trimmed automatically. |

Characters without a wordmark image get their name in big text instead.

## Compatibility notes

- Works with Char Loader (built into the game) and character mods that call `addCustomChar`.
- CharPortraitButton: its tiles get the same look as every other tile.
- Character mods that draw their own select portrait (for example Gyre): when a pick changes, the old portrait is cleared so it can't stay on screen.
- Fixes a Mod Options bug for every mod's page: the open page now shows again when the Mod Options window is reopened.

## Development

`tools/check_log.ps1` prints any lines in the game's log (`%APPDATA%\YourOnlyMoveIsHUSTLE\logs\godot.log`) that mention this mod or script errors from it.
