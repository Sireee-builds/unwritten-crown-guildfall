# Guildfall patch notes

## Matching title music

- Each launch now pairs the rotating illustration with its soundtrack before playback starts. Willowbrook opens with Road to Aurelis. The next four visits show the four track illustrations in order.
- The music, voice and effects levels carry over. Muting the game or turning music down to zero keeps it silent through the next launch.
- The updated [Music screen](docs/screenshots/music.jpg) explains the rotation. Pick a different track at any time to switch its artwork and music together.
- All twelve Godot suites passed 79,190 checks. The menu tests verify the playing audio file, the number of active tracks and silent restarts.

## Eight beginnings in Willowbrook

- Start a new Journey with any guildmate. Preview all eight portraits, animated stances and skills before confirming. Back cancels the selection without creating a new save.
- Each starter confronts the Necromancer in their own words. The Archmage calls the chosen hero by name, and that hero wakes in Willowbrook. The original quartet still fights the one-minute duel.
- Your starter is free. Choosing another hero puts Halla on the roster for 1,800 gold. Other recruitment prices are unchanged. Older saves keep their existing parties.
- Willowbrook opens the first visit. The sky, mountain ridge, castle, cottages and trees move at different depths. Clouds drift, leaves fall and village windows glow. Later visits cycle through the four soundtrack illustrations before returning to the village. Your audio choice stays saved.
- The title menu and three-column Credits screen share gold tree borders and animated scenery. The web loader now shows the actual download progress. Browser Exit stops play until you reopen the game.
- The web game pack is 142.4 MB. All 12 Godot suites passed 79,141 checks, including 384 first battles across all eight starters.

[See the new title menu, starter selection and prologue](README.md).

## Four songs and a place to save

- **Music** pairs each track with its own title scene. Theme I follows the party on the Road to Aurelis. Theme II shows a cellist at Moonlit Crossing. Festival I brings the village together for Lantern Reel. Festival II follows a flautist at the River Fair.
- **Settings** remembers separate music, effects and voice levels, along with the master mute switch. **Credits**, **Settings**, **Save Game** and **Load Game** each have a new illustrated button frame.
- **Save Game** keeps one manual checkpoint for each Journey. Save from the title screen or the Field Guide in Willowbrook. Later autosaves leave the checkpoint in place.
- **Load Game** previews the party, gold, cores and chapter progress. **Restore copy** starts a separate Journey from the checkpoint. You can still return to the original autosave.
- Battles and the prologue no longer show attack circles, target rings, dash lines, floating damage and healing numbers or hit counters. The active hero marker, health bars, spell effects and dodge timing remain.
- The web pack is 138.6 MB. The export leaves out the previous title layers while preserving those files in the source project.

All ten Godot suites passed 77,311 checks, including 1,639 menu and save checks. See the [updated screenshots](README.md#title-menu) and [play guide](QA.md).

## The fractured crown

### In this update

- The title screen now shows the Guildfall wordmark, a fractured gold crown and a red gemstone. The crown also appears on the loading screen, browser tab and app icon.
- The [README](README.md) now shows the latest title screen, village, campaign, party, dungeons, tower battle, inventory and music controls.
- The Windows build helper retries a cold import up to twice if Godot 4.7.2 exits with an access violation. Other errors still stop the build.

### Equipment and storage

- Open **Backpack** after a dungeon win, or press **I** in the village. Select a drop to compare it against the matching hero’s equipment.
- Confirming a swap returns the old piece to the same backpack slot with its upgrades intact. This works with a full backpack. Equipping directly from the chest needs one free backpack slot.
- Head, body and boot ranks now contribute to health independently. Older saves keep the health bonus from their original armor set. The smith upgrades all three worn pieces together.
- Spend gold at **My Home** to expand the backpack from 8 to 16 slots and the chest from 12 to 24. A full backpack blocks new gear and displays a warning. Battle currency and XP still count.

### Music and combat

- Pick **Theme I**, **Theme II**, **Festival I** or **Festival II** from the title screen or Help. The game remembers the selection and volume, fades between tracks and lowers the music under voices.
- The Endless Tower has a miniboss on floor 5 and a boss on floor 10 in each ten-floor stretch. Win to climb after five seconds, choose Continue to skip the wait, or Quit to leave. Defeat stops the climb.

### Size and verification

| Measurement | Earlier build | Current build |
| --- | ---: | ---: |
| Godot game pack | 177.4 MB | 137.2 MB |
| All nine web files on disk | 217.3 MB | 177.3 MB |
| Transfer with the bundled server and a Brotli-capable browser | 217.3 MB | 146.8 MB |

The transfer measurement covers one request per file and excludes HTTP headers. The build uses lossless PNG compression, loads original JPEG backgrounds, creates smaller texture levels on demand and leaves unused assets out of the web pack. The music and voice files are unchanged.

All nine automated suites passed. Browser checks covered startup, music selection, campaign combat, rewards and equipment swaps.
