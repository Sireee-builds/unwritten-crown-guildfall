# Guildfall patch notes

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
