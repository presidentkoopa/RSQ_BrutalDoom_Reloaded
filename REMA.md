# BD22 VR Reloaded on REMA

[&larr; back to the README](README.md)

On QuestZDoom the guns are drawn on the HUD's sprite layer. On **REMA** (UZDXREMA) they are drawn **in the world, in
RS Avatar's hands**: a wall hides a gun you push into it, a mirror shows it, and in netplay the other player sees what
you hold. Nothing in the release pk3 changes for that. Three things do it:

| What | Where it comes from |
|---|---|
| **The gun in the world, at the hand** | REMA itself: `vr_weapons_world 1` (on by default) |
| **The hand on each gun** (finger poses, read back from this pack's FBX bakes) and **the gun's size in that hand** | RS Avatar: its `VRHANDPOSE`, `VRHANDS` and `VRGUNFIT` lumps |
| **Shots, casings, scopes, the flamethrower's tip and hand reloads following the drawn gun** | this repo: `pk3/03r_BD22_VR-Reloaded_<version>_REMA.pk3` |

## Load order

```
doom2.wad  ->  brutal22test6.pk3  ->  02_BD22_VoxelPack.pk3  ->  1.2_BD22_VR-Reloaded_3.0.6.17.pk3
           ->  03r_BD22_VR-Reloaded_3.0.6.17_REMA.pk3  ->  (XMVE 04-07, optional)  ->  RS_Avatar.pk3
```

With these settings (once; they are saved): `+vr_weapons_world 1 +vr_avatar_ownbody 1 +vr_body 2 +rsq_hands 0`.
`rsq_hands 0` turns this pack's own drawn hands off, so the avatar's hands are the only ones.

**The 03r file is REMA only.** It uses the engine's `VRGunFit`, which QuestZDoom does not have. It holds 8 scripts and
nothing else; loaded right after the release pk3, they replace the same files in it.

## Making it for a new release

```
python tools/rema/make_rema_compat.py pk3/03_BD22_VR-Reloaded_<v>.pk3 pk3/03r_BD22_VR-Reloaded_<v>_REMA.pk3
```

Every edit must match exactly once, or it refuses and writes nothing: then a script it edits has changed and the edit
needs a look. The edits are the ones the owner approved in his headset on 2026-11-13 (with 2.0.4v), from UZDXREMA
`tools/claude_bridge/scripts/rsq_rema_tables.py`.

## 3.0.6.17 (2026-12-22)

- All 8 scripts patched from the 3.0.6.17 release pk3; every edit matched once.

## 3.0.6.16 (2026-12-19)

- All 8 scripts patched from the 3.0.6.16 release pk3; every edit matched once (none of them changed).

## 3.0.6.15 (2026-12-19)

- All 8 scripts patched from the 3.0.6.15 release pk3; every edit matched once (none of them changed).

## 3.0.6.14 (2026-12-19)

- All 8 scripts patched from the 3.0.6.14 release pk3; every edit matched once (none of them changed).

## 3.0.6.13 (2026-12-19)

- All 8 scripts patched from the 3.0.6.13 release pk3; every edit matched once (none of them changed).

## 3.0.6.12 (2026-12-19)

- All 8 scripts patched from the 3.0.6.12 release pk3; every edit matched once (none of them changed).

## 3.0.6.11 (2026-12-19)

- All 8 scripts patched from the 3.0.6.11 release pk3; every edit matched once (none of them changed).

## 3.0.6.10 (2026-12-19)

- All 8 scripts patched from the 3.0.6.10 release pk3; every edit matched once (none of them changed: this release
  replaces six pickup voxels).

## 3.0.6.9 (2026-12-19)

- All 8 scripts patched from the 3.0.6.9 release pk3; every edit matched once (none of them changed: this release
  replaces the jerrycan's voxel).

## 3.0.6.8 (2026-12-19)

- All 8 scripts patched from the 3.0.6.8 release pk3; every edit matched once (none of them changed: this release adds
  the axe-in-wall voxel).

## 3.0.6.7 (2026-12-19)

- All 8 scripts patched from the 3.0.6.7 release pk3; every edit matched once (none of them changed: this release adds
  six pickup voxels).

## 3.0.6.6 (2026-12-19)

- All 8 scripts patched from the 3.0.6.6 release pk3; every edit matched once (none of them changed: this release fixes
  the kiosk's own-effects roll and the Machinegun's legendary record).

## 3.0.6.5 (2026-12-19)

- All 8 scripts patched from the 3.0.6.5 release pk3; every edit matched once (none of them changed: this release adds the
  off-hand laser rods of the five new dual guns).

## 3.0.6.4 (2026-12-19)

- All 8 scripts patched from the 3.0.6.4 release pk3; every edit matched once (none of them changed: this release adds
  off-hand copies, the flamethrower's pickup fuel and the Incendiary switch).

## 3.0.6.3 (2026-12-19)

- All 8 scripts patched from the 3.0.6.3 release pk3; every edit matched once (none of them changed: this release fixes
  the wall impacts in `ballistics.zs`, which REMA does not patch).

## 3.0.6.2 (2026-12-19)

- All 8 scripts patched from the 3.0.6.2 release pk3; every edit matched once (none of them changed: this release is the
  legendary split, zscript/rsld only).

## 3.0.6.1 (2026-12-15)

- All 8 scripts patched from the 3.0.6.1 release pk3; every edit matched once.

## 3.0.5.3 (2026-12-07)

- All 8 scripts patched; every edit matched once.
- **Rig** (UZDXREMA main a980141b, Linux, Monado, Freedoom 2): the load order above with RS_Avatar_test_1205a loads,
  compiles and plays MAP01; `RSQ_RemaFit` is present (the 03r scripts are the ones in use); RS Avatar reads its fingers,
  3195 pose lines and its hand fit. Not yet seen in the owner's headset.
- **Hand poses:** all 30 right-hand gun models in 3.0.5.3 have their pose in RS Avatar. The 6 left-hand support models
  (`fbx_b1_L`, the chainsaw's and the Dragonslayer's support hands, the FlameCannon's, the Minigun's barrel, `fbx_s192_L`)
  have none, as in 2.0.4v.
- **Gun fit:** every gun has its grip socket in RS Avatar's `VRGUNFIT` except **DualPistols, DualRifles,
  DualPlasmaRifles, FlameCannon and HandGrenades**. Their table points (shots, casings) stay at this pack's own size,
  a few cm off the drawn gun. (MiniGun is covered: class names ignore case.)
- **Still on the sprite layer:** REMA puts every gun *model* in the world. A layer with no model, such as a flat
  muzzle-flash sprite or a HUD overlay, stays on its owner's HUD (UZDXREMA `hw_weapon.cpp`, `[WORLDPSPR]`).
- The voxel pack prints 4 "No sprites specified for voxel" lines on REMA (sprites that Freedoom/this load order does
  not have). Harmless: those 4 voxels are skipped.
