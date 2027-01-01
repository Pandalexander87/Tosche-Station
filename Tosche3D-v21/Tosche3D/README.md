# Tosche 3D v16 · Iron Blockade

Native Mac source checkpoint, 4 December 2026. Based on Tosche3D-Mac-v15.zip. The existing combat engine and native profile location carry forward. This package includes the editable source, the Warden mesh, a studio render and a Mac build launcher. A compiled v16 executable and a Mac gameplay capture are pending.

## Play on Mac

With Apple's Swift command-line tools installed, open **Build-and-Play.command**. It builds a fresh Tosche.app in a unique folder under builds, signs it locally, runs its native self-check and opens it. The previous app stays available. Both versions use Application Support/Tosche3D/scout.json. To test without launching or touching the player profile, run `./Build-and-Play.command --check`. To build, check, capture the four-unit scene and open the game, run `./Build-and-Play.command --render`.

1. In Training Outpost, use **1** for Blaster or **2** for Expose. A win earns one Iron Warden shard.
2. At five shards, choose **Recruit Iron Warden** between encounters. The existing profile rules spend the shards once. The Warden joins the Scout. Use the roster button between battles to bench or re-add it.
3. The first training win opens **Iron Blockade** in the encounter menu. Choose the encounter between battles and use **Fight again** or **R**. In Iron Blockade the enemy selector chooses Sentinel or Drone. On the Warden's turn, **Guard self** draws enemy attacks and reduces incoming damage under the existing combat rules.

## Development handoff

The native client now shows a separate model for each supported combatant, identifies the active ally, tracks living targets and displays rewards from the selected stage. The Warden carries a tower shield and an arm-mounted pulse driver. Resources/iron-warden.json contains the triangulated model consumed by SceneKit. Art/warden.py regenerates the model and the studio render in Blender. Resources/combat.js is byte-identical to v15. Resources/arena.js connects that engine to the Mac controls. Existing saved roster slots outside the current scene's supported characters survive play and reload. Explicit roster changes select the new lineup.

**Verified here** with Node against the same JavaScript files used by the app. Five Scout victories earned the unlock, recruit cost was paid once, the roster survived a save round trip, Guard drew fire, selecting the second enemy hit that target, both enemies fell and the correct blockade rewards were issued. Benching the Warden restored solo play. A legacy roster containing an unsupported character survived a battle. Mesh checks covered 5,864 triangles, material groups, indices, finite coordinates and ground alignment. The Blender studio render was visually inspected. Run `node Checks/check.js` to repeat the portable checks.

**Next Mac session.** Run the render path and inspect the four-unit native camera framing, enemy selector, keyboard shortcuts and a real profile reload through the app. The native self-check uses an in-memory test profile. Preserve a verified Mac build and in-game capture after this passes. The current Linux worker has no macOS SDK, SceneKit runtime, Xcode or Mac display.

**Run telemetry.** Actual model selection unavailable. Actual reasoning level unavailable. Input tokens unavailable. Output tokens unavailable. Weekly balance before and after unavailable. Weekly reset unavailable. Short-window balance before and after unavailable. Short-window reset unavailable. No separately billed API calls. Local verification on 4 December 2026, approximately 8:50–8:55 am Melbourne time.

## v17 checkpoint — 5 December 2026
Derived from v16 Library archive libfile_00610ca3986881919074612c14e907aa. Native gear/credit HUD and Scout/Warden rank upgrade buttons use existing engine costs, reject mid-battle upgrades, and persist successful purchases. Portable progression test checks earned costs, recruitment, reload and actual attack increase. `node Checks/check.js`, Swift frontend parsing and shell syntax checks passed on Linux. Mac compilation and visual playtest remain pending. Next: expose component requirements and add retreat/retry controls, then extend supported roster. No energy gates introduced.

## v18 checkpoint — 5 December 2026
Derived from the mounted v17 source archive. Native progression HUD exposes engine-derived gear, credit, component and alloy requirements and balances; max rank is explicit. Vertical progression layout chosen to limit horizontal crowding. Added portable requirements regression (rank 5/15, insufficient materials, exact deductions, rank cap). Node checks, Swift syntax parse and shell syntax passed on Linux; no Mac compilation or visual verification. Next increment: retreat/retry controls. Existing combat rules and saves unchanged.

## v19 checkpoint — 6 December 2026
Derived from mounted v18 (Library libfile_b59096ae4040819191d37a45dbec196a). Native Retreat button invokes the existing engine retreat transition; it is available only during active combat and disabled during animation. Retreat displays its own result, unlocks encounter selection and Fight again, preserves attempts and grants no rewards. Portable regression exercises 25 retreats with save/reload, unchanged resources, terminal action rejection and a subsequent earned victory. Node suite, Swift frontend syntax and shell syntax passed. Mac compilation and visual playtest pending. Next scoped increment: expose the next supported encounter with appropriate native models, or verify the current native arena on Mac. No changes to combat.js or save schema.

## v20 checkpoint — 7 December 2026
Derived from mounted v19 (Library libfile_c30b06fc29e08191bcf3e66ee0562aab). Relay Station is selectable after Iron Blockade victory, with three enemy slots, target selection and a five-unit formation. Existing drone geometry is reused as placeholder variants; camera framing and model differentiation need Mac visual acceptance. Portable regression uses a high-rank fixture, earns the blockade unlock, targets enemy three, wins Relay twice and verifies exact rewards and reload. Existing engine and save schema unchanged. Next: Mac visual verification or distinct enemy models. Native self-check retains four-unit capture and checks third enemy is hidden. No Mac SDK here.

## v21 checkpoint — 8 December 2026
Derived from mounted v20 (Library libfile_ea38a0457df88191a960e2735380859c). One scoped increment: original procedural Relay Captain command-drone geometry, selected only for the Captain in enemy slot e0. Existing drone restored when switching stages; target mapping and ring remain shared. Added native self-check assertions for five-unit Captain formation and switching back to Blockade. Node regression suite and Swift syntax parsing passed on Linux; native assertions, compilation and visual acceptance are pending macOS. No combat or save changes. Next: Mac visual check or distinct Guard model. Usage telemetry unavailable.
