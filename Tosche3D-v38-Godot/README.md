# Tosche 3D v38 (Godot)

A fresh start in Godot 4, built one slice at a time. Nothing from v21 is reused except
the character names and stats. Your v15–v21 projects and saves aren't touched.

## About the Codex features (v25–v38)

- These are Codex's SWGOH Offline features (Pandalexander87/SWGOHOFFLINE), rebuilt
  in Godot one per version, with Codex's data turned into CSV tables.
- Alex chose to pay all of Codex's rewards (credits, gear, shards, sim tickets) as
  hero XP, at the rates in `data/reward_values.csv`.
- **Shard exchange was skipped**: with every reward paid as XP, there are no shards
  and no locked heroes to buy shards for.

## Slice 17: guild (new in v38, from Codex's SWGOH Offline)

- **Guild** button on the Campaign screen. Codex's 12 members
  (`data/guild_members.csv`) each contribute once per local day; after a gap only
  the last 7 days count, so catching up equals visiting daily. The numbers match
  Codex's version exactly.
- The total sets the guild level (`data/guild_levels.csv`, 5 levels), and the level
  sets the weekly reward. Once each Monday-to-Sunday week, opening the Guild sends
  that reward to your **Inbox**, paid as hero XP when claimed.
- Codex also let you donate credits. There are no credits in this game (all rewards
  are XP), so donating is left out.

## Slice 16: season track

- **Season** button on the Campaign screen. Seasons last 28 days from 13 Dec 2026
  (`data/season_settings.csv`). Winning campaign stages earns season XP, the same
  amount as the hero XP from the win.
- 30 tiers (`data/season_track.csv`, from Codex's `season-track.json`), each claimable
  once per season in any order, paid as hero XP. A new season starts XP and claims afresh.

## Slice 15: camp

- **Camp** button on the Campaign screen. Camp gathers credits and gear every hour,
  for up to 12 hours between visits, and **Collect** pays them as hero XP.
- The hourly rate rises with Normal stages cleared (`data/camp.csv`, from Codex's
  `camp.json`): 10 credits + 1 gear an hour at the start, up to 60 + 6 after 5 clears.
  That's 20 to 120 XP an hour. The cap is in `data/camp_settings.csv`.
- The clock starts the first time you open Camp. If the computer's clock goes
  backwards, camp restarts its clock instead of paying.

## Slice 14: reward inbox

- **Inbox** button on the Campaign screen: rewards waiting to be claimed, newest
  first, with **Claim** and **Claim all**. Claimed rewards are paid as hero XP.
- Rules from Codex: each delivery id arrives only once (even after it's claimed),
  items expire after 30 days and the newest 100 are kept (`data/inbox_settings.csv`).
- The inbox is saved with your progress, and the Save Doctor checks it.
- Like Codex's, it's a place for other features to send rewards. The guild's weekly
  reward (v38) arrives here.

## Slice 13: seeded random

- `scripts/seeded_random.gd`: the same seeded generator as Codex's
  `js/seeded-random.js`, giving identical numbers (the tests compare against
  values from Codex's version). `seed_from([stage, day])` makes a seed;
  `next()`, `int_between()`, `pick()` and `shuffle()` use it.
- Like Codex's, it's groundwork: nothing in the game uses it yet, it reads no
  clock and it writes nothing to the save.

## Slice 12: save doctor

- **Save Doctor** button on the Campaign screen: checks your save file without
  changing it, and lists anything wrong (errors), odd (info) and the file size.
- It looks at what the Godot save holds: stages cleared, mode, wins, each mode's
  progress, hero XP, trial states, palette choices and history rows. Negative or
  non-whole counts, unknown modes, heroes, trials or palettes are all reported.

## Slice 11: UI text table

- The Campaign screen, battle screen and reward messages now take their text
  from `data/strings.csv` (key, text), like Codex's `data/strings.en.json`.
  Edit the text there; `{name}`-style placeholders are filled in by the game.
- A missing key shows the key itself, and unknown placeholders stay visible, so
  gaps are easy to spot. The tests check every key the scripts use is in the table.
- Codex's table was written for its web screens; its keys are reused where the
  Godot screens show the same thing (for example `battle.turn`, `battle.cooldown`).
- The menu screens added in v26–v31 (trials, bestiary, atlas, palettes, history)
  still have their text in their scripts.

## Slice 10: progress history

- Every save also records today's totals; one row per local day, newest 90 kept.
- **History** button on the Campaign screen: a bar chart of the last 30 days for
  stages cleared, wins, heroes, total hero levels or total hero XP, and the last 7 rows.
- Codex tracked unlocked characters, total ranks and credits; here those are
  heroes, total levels and total XP. A **wins** counter (all battle wins) is new
  because the history needs it.

## Slice 9: colour palettes

- **Palettes** button on the Campaign screen: Codex's 3 colour pairs per hero
  (`data/palettes.csv`). The first is free; the others open at hero level 5 and 10
  (Codex used ranks 5 and 10).
- Heroes are drawn in the chosen primary colour, with a band in the accent colour.
  Colours only: no effect on battles. The choice is saved.
- If a chosen palette is locked again (for example a reset save), the free one is used.

## Slice 8: world atlas

- **Atlas** button on the Campaign screen: Codex's 6 regions and 12 lore entries
  (`data/atlas_regions.csv`, `data/atlas_lore.csv`, from Codex's `data/atlas.json`).
- They're revealed by how many Normal stages you've cleared: 2 regions on each of
  the first 3 clears, and all lore by the 5th. Replaying reveals nothing new.
- The victory panel announces anything newly revealed.

## Slice 7: enemy bestiary

- **Bestiary** button on the Campaign screen: Codex's 16 enemies in 4 families
  (Kiln Brood, Tideglass Reef, Copper Choir, Drift Orchard), one tab per family,
  with role, description, passive and stat multipliers.
- Data is `data/bestiary.csv` (from Codex's `data/enemies.json`). As in Codex,
  it only describes enemies: it doesn't change battles or saves.
- The table is checked when the screen opens (Codex's rules: every text field
  filled, unique ids, multipliers 0.5–3, at least 3 enemies per family). Problems
  are listed on screen instead of the tabs.
- `Run-Tests.command` now also warns if any script error stopped checks from running.

## Slice 6: battle log

- The battle records events (turns, hits, knock-outs, victory, defeat), and
  `scripts/battle_log.gd` turns them into text, as Codex's `js/battle-log.js` did.
- The last 5 lines show in the top-left of the battle screen.
- The result panel shows how much damage each hero dealt, from the log.
- The formatter also handles heals, buffs and critical hits, as Codex's did,
  though the Godot battles don't have those yet.

## Slice 5: hero trials

- **Hero Trials** button on the Campaign screen. Each hero has Codex's solo trial
  (`data/trials.csv`) with 3 tiers that open at hero level 3, 8 and 15
  (Codex used ranks 3, 8 and 15).
- Fight an open tier with that hero alone. Retries are free. Each tier's reward
  can be claimed once, with the **Claim** button.
- Codex's rewards (credits, gear, sim tickets) are paid as XP to every hero,
  at the rates in `data/reward_values.csv` (credits 1, gear 10, shards 20,
  sim tickets 50 XP each). The trial enemies are new rows in `units.csv`.
- Codex also had trials for Rift Saboteur, Rift Engineer and Citadel Champion;
  they're left out because those heroes aren't in the Godot game.
- Simulated: every tier can be won at its opening level, except Field Medic
  tier 2, which needs about level 11.

## Slice 4: difficulty modes

- Three modes from Codex's `data/difficulty.json`, now `data/difficulty.csv`:
  **Normal**, **Hard** and **Nightmare**. Pick one with the buttons on the Campaign screen.
- Hard opens once all 5 stages are cleared on Normal; Nightmare once all 5 are cleared on Hard.
  Each mode has its own stage progress, starting from stage 1.
- Each mode multiplies enemy health, attack, speed and protection
  (Hard 1.25x / 1.25x / 1.1x / 1.25x, Nightmare 1.5x / 1.5x / 1.2x / 1.5x)
  and multiplies the stage's XP (Hard 1.5x, Nightmare 2x). Heroes are unchanged.
- The mode you picked and each mode's progress are saved.
- To make every mode winnable, `levels.csv` now goes to **level 15** (+250%).
  In simulated runs, Hard stage 5 is won from about level 12 and Nightmare stage 5
  from about level 14.

## Slice 3: heroes level up

- Winning a stage gives **every hero** the XP in the stage's `xp` column
  (20, 30, 45, 60, 80). Replaying a stage gives XP again. There's no energy.
- `data/levels.csv` sets how much total XP each level needs and its `stat_bonus`:
  the percent added to a hero's health, protection and attack (not speed).
  Levels go from 1 to 15 (+250%) since v25; v24 stopped at 10 (+100%).
- The Campaign screen shows each hero's level and the XP to the next one. The
  battle shows "Lv N" over each hero, and the victory panel lists level-ups.
- Hero XP is saved with your stage progress (this version's own save file).
- In simulated battles, stage 4 is won from level 5 (about 5 replays of stage 3), and
  stage 5 from about level 9 (about 10 more wins of stage 4).

## Slice 2: campaign stages

- The game opens on a **Campaign** screen listing the 5 stages from `data/stages.csv`.
- Stage 1 is open. Winning a stage opens the next one; cleared stages show a tick.
  You can replay any open stage as often as you like. There's no energy.
- Each stage's `enemies` column lists unit ids from `units.csv`, separated by spaces.
  The same enemy can appear more than once.
- After a battle: **Play again** or **Back to stages**.
- Progress is saved in Godot's user folder for this project
  (`~/Library/Application Support/Godot/app_userdata/Tosche 3D v38/progress.cfg`),
  so older versions' saves aren't touched. Delete that file to start over.
  The tests use a separate throwaway save.

## Slice 1: one 3D battle

Three heroes (Frontier Scout, Iron Warden, Field Medic) fight three enemies (Captain,
Guard, Drone) in a grey-box 3D arena.

- **Turn meter:** every unit's meter fills by its speed; whoever reaches 100% acts.
  Faster units get more turns. The meter shows over each unit.
- **Abilities:** every unit has a Basic Attack and one Special. A Special goes on
  cooldown after use; the button shows "ready in N" until it's back.
- **Protection** soaks damage before health.
- **Your turn:** the yellow ring shows who's acting. Click an enemy box to pick the
  target (red ring), then press an ability button.
- **Enemy turn:** enemies use their Special when it's ready and hit your weakest hero.
- Victory or Defeat ends the battle, with a **Play again** button. No energy, no limits.

### Play it on the Mac

1. Open Godot. In the Project Manager choose **Import**, pick
   `Tosche3D-v38-Godot/project.godot`, then **Import & Edit**.
2. Press **Cmd+B** (or the ▶ Play button, top right).

### Test it

Double-click `Run-Tests.command` (it expects Godot at `/Applications/Godot.app`), or run:

    /Applications/Godot.app/Contents/MacOS/Godot --headless --script res://tests/test_battle.gd

from this folder. It checks the rules, the stage, level and difficulty tables, XP and saving, then plays two full
battles of stage 3 in the real scene (one automatic, one by pressing the buttons). It ends with `ALL CHECKS PASSED`.

### Edit the tables

Stats are in `data/units.csv`, `data/abilities.csv`, `data/stages.csv`, `data/levels.csv` and `data/difficulty.csv` (open in Numbers or any
text editor). `power` multiplies the user's attack; `cooldown` is how many of the
user's turns the Special is unavailable for. Every `ally` row in `units.csv`
joins every battle. `enemy` rows only appear when a stage lists them.
