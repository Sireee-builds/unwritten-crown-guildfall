# Guildfall · Local play guide

[Play in this browser](http://127.0.0.1:8429/) · [View game screens](README.md) · [Test results](#automated-checks)

After an update, reload with Ctrl+F5. If the link stops responding after a restart, run **Play-Guildfall.cmd** in this folder. It uses Node.js to serve the web folder on this computer.

## Start a Journey

1. Choose **New Game**. Click a portrait or use the arrow keys or **1–8** to preview Halla, Garrick, Kestrel, Edda, Torren, Corvin, Nyra or Liora.
2. Click **Your name** or press **Tab**. Enter up to 16 characters, or leave the field blank to use your starter’s name. **Enter** or **Esc** finishes editing. Once outside the name field, press **Enter** or select **Begin** to start. **Back** or **Esc** at hero selection cancels without creating a save.
3. In **The Broken Oath**, click or press **Space** or **Enter** to reveal or advance one dialogue line. Your starter confronts the Necromancer. Torren, Nyra, Corvin and Liora then fight the Fallen Sovereign.
4. During the [60-second duel](docs/screenshots/oath-battle.jpg), the heroes move around the throne room, land basic attacks and cast spells. Press **1–4** or click a portrait to issue an order. When a hero’s charge is full, select them to unleash an ultimate. **Space** pauses or resumes the duel. **Skip Battle** appears only during combat and leads to the defeat. The level 80 Archmage still rescues the guild and you wake in Willowbrook. No gold or dungeon entries are spent.
5. Your chosen guildmate starts free with one party slot. Recruit the others with gold. Halla costs 1,800 gold if you choose someone else. Changing the party leader keeps your player name and starter’s story intact.

## Saves and checkpoints

- **Continue** opens your current Journey. An unfinished prologue resumes from the beginning of its current scene. Reloading during the duel restarts the duel. **New Game** creates a separate Journey.
- **Save Game** makes a manual checkpoint. Press **H** in the village to save through the Field Guide, or press **Esc** in the village to return to the title screen and choose **Save Game**. Making a new checkpoint replaces the previous one for that Journey.
- In **Load Game**, select a Journey. Choose **Continue** for its latest autosave or **Restore copy** to open its checkpoint in a new Journey. After the prologue, both return you to Willowbrook. Browser saves stay in the current browser profile. Clearing site data or ending a private browsing session can remove them.

## Equipment, storage and music

- Open **Backpack** on a dungeon victory screen, press **I** in the village or open **Armory → Details → Backpack**. Select a drop, choose **Equip**, check the change and confirm. The item goes to its named guildmate, including heroes in reserve. The old item returns to the same backpack space with its precise rank, even if the backpack is full.
- At **My Home → Manage items**, choose a stored item to equip it directly. Keep one backpack slot free for the old item. If your backpack is full, deposit something first.
- Inside [your cottage](docs/screenshots/cottage.jpg), press **E** or choose **Manage items** to deposit spare loot, retrieve it, sell for gold or salvage for cores. When your backpack is full, you receive a warning and miss the new gear drop. Gold, XP and core rewards still arrive.
- **Improve house** costs 4,500 then 14,000 gold and raises backpack capacity from 8 to 12 to 16. **Expand chest** costs 2,500 then 8,000 gold and raises storage from 12 to 18 to 24. Equipped gear stays with the guildmate.
- Each armor piece adds 4% of base health per rank. Individual swaps leave the other two pieces alone. The smith upgrades all three equipped pieces together up to rank 15. Weapon ranks add attack and accessories improve skills.
- Select **Music** from the title screen or **Help** in the village. Choose one of the four tracks using a click or keys 1–4. Adjust music alone with the volume bar or arrow keys. **Mute all** silences the whole game. **Settings** lets you change music, sound effects and voices independently. The matching illustration appears on the title screen. Select **Village scene** to return to the layered village. Each launch advances both the scene and its track. The default village opens with **Road to Aurelis**. The four illustrations use **Road to Aurelis**, **Moonlit Crossing**, **Lantern Reel** and **River Fair** in order. On the web, click or press a key to start playback. A muted mix or music volume of zero stays silent when you reopen the game.

## Achievements

Select **Achievements** in Willowbrook or the Guild Ledger. Press **B** to open and close the book. The left and right arrows move among Story, Guild, Trials, Tower, Journal and Mastery. Red badges count unclaimed rewards. The [36 illustrated goals](ACHIEVEMENTS.md) offer a total of **18,350 gold and 32 cores** per Journey.

Bronze frames mark unfinished goals. Select **Claim** on a gold frame to collect its reward. The frame turns jade after the payment is saved. Each reward can be claimed once per Journey. It remains available after changing gear or moving a hero to reserve. Earlier saves receive credit for milestones their records can verify.

Choose **Find foes** on a monster goal or **All monsters** in Oren’s Field Journal. The [Monster Guide](docs/screenshots/monster-guide.jpg) lists unseen creatures first, with a chapter and wave, upcoming Tower floor or special challenge. Enter a battle to record a sighting. Clearing the campaign, challenging the Bell Keeper and reaching Tower floor 50 lets a fresh Journey encounter all 26 monsters. The last new Tower boss is the Flame Tyrant.

## Guild Ledger and party orders

- Select **Party → Auto Tactics** to assign Adaptive, Aggressive or Cautious behavior per recruit. Aggressive heroes press the attack. Cautious heroes leave more space and dodge earlier. You can still take direct control.
- **Party → Party Presets** saves a separate formation for the campaign, tower and dungeons. **Deploy** restores the leader and order. A missing hero, a guildmate on expedition or too few purchased slots leaves the current party unchanged.
- Press **T** in combat, or use the paired skill button. Switch directly between partners to favor that pair. Both must be alive and free of stun. Auto can trigger the skill. One use is shared across the entire party each wave.
- Lock a copy of an item in your bag, home storage or **Guildmate Details**. It stays locked through swaps. Unlock before selling, salvaging or upgrading. Matching two or three head, body and foot pieces of the same Uncommon or higher rarity gives **2% or 4%** incoming damage reduction respectively.
- Open the [Willowbrook Guild Hall](docs/screenshots/willowbrook-hall.jpg) and select **Guild Ledger**, or press **G** in the village. Oren’s **Field Journal** records monster behavior when you encounter it, counters you actually used, and loot from won battles. Practice fights do not add entries.
- After **The North Road**, pay **4,800 gold** to restore [Nell’s mill](docs/screenshots/restoration.jpg). Mara’s stall supplies 75 XP to each deployed hero once daily. Spending the first bounty on the second slot and another hero leaves the mill for a later visit.
- After Chapter VII, visit **Aurelis Hall**. Select a reserve to hear from them after the crossing and again after the defense. **Training Yard** costs 1,200 gold for up to 300 reserve XP. It stops one level below the strongest hero currently deployed. **Trophies** displays your Bell Keeper, defense and tower progress.

| Pair | Skill | Effect |
| --- | --- | --- |
| Halla and Garrick | Shatter | Stun and spear strike |
| Halla and Edda | Sunburst | Area damage with burning |
| Garrick and Torren | Ironclad | Party guard and stun |
| Kestrel and Nyra | Nightfall | Focused damage against a weakened foe |
| Corvin and Liora | Stormlight | Cleanse, healing and lightning |

### Expeditions

Send one reserve at a time. Two departures are available per local calendar day. The timer keeps running between sessions using your device clock. Recall forfeits the departure and its rewards. Claiming frees the hero for deployment. Only that hero receives expedition XP.

| Route | Opens | Duration | Gold | XP | Cores |
| --- | --- | ---: | ---: | ---: | ---: |
| Pine Hollow | With a reserve | 10 min | 400 | 120 | 0 |
| Iron Convoy | Clear III | 30 min | 800 | 240 | 1 |
| Aurelis Watch | Clear VII | 90 min | 1,500 | 420 | 2 |

### Quest Board

Each contract has two waves. The Guild Hall and village board share completion flags. The first-clear bounty is paid once per Journey. Replays pay the listed repeat amount. XP goes to each deployed hero. These fights use no dungeon attempts.

| Contract | Final enemy | First gold | Repeat gold | XP |
| --- | --- | ---: | ---: | ---: |
| The North Road | Mountain Wolf | 6,400 | 650 | 350 |
| A Stolen Banner | Troll Chief | 2,800 | 1,050 | 550 |
| Shadow at the Ruins | Fallen Champion | 4,100 | 1,475 | 750 |

## Campaign and Endless Tower

Select **Campaign** above the fountain in the village. Choose a marker on the parchment to see the last enemy, wave count, recommended level and current rewards. Select **Change Party** or press P before the fight. Clearing a chapter opens the next and saves progress. Replays award half the gold and XP, with no additional cores. Retreating or losing leaves the chapter available.

| Chapter | Recommended level | Gear rank | Goal alongside clearing waves |
| --- | ---: | ---: | --- |
| I · A Bell at Dawn | 1 | 0 | Drive off the pack |
| II · The Lost Scout | 3 | 0 | Reach the scout and stay nearby |
| III · Iron for the Gate | 5 | +1 | Recover both iron caches |
| IV · The Empty Wagon | 9 | +2 | Keep the families alive |
| V · A Bitter Spring | 15 | +3 | Stand in the spring to cleanse it |
| VI · The Signal Fire | 24 | +5 | Stay by the beacon to light it |
| VII · Beyond the River | 34 | +7 | Walk with the wagon until it crosses |
| VIII · Home Is Here | 45 | +9 | Protect the refugees at the gate |

From Chapter IV on, enemies become stronger when your deployed heroes’ average gear-supported level falls below the recommendation. Enemy damage also increases if a wave lasts longer than 21 seconds. That increase resets each wave. Stay close to a protected objective to absorb pressure from raiders. A loss leaves you free to train, change party or gear, and try again.

After VI, open **Campaign → Bell Keeper**. Stun the Keeper as the bell swings to interrupt a toll. Up to two guards can fight at once. The first victory grants 12,000 gold, 2,400 XP per deployed hero, 10 cores, a trophy and a legendary gear choice for an owned hero. If your bag is full, return later to choose the item. Replays have no payout and the fight costs no dungeon attempts.

After VIII, use **Epilogues** to read [the ending for your starter](docs/screenshots/ending.jpg) or browse the other seven stories.

For **Endless Tower**, choose **Arena → Endless Tower → Climb**. Check the upcoming enemies and rewards before entering. Moonfang Wolves, Dusk Knights and Tempest Liches rotate through the observatory. The fifth floor of each set has a miniboss with a charging attack. The tenth has a boss that casts eruptions under the party. Watch its casting animation and move before it strikes. The first pair is the Corrupted Knight and the Astral Colossus. Health and damage increase as you climb. Floors 1–4 have one opponent. Another joins at floors 5, 10, 15 and 20, up to five at once. Their health and damage scale with floor, party size and average level. There is no daily entry cost for this mode.

At **Victory**, choose **Continue** to climb immediately or **Quit** to return to the tower menu. After five seconds the game starts the next floor with Auto enabled. The party recovers between floors. A defeat stops the climb and leaves the result on screen. Select Retry Floor or Quit. The unlocked floor and its rewards are saved before the timer starts.

**Floor Guide** opens the environment preview. Choose a floor range or dungeon, then a numbered floor. You can explore every setting without unlocking a floor, starting a battle or spending an attempt.

| Tower floors | Setting | Details |
| --- | --- | --- |
| 1–10 | Astral Observatory | Golden orreries and violet prisms |
| 11–20 | Emerald Canopy | Ivy, mossy stone and garden urns |
| 21–30 | Frost Citadel | Frozen shields and ice formations |
| 31–40 | Clockwork Forge | Brass gears and glowing steam vents |
| 41–50 | Sunlit Sanctum | Winged suns and marble urns |

This sequence repeats after floor 50. Prop placement changes within each set of ten. The three daily dungeons have their own treasure, book and crystal arrangements.

## Combat and movement

With **Auto On**, your fighter approaches, attacks and changes position while skills recharge. Ranged heroes back away from pressure. Nyra approaches from an angle, and Torren can step between a threat and a ranged ally. Monsters can flank, spread out, dodge and step away from a committed attack. Watch their windups and move before the hit lands.

Click a point or press a movement key to override Auto. With **Auto Off**, you control the selected fighter while teammates keep their orders. Click an enemy or hold **Space** to approach and attack. Select **Pause** or press **Esc** to stop a normal battle and **Resume** to return.

## A route through Willowbrook

1. Press **M** to open the [village map](docs/screenshots/village-map.jpg). Select **The Old Hearth**. Walk around with **WASD**, the arrow keys or a click. Press **E** or select Aldren to speak. All eight homes have walkable interiors. Residents have voiced greetings and written replies. Leave by the door, **Village** or **Esc**.
2. Meet the five roaming villagers. Speak to [Mara](docs/screenshots/mara.jpg) near the western market and select **Dance** or press **D**. Only Mara offers this action. Hover over a guildmate on the map, in the village or in the hall to see their name and current errand. All eight heroes have staggered schedules. Your leader and heroes on expedition stay out of the roaming group.
3. Enter the [Guild Hall](docs/screenshots/willowbrook-hall.jpg) or [Armory](docs/screenshots/armory.jpg). Both entrances lead to the same floor. Walk left to recruit, to the center for the mission board or right to buy equipment. Press **E** or **Enter** at a desk, or click its sign. Movement is slower indoors. A movement key cancels a click destination.
4. Try **The North Road** at the mission board. The first victory awards 6,400 gold. If Halla is your starter, buy the second party slot for 4,000 and recruit Garrick for 2,400. Use **Deploy** if he is in reserve. Select **Lead** or press **1–4** to change who walks around.
5. Open **Armory → Collection** to preview each of the five rarities. Choose an owned hero’s item to see the actual rank. Checking a preview costs nothing. After earning more gold, buy three armor upgrades for one hero at 375, 750 and 1,125 gold. From +0, the head, body and feet should all reach Uncommon +3. Weapon and accessory ranks should stay unchanged.
6. Follow the western Arena Road to Suncrest Colosseum. Practice with a hero or the entire party. Practice pays no rewards and an unresolved spar ends in a draw at 90 seconds. Monster Arena has 100 stages with three rewarded victories per day. Endless Tower increases in difficulty each floor.
7. Try the eastern portal for Gold, XP and Monster Core dungeons. Each dungeon has two entries per local calendar day, shared among its ten levels. Entry spends an attempt even if you retreat.

## How gear affects leveling

Every recruit starts with Common +0 equipment. Weapon rank supports attack growth. The average of head, body and foot ranks supports health growth. Each piece counts, including different ranks worn together. An accessory improves skill mastery separately.

At +0, you get full attack and health growth through level 5. Beyond the supported level, only 4% of the usual **additional** level bonus applies to the affected stat. Equipping better gear immediately restores the appropriate bonus from every level you have earned. XP, items and completed chapters stay saved. Open **Armory → Details** to see which pieces need attention.

| Equipped rank | Full growth through level |
| ---: | ---: |
| +0 | 5 |
| +3 | 24 |
| +6 | 43 |
| +9 | 62 |
| +12 | 81 |
| +15 | 100 |

Party averages on the map and at the dungeon entrance use all five equipped slots of each deployed hero. Each hero’s attack and health use their own equipment. A powerful accessory can raise the party average while leaving its wearer short on defense.

At dungeon tier 10, aim for level 50 and +9 in XP, level 55 and +10 in Gold, and level 60 and +11 in Monster Core. A warning appears before entry when the average is low. Daily attempts are spent on entry.

## Equipment progression

| Rank | Tier | Inventory color |
| --- | --- | --- |
| 0–2 | Common | Gray |
| 3–5 | Uncommon | Green |
| 6–8 | Rare | Blue |
| 9–11 | Epic | Purple |
| 12–15 | Legendary | Gold |

Tiers follow the existing saved ranks. Reaching a threshold changes the art and label automatically. Each hero uses their own set. The smith upgrades the items a guildmate wears. Each swapped item retains its own rank.

## Controls

| Action | Input |
| --- | --- |
| Prologue dialogue | Click, Space or Enter to reveal or advance a line |
| Prologue duel | 1–4 or portraits for orders, Space to pause, Skip Battle to continue to the defeat |
| Walk | WASD, arrows or click ground |
| Village map | M or Map |
| Visit a stop or talk | Click a building or resident, or press E nearby |
| During a conversation | 1 or 2 to ask, D to request Mara’s dance, Esc to leave |
| Use a Guild Hall or Armory desk | E or Enter nearby, or click its sign |
| Show a guildmate’s activity | Hover over them in the village, hall or map |
| Party, quests, field guide, guild ledger, achievements | P, J, H, G, B in the village |
| Backpack | I in the village, roster, armory or dungeon lobby |
| Music and sound | Title screen or village Help menu |
| Change leader or active fighter | 1–4 or click a party portrait |
| Select enemy | Click the enemy |
| Approach and attack | Hold Space |
| Skills | Q, E, R, F or the skill frames |
| Paired skill | T or the linked skill button |
| Dodge | Shift or Dodge |
| Back or pause in normal combat | Esc |

The first click enables browser audio. The story uses written dialogue, character cues and combat sounds. The gold ring and arrow mark your active fighter. Enemies no longer show aiming lines or attack circles. Your teammates act independently.

## Automated checks

All **34 suites passed 215,000 checks** in the recorded Godot 4.7.2 run. Run `node run-tests.cjs` from the project root or open **qa/Run-bots.cmd** on Windows. The suites use isolated profiles. Run `node build-web.cjs` separately to refresh the browser build.

| Suite | Coverage | Checks |
| --- | --- | --- |
| Village and menu navigation | E at the bakehouse, resident prompts, Chapter selection, quest return and reserve hero upgrades | 22 |
| Combat regressions | Nearest tapped target, dodge timing and overlapping protection | 45 |
| Quest regressions | Area attacks, journal counter credit, rescue targeting, scout and wagon progress | 34 |
| Journey recovery | Level cap meter, missing indexes, unreadable saves and restoration to a new slot | 67 |
| Village | 8 homes, 13 residents, 26 replies, Mara’s 48-frame dance by click and keyboard, 5 venues, 200 equipment images and 30 purchases | 27,466 |
| Interiors | Keyboard and click movement, indoor speed, desk interactions, all 8 homes and the player cottage | 1,162 |
| Guildmate routines | All 8 schedules, street and hall routes, spacing and expedition availability | 79,778 |
| Interface | 147 screen states, hit areas, controls, equipment routing and dungeon entry | 26,303 |
| Starter story | Eight perspectives, speaker portraits, cue timing, rescue and legacy saves | 908 |
| Player names | Name entry and limit, keyboard focus, canceling, saves and restored Journeys | 460 |
| Starter battles | Recruitment, saved leaders and 384 first quest and chapter battles | 467 |
| Prologue | 60-second fight, orders, mandatory scenes and battle-only skip in live and paused play | 444 |
| Prologue movement | Footwork and animations at four frame rates, melee distance, manual orders and checks for violet fire | 143 |
| Controls | Auto, Pause, countdown, defeat, scaling, 100 tower layouts and 80 room previews | 21,252 |
| Campaign | 8 chapters, replay rewards, 17 campaign battles and enemy assets across 50 tower floors | 7,202 |
| Combat | 225 simulated battles | 2,154 |
| Opening difficulty | 104 battles covering all starters, opening time and health, movement after approach, team readiness and progression | 627 |
| Footwork | 39 bouts covering post-attack movement, flanking, spacing, enemy reactions and manual control | 149 |
| Home | Save migration, item transfers, upgrades, capacity limits, selling and salvage | 2,674 |
| Equipment | Dungeon drops, five gear slots, old gear, save compatibility and stat changes | 388 |
| Title menu | 25 layouts, scene and track rotation, mute, manual checkpoints, eight Journeys, interrupted prologues and restore copies | 2,385 |
| Music | Looping, crossfades, dialogue volume, reloads and controls | 2,729 |
| Combat decisions | Five linked skills, cooldowns, evasions, tactics and starter viability across 312 fights | 586 |
| Story objectives | Mission conditions, Bell Keeper, guard limits, legendary choice and epilogues | 1,579 |
| Contracts | Board and desk, both waves, previews, first-clear and replay rewards, failure and saved progress | 145 |
| Equipment sets | Individual locks, old saves, swaps, protection and damage reduction | 543 |
| Guild and village | Timed expeditions, day limits, mill, training, trophy and council views | 1,213 |
| Journal | Actual encounters, counters, victories, dropped gear, page controls and persistence | 1,141 |
| Orders | Three party presets, tactics, slots, save migration and availability | 1,096 |
| Campaign balance | All 70 four-member rosters, 507 battles, level 100 without upgrades and recommended teams | 517 |
| High-level gear | 180 fights across the campaign, Bell Keeper, tower, daily dungeons and arena | 3,816 |
| Stat scaling | 1,323 deployments covering every hero, gear rank, equipment comparisons, swaps, old saves and synergies | 16,206 |
| Achievements | 36 awards, actual encounters, legacy saves, failed writes, duplicate claims and checkpoint copies | 1,693 |
| Achievement interface | 110 views, keyboard and mouse navigation, 36 individual payouts, 3 frame states and the Monster Guide | 9,606 |

### Opening battles and first hires

In this build, all eight starters won The North Road on Auto in the opening difficulty test. None beat A Stolen Banner alone at level 1. Twelve level 3 pairs cleared it in all twelve trials.

The table below records a separate **672-battle** Auto playtest from before the combat fixes. Each solo mission used all eight level 1 starters with +0 equipment and six fixed seeds each. Each two-hero mission used all 28 possible pairs with three seeds each, in a fixed order per pair. HP is the average percentage left at the end of a battle, including losses. Times are simulated combat seconds.

| Encounter | Team | Wins | Mean HP left | Mean time |
| --- | --- | ---: | ---: | ---: |
| The North Road | Solo, level 1, +0 | 48/48 | 66.6% | 18.8 s |
| Chapter I | Solo, level 1, +0 | 48/48 | 72.9% | 17.7 s |
| Tower floor 1 | Solo, level 1, +0 | 48/48 | 84.4% | 12.9 s |
| Monster Arena stage 1 | Solo, level 1, +0 | 48/48 | 80.5% | 12.5 s |
| Gold Dungeon level 1 | Solo, level 1, +0 | 43/48 | 58.4% | 29.7 s |
| A Stolen Banner | Solo, level 1, +0 | 1/48 | 0.1% | 21.8 s |
| A Stolen Banner | Pair, level 3, +0 | 84/84 | 75.2% | 19.4 s |
| Chapter II | Solo, level 1, +0 | 3/48 | 9.8% | 21.7 s |
| Chapter II | Pair, level 3, +0 | 84/84 | 74.4% | 17.2 s |
| Chapter III | Pair, level 5, +1 | 69/84 | 46.6% | 26.4 s |
| Shadow at the Ruins | Pair, level 10, +2 | 84/84 | 75.3% | 19.2 s |

Every starter cleared **The North Road** and **Chapter I** on every tested seed. The jump in difficulty at the next mission makes the first recruit a useful investment. Try Halla and Garrick together for **Shatter**. At level 5 with +1 gear they cleared Chapter III on all three seeds. Other pairings needed more preparation.

After first reaching basic attack range in each wave, the solo heroes kept moving in all 336 encounters. In Chapter I they averaged 747 pixels of walking per fight after closing in, excluding dashes. Enemies averaged 706 pixels of walking and completed 6.1 attacks. A completed attack can still miss a hero who moved away.

### Campaign and gear

The campaign test used Auto and one fixed order per four-hero combination. At level 1 with +0 gear, 9 of 70 teams cleared Chapter IV and none cleared Chapter V. At level 10 with +0 gear, none of the 70 teams cleared Chapters VI, VII or VIII. At the suggested level and gear rank, Halla, Garrick, Kestrel and Liora won all 15 trials across IV–VIII. The 6 parties without Liora won 53 of 54 trials in VI–VIII at level 45 with +9 gear.

Level 100 parties with all five equipment slots at +0 lost Chapter VIII in 70 of 70 roster trials. Across ten challenges at levels 45 and 100, four +0 teams won just **2 of 80 fights**, both in Chapter V. They lost all 24 tier 10 dungeon attempts. At the recommended levels and equipment ranks, the same four teams won **11 of 12** tier 10 attempts. They cleared all four XP runs and all four Gold runs, plus three of four Monster Core runs.

All eight individual heroes at level 24 with +5 equipment had more attack and health than their level 100 counterparts with +0 gear. These simulations measure combat outcomes. They do not estimate time spent earning upgrades or human win rates.

| [Chapter VIII with +0 gear](docs/screenshots/rank-zero-finale.jpg) | [Chapter VIII with +9 gear](docs/screenshots/rank-nine-finale.jpg) |
| :---: | :---: |
| ![The final defense with starter gear](docs/screenshots/rank-zero-finale.jpg) | ![The final defense with upgraded gear](docs/screenshots/rank-nine-finale.jpg) |

### Browser checks

In Chrome, a fresh Journey with Liora reached Willowbrook through the opening battle and rescue. Previewing **The Empty Wagon**, pressing **P**, and returning with **Esc** kept Chapter IV selected and locked. Opening **Manage Party** from the Quest Board and pressing **Esc** returned to the contracts.

Two fresh browser Journeys in Chrome covered the ledger, expeditions, roster, tactics, smith, Guildmate Details and tier 10 dungeon warning. Halla also cleared The North Road and earned 6,400 gold, 350 XP and a gear drop on each run.

In a separate Chrome Journey, Halla completed The North Road with 6,400 gold, claimed 150 from Roadwarden and remained at 6,550 after a second click. A full reload and Continue restored the claimed badge and 6,550 balance.

In Chrome, a fresh Journey with Liora and the name Rowan stayed on the opening exchange when Esc was pressed. Advancing the dialogue led to the duel. **Skip Battle** worked while paused and returned to the Necromancer’s dialogue. After a reload during the rescue, **Continue** replayed the Archmage’s spell. A separate village check covered keyboard and click movement, visiting the armory and speaking to Aldren inside The Old Hearth.
