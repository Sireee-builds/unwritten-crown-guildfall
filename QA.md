# Guildfall · Local play guide

[Play in this browser](http://127.0.0.1:8429/) · [View game screens](Updates/Overview.jpg)

After an update, reload with Ctrl+F5. If the link stops responding after a restart, run **Play-Guildfall.cmd** in this folder. It uses Node.js to serve the web folder on this computer.

## Equipment and music

- Open **Backpack** on a dungeon victory screen, press **I** in the village or open **Armory → Details → Backpack**. Select a drop, choose **Equip**, check the change and confirm. The item goes to its named guildmate, including heroes in reserve. The old item returns to the same backpack space with its precise rank, even if the backpack is full.
- At **My Home → Manage items**, choose a stored item to equip it directly. Keep one backpack slot free for the old item. If your backpack is full, deposit something first.
- Each armor piece adds 4% of base health per rank. Individual swaps leave the other two pieces alone. The smith upgrades all three equipped pieces together up to rank 15. Weapon ranks add attack and accessories improve skills.
- Select **Music** from the title screen or **Help** in the village. Choose one of the four tracks using a click or keys 1–4. Adjust music alone with the volume bar or arrow keys. **Mute all** silences the whole game. **Settings** lets you change music, sound effects and voices independently. The matching illustration appears on the title screen. Select **Village scene** to return to the layered village. Each launch advances both the scene and its track. The default village opens with **Road to Aurelis**. The four illustrations use **Road to Aurelis**, **Moonlit Crossing**, **Lantern Reel** and **River Fair** in order. On the web, click or press a key to start playback. A muted mix or music volume of zero stays silent when you reopen the game.

## Where to begin

- **New Game** lets you choose Halla, Garrick, Kestrel, Edda, Torren, Corvin, Nyra or Liora. Click a portrait or use the arrow keys or **1–8**. Confirm with **Begin** or **Enter**. Returning with **Back** or **Esc** leaves all saves unchanged.
- Your chosen guildmate starts free with one party slot. Recruit the others with gold. Halla costs 1,800 gold if you choose someone else. Changing the party leader later leaves the starter’s identity intact.
- In **The Broken Oath**, your starter confronts the Necromancer, then Torren, Nyra, Corvin and Liora fight the Fallen Sovereign for one minute. The defeat and rescue are scripted. The fight doesn't cost gold or dungeon attempts. Select a hero with 1–4 or their portrait. Select them when their purple meter is full to use an ultimate. Space pauses the battle.
- During dialogue, click or press Space or Enter to reveal a line or advance. **Skip intro** or Esc takes you to Willowbrook. The Archmage appears at level 80. The Sovereign and Sage use the highest-tier sprite sheets in the supplied library.
- **My Home** in the village takes you to your cottage. Inside, press E or choose **Manage items** to deposit spare loot, retrieve it, sell for gold, or salvage for cores. When your backpack is full, you receive a warning and miss the new gear drop. Your gold, XP and core rewards are unaffected.
- **Improve house** costs 4,500 then 14,000 gold and raises backpack capacity from 8 to 12 to 16. **Expand chest** costs 2,500 then 8,000 gold and raises storage from 12 to 18 to 24. Equipped gear stays with the guildmate.
- **Continue** opens your current Journey. **New Game** starts another one without deleting previous progress.
- **Save Game** makes a manual checkpoint for the current Journey. Press **H** in the village to save through the Field Guide, or press **Esc** in the village to save on the title screen. Saving again replaces just that Journey’s manual checkpoint.
- In **Load Game**, select a Journey. Choose **Continue** for its latest autosave or **Restore copy** to open its checkpoint in a new Journey. Both return you to Willowbrook. Browser saves stay in the current browser profile. Clearing site data or ending a private browsing session can remove them.

## Achievements

Select **Achievements** in Willowbrook or the Guild Ledger. Press **B** to open and close the book. The left and right arrows change pages. Red badges count rewards waiting for collection. Open the [illustrated list](ACHIEVEMENTS.md) for all 18 goals and rewards.

Each reward can be claimed once per Journey. It remains available after changing gear or putting a hero in reserve. Earlier saves receive credit for verifiable milestones. Win in each dungeon and claim an expedition reward after this update to earn those two entries.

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

Both modes share a party HUD with a combined enemy health bar. **Auto On** makes your fighter approach enemies, use attacks and skills, and pick new targets after a kill or wave. Click a point or move with the keyboard to take control. **Auto Off** leaves the selected fighter under manual control. Teammates still fight. Click an enemy or hold Space to close the gap. Select **Pause** or press Esc to stop the fight and **Resume** to return.

## A route through Willowbrook

1. Press **M** and select **The Old Hearth**. Your leader walks to the house. Inside, press **E** or select Aldren. Listen to his greeting, ask who brought you there, then choose **Dance**. All eight resident homes and five roaming residents have voiced greetings. Questions and answers are text. To leave the home, choose **Village**, use the door or press Esc.
2. Open the map and select **Guild Hall**. Switch missions with the side arrows or use **Recruit Guildmates** to visit the roster. You can also select **Armory** directly in the village.
3. Choose **Armory → Collection**. The six tabs show your equipment and the five rarity previews. All eight guildmates have a weapon, headpiece, body armor, boots and accessory. You can browse gear for any guildmate. Selecting a recruited hero’s item opens the smith at its current rank. Previewing gear never spends currency.
4. Upgrade Halla’s armor three times. The purchases cost 375, 750 and 1,125 gold. In **Details**, head, body and feet should now all show green Uncommon icons and +3. The weapon and accessory ranks should be unchanged. Raising a weapon increases attack. A set raises health. Accessory mastery uses cores to increase skill damage or Liora’s healing.
5. On Journey, try **The North Road** at the Quest Board. The first victory awards 6,400 gold. In **Party** buy the second slot for 4,000 and recruit Garrick for 2,400. Use **Deploy** if he is in reserve. Select **Lead** or press 1–4 in the village to change who walks around.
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

At dungeon tier 10, aim for level 50 and +9 in XP, level 55 and +10 in Gold, and level 60 and +11 in Monster Core. A warning appears before entry when the average is low. The first tier retains its previous difficulty. Daily attempts are still spent on entry.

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
| Walk | WASD, arrows or click ground |
| Village map | M or Map |
| Visit a stop or talk | Click a building or resident, or press E nearby |
| During a conversation | 1 or 2 to ask, D to dance, Esc to leave |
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

Use **qa/Run-bots.cmd** to repeat the 24 Godot 4.7.2 test suites with isolated test characters. Run **node build-web.cjs** to export **game** into **web**. New equipment art is in **game/art/gear**.

| Suite | Coverage | Checks |
| --- | --- | --- |
| Village | 8 homes, 13 residents, 26 answers, 13 dances, 5 venues, 200 equipment images and 30 purchases | 19,381 |
| Interface | 147 screen states, hit areas, controls, equipment routing and dungeon entry | 26,328 |
| Starter story | Eight perspectives, speaker portraits, cue timing, rescue and legacy saves | 788 |
| Starter battles | Recruitment, saved leaders and 384 first quest and chapter battles | 467 |
| Prologue | 60-second fight and hero orders | 87 |
| Controls | Auto, Pause, countdown, defeat, scaling, 100 tower layouts and 80 room previews | 21,252 |
| Campaign | 8 chapters, replay rewards, 17 campaign battles and enemy assets across 50 tower floors | 7,202 |
| Combat | 225 simulated battles | 2,159 |
| Home | Save migration, item transfers, upgrades, capacity limits, selling and salvage | 2,715 |
| Equipment | Dungeon drops, five gear slots, old gear, save compatibility and stat changes | 388 |
| Title menu | 21 layouts, scene and track rotation, mute, manual checkpoints, eight Journeys and restore copies | 1,956 |
| Music | Looping, crossfades, dialogue volume, reloads and controls | 2,729 |
| Combat decisions | Five linked skills, cooldowns, evasions, tactics and starter viability across 312 fights | 586 |
| Story objectives | Mission conditions, Bell Keeper, guard limits, legendary choice and epilogues | 1,579 |
| Contracts | Board and desk, both waves, previews, first-clear and replay rewards, failure and saved progress | 145 |
| Equipment sets | Individual locks, old saves, swaps, protection and damage reduction | 544 |
| Guild and village | Timed expeditions, day limits, mill, training, trophy and council views | 1,219 |
| Journal | Actual encounters, counters, victories, dropped gear, page controls and persistence | 957 |
| Orders | Three party presets, tactics, slots, save migration and availability | 1,096 |
| Campaign balance | All 70 four-member rosters, 507 battles, level 100 without upgrades and recommended teams | 517 |
| High-level gear | 180 fights across the campaign, Bell Keeper, tower, daily dungeons and arena | 3,816 |
| Stat scaling | 1,323 deployments covering every hero, gear rank, equipment comparisons, swaps, old saves and synergies | 16,206 |
| Achievements | All 18 awards, actual battle starts, legacy saves, failed writes, duplicate claims and checkpoint copies | 616 |
| Achievement interface | 48 views, keyboard and mouse navigation, 18 distinct icons and 18 individual payouts | 2,515 |

All 24 suites passed **115,248 checks** in development. The progression test uses Auto and one fixed order per four-hero combination. At level 10 without upgrades, the 70 teams scored zero wins in each of Chapters VI, VII and VIII. At the suggested level and gear rank, Halla, Garrick, Kestrel and Liora won all 15 trials across IV–VIII. Five other teams without Liora each won all nine of their VI–VIII trials with level 45 and rank 9 gear.

Level 100 parties with all five equipment slots at +0 lost Chapter VIII in 70 of 70 roster trials. With four test lineups at levels 45 and 100, rank-zero parties won just 3 of 80 fights across ten challenges, including no victories in the 24 tier 10 dungeon runs. The same four teams at the recommended tier 10 levels and gear ranks won all 12 dungeon fights. All eight individual heroes at level 24 with +5 equipment had more attack and health than their own level 100 version with +0 gear.

Two fresh browser Journeys in Chrome covered the ledger, expeditions, roster, tactics, smith, Guildmate Details and tier 10 dungeon warning. Halla also cleared The North Road and earned 6,400 gold, 350 XP and a gear drop on each run. Simulated battles do not measure time spent grinding or human win rates.


In a separate Chrome Journey, Halla completed The North Road with 6,400 gold, claimed 150 from Roadwarden and remained at 6,550 after a second click. A full reload and Continue restored the claimed badge and 6,550 balance.
