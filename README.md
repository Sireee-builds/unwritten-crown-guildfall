# Guildfall

A party RPG built with Godot 4.7.2. Recruit eight guildmates, build a team of four and lead them from Willowbrook to the capital of Aurelis. The campaign spans eight chapters, with daily dungeons, a practice arena, monster battles and the Endless Tower.

![Campaign, player home, dialogue and tower rewards](Updates/Overview.jpg)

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
- Choose a [music theme](Updates/Music.png) from the title screen or the village Help menu.

See the [play guide and test coverage](QA.md) for upgrades, rewards, controls and game modes.

## Asset handling

The game loads the original JPEG backgrounds directly and caches each texture on first use. Keep their Godot import setting at **Keep File**. The local server compresses the engine and scripts for browsers that advertise Brotli support. Keep the `.import` sidecars and `.uid` files with the source. Godot rebuilds its local cache on import.

## Development

The source lives in `game/`. The `qa/` directory contains nine automated suites. With Godot available, run `node run-tests.cjs` from the root. The runner imports assets and uses temporary fixtures for test inventory and audio settings.

Font license notices are included for [Cinzel](game/art/fonts/Cinzel-OFL.txt) and [Inter](game/art/fonts/Inter-OFL.txt).
