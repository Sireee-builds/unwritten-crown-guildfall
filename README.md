# Guildfall

[Patch notes](PATCH_NOTES.md) · [Play guide](QA.md) · [Feature recommendations](RECOMMENDATIONS.md) · [Godot project](game/project.godot)

![Guildfall title screen at dusk, with an autumn canopy framing the village of Willowbrook](docs/screenshots/title.jpg)

Choose one of eight guildmates to challenge the Fallen Sovereign. Each hero has a different reason to break their oath. After the Archmage saves the guild, your hero wakes in Willowbrook and takes on contracts to fund the guild. Recruit the remaining seven with gold, build a party of four and lead them across the river to Aurelis. The campaign spans eight chapters, with daily dungeons, monster battles and the Endless Tower.

## Achievements

Press **B** in Willowbrook or open **Achievements** from the Guild Ledger. Follow 18 milestones across Story, Guild and Trials. A badge marks each page with unclaimed rewards. The [illustrated reward guide](ACHIEVEMENTS.md) shows all 18 original icons, goals and one-time payouts.

| Story | Trials |
| :---: | :---: |
| ![Campaign and contract milestones with individual claim buttons](docs/screenshots/achievements-story.jpg) | ![Gear, dungeon, arena and tower milestones](docs/screenshots/achievements-trials.jpg) |

## Building a guild

Open **Party → Auto Tactics** to change how each recruit fights. Save different formations for the campaign, tower and dungeons under **Party Presets**. Press **T** or click the linked portraits’ skill button when two compatible heroes are ready. All pairs share one use per wave.

Press **G** in Willowbrook or select **Guild Ledger** inside the Guild Hall. Send a reserve hero on an expedition, read Oren’s observations, or repair Nell’s mill after completing **The North Road**. The new council room in Aurelis opens after Chapter VII.

| [Party tactics](docs/screenshots/tactics.jpg) | [Three saved formations](docs/screenshots/presets.jpg) |
| :---: | :---: |
| ![Individual orders for all eight guildmates](docs/screenshots/tactics.jpg) | ![Different teams for campaign, tower and dungeons](docs/screenshots/presets.jpg) |
| **Willowbrook contracts** | **Guild Ledger** |
| ![First-clear gold and XP on all three quest cards](docs/screenshots/quests.jpg) | ![Ledger with expeditions, field journal, village repairs and the council](docs/screenshots/ledger.jpg) |
| **Expeditions** | **Field Journal** |
| ![Three routes and a choice of reserve heroes](docs/screenshots/expeditions.jpg) | ![Oren’s field notes about the hound and gear found after victory](docs/screenshots/journal.jpg) |
| **Restored mill** | **Willowbrook Guild Hall** |
| ![Nell’s repaired mill and Mara’s bread stall](docs/screenshots/mill.jpg) | ![Hall and mission board, with a link to the Guild Ledger](docs/screenshots/willowbrook-hall.jpg) |

## Gear and leveling

Starter gear gives full stat growth through level 5. As heroes level up, improve weapons for attack and head, body and foot armor for health. **Armory → Details** shows where growth slows. Equipping a better item immediately applies more of the levels already earned. Check your party’s average gear rank against the [campaign](docs/screenshots/campaign.jpg) and [dungeon](docs/screenshots/dungeons.jpg) recommendations before fighting.

| Halla at level 45 with +0 gear | Halla at level 45 with +9 gear |
| :---: | :---: |
| ![Halla at 112 attack and 1,068 health with Common gear](docs/screenshots/base-gear.jpg) | ![Halla at 585 attack and 6,334 health with Epic gear](docs/screenshots/sets.jpg) |

## The road to Aurelis

The map shows the goal, recommended level, gear and payout for each chapter. Protect the people at Ashen Road, cross the river with the last wagon, then defend the refugees. After Chapter VI, challenge the Bell Keeper for a one-time legendary item. After VIII, **Epilogues** opens on your starter’s story.

| Chapter VII | Aurelis Guild Hall |
| :---: | :---: |
| ![The party guarding the wagon on the river road](docs/screenshots/escort.jpg) | ![Reserve members gathered beside the map table at sunset](docs/screenshots/council.jpg) |
| **The Bell Keeper** | **Reserve training** |
| ![Bell Keeper challenge after earning the clapper](docs/screenshots/keeper.jpg) | ![Training limit in the Aurelis yard](docs/screenshots/training.jpg) |

## Choose your hero

Select **New Game** and click a portrait or use **1–8**. Preview the hero’s abilities, then confirm with **Begin** or **Enter**. **Esc** cancels without creating a Journey.

| Starter selection | The Broken Oath |
| :---: | :---: |
| ![Liora and her four skills alongside the full guild](docs/screenshots/starter.jpg) | ![Liora confronting the Necromancer about the captain](docs/screenshots/prologue.jpg) |

## Title menu

The first visit opens on Willowbrook at dusk with **Road to Aurelis**. Later launches cycle through the four illustrations, each with its matching soundtrack, then return to Willowbrook. Your volume levels and mute setting stay the same. In a browser, click or press a key to start playback.

Select **Music** to change the song and scene together. **Village scene** restores the animated village with lighting that suits the current track.

**Settings** adjusts music, voices and effects separately. **Credits** lists the artists, tools, engine and typefaces over the moving landscape. In the browser, **Exit** stops play and offers a way back without closing the tab.

Use **Save Game** on the title screen or press **H** in Willowbrook to save from the Field Guide. Each Journey keeps one manual checkpoint alongside its autosave. **Load Game → Restore copy** opens the checkpoint in a new Journey, leaving the original Journey intact. Browser saves stay in the current browser profile on this device.

| Road to Aurelis | Willowbrook credits |
| :---: | :---: |
| ![Heroes and banners on the road to the castle](docs/screenshots/road.jpg) | ![Three-column credits on the village scene](docs/screenshots/credits.jpg) |
| **Moonlit Crossing** | **Load Game** |
| ![Continue an existing Journey beside a cellist on the lakeshore](docs/screenshots/continue.jpg) | ![Compare an autosave with a manual checkpoint before restoring](docs/screenshots/load.jpg) |
| **Lantern Reel** | **River Fair** |
| ![A fiddler and dancers at the harvest festival](docs/screenshots/lantern.jpg) | ![A flautist and a fox beside the river market](docs/screenshots/river.jpg) |
| **Settings** | **Music themes** |
| ![Three audio level controls and master mute](docs/screenshots/settings.jpg) | ![Choose a theme or return to the village scene](docs/screenshots/music.jpg) |

## Screenshots

| Willowbrook | Campaign route |
| :---: | :---: |
| ![Halla and her guildmates in Willowbrook with rewards waiting](docs/screenshots/village.jpg) | ![Chapter markers on the road to Aurelis](docs/screenshots/campaign.jpg) |
| **Guild roster** | **Daily dungeons** |
| ![Eight guildmates and party slots](docs/screenshots/roster.jpg) | ![Gold, XP and Monster Core dungeon selection](docs/screenshots/dungeons.jpg) |
| **Endless Tower** | **Home storage** |
| ![Four guildmates facing the Astral Colossus on floor ten](docs/screenshots/tower.jpg) | ![Backpack, chest and equipment at home](docs/screenshots/storage.jpg) |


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
- Open the backpack with **I** in the village or select **Backpack** after a dungeon win. [Equipping a drop](docs/screenshots/equipment.jpg) returns the previous item to your bag at its exact rank.
- Choose a [music theme](docs/screenshots/music.jpg) from the title screen or the village Help menu.

See the [play guide and test coverage](QA.md) for upgrades, rewards, controls and game modes.

## Asset handling

The game loads the original JPEG backgrounds directly and caches each texture on first use. Keep their Godot import setting at **Keep File**. The local server compresses the engine and scripts for browsers that advertise Brotli support. Keep the `.import` sidecars and `.uid` files with the source. Godot rebuilds its local cache on import.

## Development

The source lives in `game/`. The `qa/` directory contains 24 automated suites. With Godot available, run `node run-tests.cjs` from the root. The runner imports assets and uses temporary fixtures for test inventory and audio settings.

Development guides used for this update include [dialogue systems](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/blob/main/skills/disciplines/dialogue-systems/SKILL.md), [GDScript patterns](https://github.com/alexmeckes/godot-claude-skills) and [Godot testing and exports](https://github.com/Randroids-Dojo/Godot-Claude-Skills).

Font license notices are included for [Cinzel](game/art/fonts/Cinzel-OFL.txt) and [Inter](game/art/fonts/Inter-OFL.txt).
