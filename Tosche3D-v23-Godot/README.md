# Tosche 3D v23 (Godot)

A fresh start in Godot 4, built one slice at a time. Nothing from v21 is reused except
the character names and stats. Your v15–v21 projects and saves aren't touched.

## Slice 2: campaign stages (new in v23)

- The game opens on a **Campaign** screen listing the 5 stages from `data/stages.csv`.
- Stage 1 is open. Winning a stage opens the next one; cleared stages show a tick.
  You can replay any open stage as often as you like. There's no energy.
- Each stage's `enemies` column lists unit ids from `units.csv`, separated by spaces.
  The same enemy can appear more than once.
- After a battle: **Play again** or **Back to stages**.
- Progress is saved in Godot's user folder for this project
  (`~/Library/Application Support/Godot/app_userdata/Tosche 3D v23/progress.cfg`),
  so v22 and older saves aren't touched. Delete that file to start over.
  The tests use a separate throwaway save.
- With today's stats, stages 4 and 5 can't be won yet (0 of 50 simulated runs).
  That's expected until heroes can get stronger, or you can lower the enemy
  numbers in `units.csv`.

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
   `Tosche3D-v23-Godot/project.godot`, then **Import & Edit**.
2. Press **Cmd+B** (or the ▶ Play button, top right).

### Test it

Double-click `Run-Tests.command` (it expects Godot at `/Applications/Godot.app`), or run:

    /Applications/Godot.app/Contents/MacOS/Godot --headless --script res://tests/test_battle.gd

from this folder. It checks the rules, the stage table and saving, then plays two full
battles of stage 3 in the real scene (one automatic, one by pressing the buttons). It ends with `ALL CHECKS PASSED`.

### Edit the tables

Stats are in `data/units.csv`, `data/abilities.csv` and `data/stages.csv` (open in Numbers or any
text editor). `power` multiplies the user's attack; `cooldown` is how many of the
user's turns the Special is unavailable for. Every `ally` row in `units.csv`
joins every battle. `enemy` rows only appear when a stage lists them.
