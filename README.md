![Your Only Select logo](images/logo.png)

# Your Only Select

I absolutely love the new character art banners, but I hated how much of that artwork was covered by the character select screen. So I decided to make this mod!

**Your Only Select** reworks the character select screen in **Your Only Move Is HUSTLE** so you can see both fighters' art, use custom wordmarks, favourite characters, filter the roster, and **RESELECT** your character in local matches.

## Install

1. Build the zip: `python tools/pack_mod.py` (creates `YourOnlySelect.zip`), or zip the `YourOnlySelect` folder yourself so the zip contains the folder.
2. Put `YourOnlySelect.zip` in the game's `mods` folder (for Steam: `steamapps/common/YourOnlyMoveIsHUSTLE/mods`).
3. Turn mods on in the game and restart it.

`python tools/pack_mod.py <path to mods folder>` builds the zip and copies it there in one step.

## Features

- **Roster in a center column.** The character grid sits under the match settings, so both fighters' select art stays visible.
- **Search bar.** The search bar above the roster is still there: start typing a name and the roster filters instantly, so you never have to scroll through a huge character list.
- **Favourites.** Right-click a character to favourite it. Favourites get a gold star, are pinned to the top of the roster, and are saved between sessions. Right-click again to remove it.
- **Roster filter.** Click the button next to the search bar to switch between **All**, **Favorites**, **Base** and **Modded** characters. The button turns gold while some characters are filtered out. It works together with the search bar, and your choice is remembered.
- **Minimizable match rules.** Click the **-** next to the match rules to minimize them: the roster grows to twice as many rows. Click **match rules +** to bring them back. Your choice is remembered.
- **Wordmarks.** A picked character's name slides in under their art in their player's color. Character authors can ship a custom logo too.
- **Change your pick (local matches).** Click a fighter's side to deselect them. Their art and wordmark slide away and that player can pick again.
- **Readable tiles.** Every tile is the same size and shows the character's portrait. Long names are trimmed with `..` (hover to scroll the full name), and picked characters get 1P / 2P tags.
- **Tidier sides.** P1 / P2 sit above the ring, with the styles buttons along the bottom.

## Mod Options

Open **Mod Options → Your Only Select**. Changes apply right away on the character select screen.

- **Roster columns** range from 2 to 4 and default to 4.
- **Portrait opacity** ranges from 0 to 100% and defaults to 70%.
- **Portrait framing** defaults to **Fit to tile**, which trims empty space around the portraits. **Legacy** uses each portrait's original size and spacing.

## Online

Should work online! It's client-side, so your opponent doesn't need it. Online picks stay hidden until the match starts.

## For character mod authors

You can give your fighter a custom name logo and roster portrait. Put the PNGs next to the `.tscn` file you pass to `addCustomChar`.

If your scene is `MyFighter.tscn`, use the matching filenames below.

- **`MyFighter_wordmark.png`** uses the player's color (P1 purple or P2 red). Use white artwork on a transparent background.
- **`MyFighter_wordmark_color.png`** keeps your original colors. If you include both versions, this one wins.
- **`MyFighter_tile.png`** is the roster portrait in **Fit to tile** mode. The mod shows the whole PNG, so you can choose the crop yourself.

Both wordmark versions scale to fit a 178 × 40 box. If the folder contains just one fighter, you can use the shorter names `wordmark.png`, `wordmark_color.png`, and `tile.png`. Files named after the scene take priority over the shorter names.

All three files are optional. By default, the mod shows the fighter's name in the player's color and uses their regular portrait.

## Compatibility notes

- Works with Char Loader (built into the game) and character mods that call `addCustomChar`.
- CharPortraitButton: its tiles get the same look as every other tile.
- Character mods that draw their own select portrait (for example Gyre): when a pick changes, the old portrait is cleared so it can't stay on screen.
- Fixes a Mod Options bug for every mod's page: the open page now shows again when the Mod Options window is reopened.

## Development

`tools/check_log.ps1` prints any lines in the game's log (`%APPDATA%\YourOnlyMoveIsHUSTLE\logs\godot.log`) that mention this mod or script errors from it.
