# Tosche 3D v22 (Godot)

A fresh start in Godot 4, built one slice at a time. Nothing from v21 is reused except
the character names and stats. Your v15–v21 projects and saves aren't touched.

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
   `Tosche3D-v22-Godot/project.godot`, then **Import & Edit**.
2. Press **Cmd+B** (or the ▶ Play button, top right).

### Test it

Double-click `Run-Tests.command` (it expects Godot at `/Applications/Godot.app`), or run:

    /Applications/Godot.app/Contents/MacOS/Godot --headless --script res://tests/test_battle.gd

from this folder. It checks the rules, then plays two full battles in the real scene
(one automatic, one by pressing the buttons). It ends with `ALL CHECKS PASSED`.

### Edit the tables

Stats are in `data/units.csv` and `data/abilities.csv` (open in Numbers or any
text editor). `power` multiplies the user's attack; `cooldown` is how many of the
user's turns the Special is unavailable for. Add a row to `units.csv` with
`team` set to `ally` or `enemy` and it joins the battle.
