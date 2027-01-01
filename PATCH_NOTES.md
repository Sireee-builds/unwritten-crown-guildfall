# Guildfall patch notes

## Party, combat and Journey fixes

### Walking and menus

- Press **E** at [Mara’s bakehouse](docs/screenshots/bakehouse-entry.jpg) after repairing the mill. The **Talk** prompt appears only when the key will actually start a conversation.
- Opening **Armory** from the roster keeps the recruited hero you selected, including a reserve hero. [Liora at the smith](docs/screenshots/reserve-armory.jpg) shows the name and weapon before purchase.
- **Change Party** preserves the chapter you picked, including replay and locked previews. Entering the map from Willowbrook still selects the next chapter.
- When you manage a quest party inside the Guild Hall, the Quest Board remembers which door you came through. Back returns you to the hall.
- The XP bar stays full at level 100.

### Combat and campaign

- Tapping overlapping enemies selects the closest living target under your pointer.
- A manual dodge travels the same distance at six tested frame rates. Switching heroes no longer cuts its cooldown. A frozen hero cannot waste it, and it cannot carry over into the next wave.
- Leap, Shadow Step and Thousand Cuts keep any longer invulnerability already in effect. Challenge preserves the remaining duration of a longer guard.
- Oren’s Journal credits a guard or evasion even when a different guildmate takes the same attack unprotected.
- In [The Lost Scout](docs/screenshots/auto-combat.jpg), rescuing the scout cancels attacks aimed at the scout. They no longer hit the rescuer instead.
- The scout and [wagon escort](docs/screenshots/wagon-escort.jpg) objective bars match their progress percentages. Health stays above the protected character or wagon. Completing the crossing stops the return prompt.

### Existing Journeys

- **Load Game** finds autosaves and manual checkpoints even if the Journey list is missing or out of date.
- A damaged autosave is kept intact during daily resets and New Game. Restore a readable manual checkpoint into a separate Journey from **Load Game**. This protects the original file but cannot recreate progress missing from it.

The [test report](QA.md#automated-checks) covers all 34 suites and 215,000 checks.

## The Broken Oath and life in Willowbrook

### Opening story

- Choose a starter and a name of up to 16 characters. Leaving the name blank uses the starter’s name. The Archmage uses that name during the [rescue](docs/screenshots/rescue.jpg).
- **Skip Battle** appears only during the [one-minute battle](docs/screenshots/oath-battle.jpg). It takes you to the defeat. The collapse, rescue and awakening still play. Dialogue advances one exchange at a time. Continue and Load restore the current scene for unfinished new Journeys. Older saves still open in the village.
- Torren and Nyra close in for basic attacks and move to different flanks. Corvin and Liora change positions between spells. Press **1–4** or choose a portrait to give an order. **Space** pauses the battle.
- Nyra’s [Shadow Step](docs/screenshots/prologue-shadow-step.jpg) now follows her blades. Removed the stationary violet fire over the Necromancer and under the [fallen guildmates](docs/screenshots/prologue-defeat.jpg).

### Around town

- Walk through the [Guild Hall](docs/screenshots/willowbrook-hall.jpg), [Armory](docs/screenshots/armory.jpg), all eight village homes including [Old Hearth](docs/screenshots/old-hearth.jpg), and your own cottage. The guild and smith share one floor. Walk to the desks or select their signs.
- The party leader and townsfolk walk more slowly. Recruited guildmates have individual errands inside and outside the guild. Your leader and heroes away on expeditions stay out of this rotation.
- Mara dances with her festival sprites. Villagers without dance frames stay grounded. The village map and menus have a clearer view without the haze.

### Battles and achievements

- Heroes on Auto reposition after closing to range. Enemies flank, pursue and dodge. Early fights last longer, and the second mission rewards having a recruit. See the [battle trials](QA.md) for party and gear comparisons.
- The [achievement book](ACHIEVEMENTS.md) now has 36 illustrated goals across six tabs. Bronze, gold and jade frames show progress, available rewards and completed claims. The combined reward pool is 18,350 gold and 32 cores per Journey.
- New goals cover tower floors, equipment, expeditions and discoveries. The [Monster Guide](docs/screenshots/monster-guide.jpg) points to encounters for all 26 creatures, including the Bell Keeper and Flame Tyrant.

The full test run passed 30 suites and 214,832 checks.

## Achievements

- Open **Achievements** in Willowbrook or the Guild Ledger, or press **B**. The book shows progress, [18 illustrated milestones](ACHIEVEMENTS.md) and a badge for rewards waiting on each page.
- Claim up to 9,300 gold and 15 monster cores per Journey. Each achievement pays once. Claims are saved with the new wallet balance. A failed save leaves the reward available.
- Existing Journeys receive credit for progress visible in the save. Older versions only counted attempts and departures, so dungeon wins and expedition reward collection start counting with this update.
- The [first North Road victory](docs/screenshots/achievement-unlock.jpg) still pays 6,400 gold and 350 XP. Claiming Roadwarden separately adds 150 gold.

The full run passed all 24 suites and 115,248 checks. In Chrome, a second click and a full reload both preserved Roadwarden’s claimed status and the original 150-gold payout.

## Equipment and late-game balance

- Weapon rank now controls how much of each level’s attack gain a hero can use. Health uses the combined equipped armor ranks. Common +0 supports full growth through level 5. Beyond that, extra growth is reduced to 4% until gear improves. Fully upgraded +15 gear supports level 100. Equipping better gear restores the earned stats immediately.
- The smith and backpack compare the actual stat change. **Guildmate Details** shows whether the weapon or armor needs attention. Existing XP, ranks, gear and campaign unlocks are preserved.
- Chapter and tower scaling now account for the levels supported by gear. Dungeon tier 1 is unchanged. Higher tiers are harder, with recommendations and a visible low-gear warning before entry.
- In Auto tests, [level 100 with rank-zero gear](docs/screenshots/rank-zero-finale.jpg) lost Chapter VIII in all 70 four-hero combinations. The same four heroes shown in that capture [won with level 45 and +9 gear](docs/screenshots/rank-nine-finale.jpg). All 24 unupgraded tier 10 dungeon trials failed, while all 12 trials at the suggested equipment ranks and levels succeeded.

All 22 automated suites passed 111,977 checks. Both the original starting quest and the late-game recommendations were retested.

## The Guild Ledger and the road to Aurelis

### Party and combat

- **Party** now has [Auto Tactics](docs/screenshots/tactics.jpg) and [Party Presets](docs/screenshots/presets.jpg). Save different leaders and teams for the campaign, tower and dungeons. Deployment checks recruitment, open slots and expeditions.
- Five pairs can perform a linked skill with **T** or Auto. The whole party shares one activation per wave. Heroes and enemies use target priorities, timed dodges, repositioning and skill cooldowns. Manual movement still takes priority.
- Lock individual gear to protect it through swaps, storage and upgrades. Two matching armor pieces of Uncommon or higher rarity reduce incoming damage by 2%. Three give 4%. Gear comparisons show the effect of replacing a piece.

### Contracts and story

- The board, guild desk and fight now use the same contracts for enemies, first-clear rewards, replays and deployed XP. Nell, Mara and Oswin react to progress.
- The [campaign map](docs/screenshots/campaign.jpg) shows the current objective, rewards and recommended preparation. Rescue the scout, collect iron, protect families, cleanse the spring, light the beacon, [escort the wagon](docs/screenshots/escort.jpg) and defend the refugees.
- Starting in Chapter IV, fighting below the recommended average party level increases enemy strength. Enemy damage ramps up during drawn-out waves. The finale recommends level 45 and rank 9 equipment. Earlier saves keep their unlocks.
- The [Bell Keeper](docs/screenshots/keeper.jpg) opens after Chapter VI. Interrupt a toll to prevent a guard joining the fight. The first victory earns a trophy and a choice of legendary equipment. The choice waits for bag space. After Chapter VIII, open **Epilogues** for the starter’s ending or any of the seven other stories.

### Village and guild

- Open the [Guild Ledger](docs/screenshots/ledger.jpg) from the hall or press **G** in Willowbrook. Send a reserve on a timed expedition. Each Journey has two departures per day and one active mission at a time.
- After The North Road, 4,800 gold repairs the mill and opens the bread stall. Collect 75 XP per deployed hero once a day. Oren records actual sightings, counters and battle loot in the Field Journal.
- Chapter VII opens the [Aurelis Guild Hall](docs/screenshots/council.jpg) with reserve conversations, trophies and a training yard. Paid training stops one level below the strongest deployed hero.

### Verification

All 20 suites passed 91,972 checks. Across all 70 four-hero combinations on Auto, level 10 parties with base gear won 0 of 210 tests in Chapters VI–VIII. The reference party won 15 of 15 at the recommended levels and equipment ranks in Chapters IV–VIII. These are fixed trials, not predictions of human win rates. A fresh browser Journey also cleared The North Road and received the advertised rewards.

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
