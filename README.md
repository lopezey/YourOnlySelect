# Your Only Select

![Your Only Select logo](images/logo.png)

A character select overhaul for **Your Only Move Is HUSTLE** that keeps both fighters' art in view.

**[Get it on the Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3857049783)** or **[download it from GitHub](https://github.com/lopezey/YourOnlySelect/releases/latest)**

| Before | After |
| :---: | :---: |
| ![The original character select screen, with the roster covering both fighters' art](images/before.png) | ![The same screen with Your Only Select: the roster sits in a center column and both fighters are fully visible](images/after.png) |

I absolutely love the new character art banners, but I hated how much of that artwork was covered by the character select screen. So I decided to make this mod!

## Features

- **Center column roster:** the character grid sits under the match settings, out of the way of the art.
- **Roster filter:** switch between **All**, **Favorites**, **Base** and **Modded** characters. It works together with the search bar.
- **Favourites:** right-click a character to star it and pin it to the top. Right-click again to remove it.
- **Minimizable match rules:** click **-** next to the rules to hide them and double the roster's height.
- **Reselect (local matches):** click a fighter's side to take back that pick and choose again.
- **Wordmarks:** a picked character's name slides in under their art in their player's color.
- **Readable tiles:** every tile is the same size, long names scroll when you hover, and picks get 1P / 2P tags.

Your favourites, filter and minimized rules are remembered between sessions.

## Install

### Steam Workshop

1. Subscribe on the [Workshop page](https://steamcommunity.com/sharedfiles/filedetails/?id=3857049783).
2. Turn mods on in the game and restart it.

### GitHub release

1. Download **[YourOnlySelect.zip](https://github.com/lopezey/YourOnlySelect/releases/latest/download/YourOnlySelect.zip)**. Don't unzip it.
2. Put it in the game's `mods` folder (`...\YourOnlyMoveIsHUSTLE\mods\YourOnlySelect.zip`).
3. Turn mods on in the game and restart it.

You'll need to download new versions yourself.

### From source

You need [Python 3](https://www.python.org/downloads/) to build the zip.

1. Download or clone this repository.
2. In its folder, build the mod straight into the game's `mods` folder:

   ```sh
   python tools/pack_mod.py "C:\Program Files (x86)\Steam\steamapps\common\YourOnlyMoveIsHUSTLE\mods"
   ```

   Change the path if your game is installed somewhere else.
3. Turn mods on in the game and restart it.

Use one method or the other. If you have both, the Workshop version replaces the other one.

## Options

Open **Mod Options → Your Only Select**. Changes apply right away.

| Option | Values | Default |
| --- | --- | --- |
| Roster columns | 2 to 4 | 4 |
| Portrait opacity | 0 to 100% | 70% |
| Portrait framing | **Fit to tile** trims empty space around portraits. **Legacy** keeps their original size and spacing. | Fit to tile |

## Compatibility

- **Online:** should work online! It's client-side, so your opponent doesn't need it. Online picks stay hidden until the match starts.
- **Character mods:** works with the built-in Char Loader and mods that call `addCustomChar`, including ones that draw their own select portrait, such as Gyre.
- **CharPortraitButton:** its tiles get the same look as every other tile.
- **Mod Options:** also fixes a bug where the open page was blank after reopening the Mod Options window. This applies to every mod's page.

## For character authors

You can give your fighter a custom logo and roster portrait. Put these PNGs next to the `.tscn` file you pass to `addCustomChar`. All of them are optional.

For a scene named `MyFighter.tscn`:

| File | What it does |
| --- | --- |
| `MyFighter_wordmark.png` | Logo tinted in the player's color (P1 purple, P2 red). Use white artwork on a transparent background. |
| `MyFighter_wordmark_color.png` | Logo that keeps your original colors. Used instead of the tinted one if you include both. |
| `MyFighter_tile.png` | Roster portrait for **Fit to tile** mode. The whole PNG is shown, so you choose the crop. |

Logos scale to fit a 178 × 40 box. If the folder has just one fighter, you can use `wordmark.png`, `wordmark_color.png` and `tile.png` instead. Files named after the scene take priority.

## Development

The mod's code is in [`YourOnlySelect/`](YourOnlySelect). Run `python tools/pack_mod.py` without a path to build `YourOnlySelect.zip` in this folder.

After running the game, use this to show log lines and script errors from the mod:

```powershell
.\tools\check_log.ps1
```

## Feedback

Found a bug or have an idea? [Open an issue](https://github.com/lopezey/YourOnlySelect/issues) and list the other mods you have on.
