# Guildfall

[Patch notes](PATCH_NOTES.md) · [Play guide](QA.md) · [Godot project](game/project.godot)

![Guildfall title menu with the party overlooking the road to Aurelis at sunrise](docs/screenshots/title.jpg)

After the Fallen Sovereign betrays the guild, Halla awakens in Willowbrook. Recruit eight guildmates, choose a party of four and lead them across the river to Aurelis. The campaign spans eight chapters, with daily dungeons, monster battles and the Endless Tower.

## Title menu

Choose **Music** to change the soundtrack and title illustration together. **Settings** adjusts music, voices and effects separately. **Credits** lists the creator, artwork, engine and typefaces.

Use **Save Game** on the title screen or press **H** in Willowbrook to save from the Field Guide. Each Journey keeps one manual checkpoint alongside its autosave. **Load Game → Restore copy** opens the checkpoint in a new Journey, leaving the original Journey intact. Browser saves stay in the current browser profile on this device.

| Moonlit Crossing | Load Game |
| :---: | :---: |
| ![Continue an existing Journey beside a cellist on the lakeshore](docs/screenshots/continue.jpg) | ![Compare an autosave with a manual checkpoint before restoring](docs/screenshots/load.jpg) |
| **Lantern Reel** | **River Fair** |
| ![A fiddler and dancers at the harvest festival](docs/screenshots/lantern.jpg) | ![A flautist and a fox beside the river market](docs/screenshots/river.jpg) |
| **Settings** | **Credits** |
| ![Three audio level controls and master mute](docs/screenshots/settings.jpg) | ![Guildfall game credits](docs/screenshots/credits.jpg) |

## Screenshots

| Willowbrook | Campaign route |
| :---: | :---: |
| ![Halla beside the fountain in Willowbrook](docs/screenshots/village.jpg) | ![Chapter markers on the road to Aurelis](docs/screenshots/campaign.jpg) |
| **Guild roster** | **Daily dungeons** |
| ![Eight guildmates and party slots](docs/screenshots/roster.jpg) | ![Gold, XP and Monster Core dungeon selection](docs/screenshots/dungeons.jpg) |
| **Endless Tower** | **Home storage** |
| ![Four guildmates facing the Astral Colossus on floor ten](docs/screenshots/tower.jpg) | ![Backpack, chest and equipment at home](docs/screenshots/storage.jpg) |
| **Equipment swaps** | **Music themes** |
| ![Comparing a drop with the item a hero wears](docs/screenshots/equipment.jpg) | ![Music selection with the Lantern Reel scene and volume controls](docs/screenshots/music.jpg) |

Select a screenshot for a larger view. The save previews, later tower floors and inventory examples use test parties.

## Play in Godot

Open [game/project.godot](game/project.godot) in Godot 4.7.2, let the editor import the assets and press **F5**. The project includes its artwork, four music tracks, voice clips and combat effects. Each new journey uses a separate save.

## Play in a browser

Install Node.js and the matching Web export templates for Godot 4.7.2. Make the Godot executable available as `godot` on your PATH, or set `GODOT_BIN` to its full path. On Windows, **Play-Guildfall.cmd** builds the game on the first launch and opens the local game.

From a terminal in the repository root, run

```sh
node build-web.cjs
node serve.cjs
```

Then open [Guildfall on this computer](http://127.0.0.1:8429/). The server listens on the local loopback interface. Run `node build-web.cjs` again after source changes and refresh the browser. The generated `web/` folder is local to each checkout.

## Playing your first journey

- Walk with **WASD** or click. **M** opens the map and **E** interacts with residents or doors.
- Switch heroes with **1–4**, cast skills with **Q E R F**, and dodge with **Shift**.
- Open the backpack with **I** in the village or select **Backpack** after a dungeon win. [Equipping a drop](Updates/Equipped.png) returns the previous item to your bag at its exact rank.
- Choose a [music theme](docs/screenshots/music.jpg) from the title screen or the village Help menu.

See the [play guide and test coverage](QA.md) for upgrades, rewards, controls and game modes.

## Asset handling

The game loads the original JPEG backgrounds directly and caches each texture on first use. Keep their Godot import setting at **Keep File**. The local server compresses the engine and scripts for browsers that advertise Brotli support. Keep the `.import` sidecars and `.uid` files with the source. Godot rebuilds its local cache on import.

## Development

The source lives in `game/`. The `qa/` directory contains ten automated suites. With Godot available, run `node run-tests.cjs` from the root. The runner imports assets and uses temporary fixtures for test inventory and audio settings.

Font license notices are included for [Cinzel](game/art/fonts/Cinzel-OFL.txt) and [Inter](game/art/fonts/Inter-OFL.txt).
