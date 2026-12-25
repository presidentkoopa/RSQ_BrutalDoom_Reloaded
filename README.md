# RSQ Brutal Doom Reloaded

**Brutal Doom's guns, in your hands in VR.** Loud, bloody, and every one of them is loaded by hand. Two hands, real reloads, [QuestZDoom 17.3](https://github.com/emawind84/QuestZDoom).

![The whole set](pictures/hero.jpg)

![In the game, on the test rig](renders/hero.gif)

**[Download 3.0.6.17](https://github.com/presidentkoopa/RSQ_BrutalDoom_Reloaded/raw/main/pk3/1.2_BD22_VR-Reloaded_3.0.6.17.pk3)** and load it after `doom2.wad` and `brutal22test6.pk3`.

## The guns

<table>
<tr>
<td align="center" width="50%"><img src="pictures/chainsaw.jpg" alt="Chainsaw"><br><b>Chainsaw</b></td>
<td align="center" width="50%"><img src="pictures/axe.jpg" alt="Axe"><br><b>Axe</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/dragonslayer.jpg" alt="Dragonslayer"><br><b>Dragonslayer</b></td>
<td align="center" width="50%"><img src="pictures/pistol.jpg" alt="Pistol"><br><b>Pistol</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/silvergun.jpg" alt="Silvergun"><br><b>Silvergun</b></td>
<td align="center" width="50%"><img src="pictures/shotvolver.jpg" alt="Shotvolver"><br><b>Shotvolver</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/smg.jpg" alt="SMG"><br><b>SMG</b></td>
<td align="center" width="50%"><img src="pictures/shotgun.jpg" alt="Shotgun"><br><b>Shotgun</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/super_shotgun.jpg" alt="Super Shotgun"><br><b>Super Shotgun</b></td>
<td align="center" width="50%"><img src="pictures/assault_shotgun.jpg" alt="Assault Shotgun"><br><b>Assault Shotgun</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/rifle.jpg" alt="Rifle"><br><b>Rifle</b></td>
<td align="center" width="50%"><img src="pictures/ruger.jpg" alt="Ruger"><br><b>Ruger</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/machinegun.jpg" alt="Machinegun"><br><b>Machinegun</b></td>
<td align="center" width="50%"><img src="pictures/minigun.jpg" alt="Minigun"><br><b>Minigun</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/grenade_launcher.jpg" alt="Grenade Launcher"><br><b>Grenade Launcher</b></td>
<td align="center" width="50%"><img src="pictures/rocket_launcher.jpg" alt="Rocket Launcher"><br><b>Rocket Launcher</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/nuke_launcher.jpg" alt="Nuke Launcher"><br><b>Nuke Launcher</b></td>
<td align="center" width="50%"><img src="pictures/flamethrower.jpg" alt="Flamethrower"><br><b>Flamethrower</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/plasma_gun.jpg" alt="Plasma Gun"><br><b>Plasma Gun</b></td>
<td align="center" width="50%"><img src="pictures/railgun.jpg" alt="Railgun"><br><b>Railgun</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/unmaker.jpg" alt="Unmaker"><br><b>Unmaker</b></td>
<td align="center" width="50%"><img src="pictures/bfg_9000.jpg" alt="BFG 9000"><br><b>BFG 9000</b></td>
</tr>
<tr>
<td align="center" width="50%"><img src="pictures/bfg_10k.jpg" alt="BFG 10k"><br><b>BFG 10k</b></td>
<td align="center" width="50%"><img src="pictures/grenade.jpg" alt="Grenade"><br><b>Grenade</b></td>
</tr>
</table>

## The rest

- **Brutal Doom's own numbers.** Same damage, same rate of fire.
- **Load by hand**, or let the gun do it.
- **A gun in each hand.** Nineteen of them have a twin.
- **Live scopes** on the Ruger and the Railgun.
- **Throw the axe.** Point at a monster first and it homes.
- **Lock three rockets** on three monsters and let go.
- **LegenDoom inside.** Load LegenDoom and its monsters drop legendary guns.
- **True Bullets.** Rounds you can see fly.
- **Ballistics.** Stock, Low or Max.

---

## Technical details

The pictures are drawn from the pack's own models; the moving one is the game on the test rig. 3.0.6.17 is the newest version. Builds are checked on that rig, and nothing has been confirmed in a headset yet.

Use Doom 2, not Freedoom, and do not load `02_BD22_VoxelPack.pk3` or `LD_BD22VR_Patch.pk3` beside it. In the menus this set is called BD22 VR Weapons: every setting is under **Options > BD22 VR Weapons**.

<details>
<summary><a name="install"></a><b>Load order</b></summary>

Everything is in the [pk3/](pk3/) folder. Load, in this order:

```
doom2.wad  ->  brutal22test6.pk3  ->  1.2_BD22_VR-Reloaded_3.0.6.17.pk3
```

- **Doom 2, not Freedoom.** The voxel items name Doom 2's own sprites.
- **No voxel pack.** Since 2026-12-15 this pack carries the BD voxel pack's items itself, drawn as MD3 models made
  from its voxels (about a quarter of the triangles, the same look). Do not load `02_BD22_VoxelPack.pk3` with it.
- **LegenDoom 3.0** goes right after doom2. Nothing else is needed for it, and the old `LD_BD22VR_Patch.pk3` must not
  be loaded.
- **XMVE** (files 04 to 07) is the optional monster expansion, loaded after the weapons in number order.
- **The RSQ UBQ Series** (RSQ Melee, Tactical Rig, Gun Cards, Miniboss and the rest) ships on its own, from the
  [RSQ UBQ Series](https://github.com/presidentkoopa/RSQ_UBQSeries), not from this repo. Load its packs after the
  weapons. This pack finds each one by name and needs none of them
  (With the rest of the Series).
- **On REMA** (guns in the world, in RS Avatar's hands): add `03r_BD22_VR-Reloaded_3.0.6.17_REMA.pk3` right after the
  weapons, and RS Avatar last. REMA only. See [REMA.md](REMA.md).
- **Build it yourself:** `python build.py` zips `src/` into `BD22_VR-Reloaded_<VERSION>.pk3` (VERSION says 3.0.6.17;
  the models go in LZMA, about 40 MB).

</details>

<details>
<summary><a name="what-you-get"></a><a name="every-gun-reloads-by-hand"></a><b>How each gun reloads</b></summary>

**23 guns**, each the way that gun really loads. The old part slides out and falls. You take a fresh one from your
belt, bring it to the gun and push it home.

| How | Guns |
|---|---|
| **Magazine, and rack it if you ran dry** | Rifle, Pistol, SMG, MP40, Assault Shotgun, Ruger |
| **Cell or magazine, no rack** | Railgun, Plasma Gun |
| **One rocket, in from the side** | Rocket Launcher |
| **Drum, box, canister, skull** | MG42 (100), Machinegun (100), Minigun (200), Flamethrower (100), Unmaker (200), Devastator (50), Hellish launcher (6), Incendiary Launcher (6), Nuke Launcher (1) |
| **Break it open** | Super Shotgun, Grenade Launcher, Shotvolver, Silvergun |
| **Shells through the port, then pump** | Shotgun (8 + 1) |
| **The launcher under the barrel** | Rifle and Machinegun: unlatch, push the tube forward, load, pull it shut |

- **The bolt locks open** on the Rifle, Pistol, SMG and Assault Shotgun when you fire them dry. A short tug lets it go.
- **A round stays in the chamber,** so you only rack after running dry.
- **A dropped magazine loses nothing.** Its rounds are kept and come back when the new one seats.
- **Break-open guns shut with a flick of the wrist,** or push them shut with your other hand.
- **Revolvers take a speedloader or one round at a time.** Your choice.
- **Top off the shotgun whenever you like.** No button; just push shells in.
- **Brutal Doom never reloads its heavy guns.** Here nine of them have real magazines, cut out of each gun's own model.
- **Don't want it?** Turn **VR Reloading** off and every gun reloads as Brutal Doom made it.

</details>

<details>
<summary><a name="hands-on-every-gun"></a><b>Hands on every gun</b></summary>

- **28 grips,** one for every weapon: a finger on the trigger that squeezes when you fire, and a support hand on the
  forend, pump or foregrip.
- **25 reload holds** for the off hand, one for every magazine, shell, rocket, loader and skull you can pick up.
- **Shots leave the muzzle you see** and go down the barrel you see, on 26 guns.
- **18 skin tones,** from porcelain to a black glove.

</details>

<details>
<summary><a name="a-gun-in-each-hand"></a><b>A gun in each hand</b></summary>

- **19 guns have an off-hand twin:** Pistol, Silvergun, Shotvolver, SMG, MP40, Rifle, Ruger, Plasma Gun, Shotgun, Super
  Shotgun, Assault Shotgun, Railgun, Minigun, Machinegun, MG42, Rocket Launcher, Grenade Launcher, Flamethrower and the
  Axe. All are on; the Dual Wield page switches each one.
- **Pick a gun up and you already own its twin,** loaded. Brutal Doom's Dual key draws it.
- **Reload by pointing the gun at the floor and pulling its trigger,** or press Reload and both hands reload.
- **A Shotgun in each hand fires both on the same pull.** The off one used to pump instead.

</details>

<details>
<summary><a name="shooting"></a><a name="live-scopes"></a><b>Shooting and scopes</b></summary>

- **True Bullets** (on): every bullet is a real round that flies from the muzzle, with a tracer, and lands with Brutal
  Doom's own damage. Off is Brutal Doom's hitscan.
- **Ballistics** (Max): dust, sparks and chips that match the surface, impact sounds, ricochets, a muzzle flash that
  lights the room, and a gunshot echo that differs indoors and out.
- **Brass from the gun's own port,** as 3D casings.
- **Steady a gun with both hands and it shoots tighter** (Two-Hand Spread).
- **Every gun fires at Brutal Doom's own rate.** QuestZDoom lets a held trigger fire some guns too fast; this holds them.
- **The Rocket Launcher locks on:** hold alt fire, mark up to three monsters, let go, and three rockets home.
- **Slugs** for the Assault Shotgun and the Shotvolver; burst or full auto on the SMG.

The **Ruger** and the **Railgun** have a real 3x picture in the lens, and both are zeroed at 30 meters. Alt fire
turns the scope off and on, which saves the Quest a second view of the world.
The picture is 512 pixels across by default (Options: Scope Picture, Sharp; Standard is the old 256). With RSQ Laser
Sight loaded, its dot shows in the lens as a small point with no glow (its Laser in Scope row), not a red blob over the
target.

</details>

<details>
<summary><a name="grenades-blades-and-doors"></a><b>Grenades, blades and doors</b></summary>

- **The grenade:** pull the pin with your other hand, or with your teeth. Swing and let go to throw (2.2 m/s or
  more); let go slower and it cooks.
- **Shoot your own grenade out of the air.**
- **The axe:** swing to cut, hold and let go to throw (2.2 m/s or more; slower, it stays in your hand). Paint a
  monster first and the axe homes on it. You can carry ten.
- **The Dragonslayer** needs a real swing, and two hands double its damage.
- **The chainsaw** cuts whatever it touches while you hold the trigger.
- **Punches, pistol whips and butt strikes are RSQ Melee's:** load it and swing a fist or a gun. Without it this pack
  swings only the axe, the Dragonslayer and the chainsaw.
- **Lift doors by hand** with RSQ Melee loaded (the door lift is Melee's since 2026-12-12): take hold of a door and raise it. Past 40% it opens the rest of the way.

</details>

<details>
<summary><a name="legendoom-built-in"></a><b>LegenDoom</b></summary>

**Load LegenDoom 3.0 and legendary monsters drop legendary Brutal Doom VR guns.** No patch and no other mod. The pack
finds LegenDoom by itself and switches its LegenDoom mode on.

- **178 of LegenDoom's 180 effects** work on these guns. The two left out are Favoured and DualWield, which has no
  point when you already hold a gun in each hand.
- **22 guns over LegenDoom's nine slots** can be legendary: fists, chainsaw, pistols and the Silvergun, both shotguns,
  the Minigun and Rifle, the Rocket Launcher, the Plasma Gun and the BFG.
- **Every gun carries its own legendary,** and so does its off-hand twin: each hand fires with its own.
- **Seven effects are this pack's own:** Juggling, Conducting, Exposing, Harvesting, Deflecting, Dilating and Flipping.
- **It works with hand reloading:** ammo effects act on the magazine you loaded, and speed effects quicken the trigger,
  never your hands.
- **The drop looks like the gun,** in LegenDoom's rarity glow, with LegenDoom's own jingle and info screen.
- **With RSQ Miniboss loaded as well** (Champions is built into it), legendary guns come only from a miniboss
  fight, rarer ones from higher tiers, and its kiosk sells them.

</details>

<details>
<summary><a name="with-the-rest-of-the-series"></a><b>Works with</b></summary>

The Series is a game mode of its own, built with Brutal Doom in mind and not dependent on it. Each of these is found
by name, and the pack needs none of them.

- **RSQ Grenade:** with its "Replace Brutal Doom's Grenade" on, Brutal Doom's grenade stands down, and the launcher
  under the Rifle fires RSQ Grenade's kinds.
- **RSQ Distance Grab:** pull a thrown axe back to your hand.
- **RSQ SlowMo:** a thrown grenade can keep some speed in slow motion, so you can throw it and then shoot it.
- **RSQ Miniboss:** its kiosk sells this pack's legendary guns.
- **A saber, ShieldSaw, flare, flashlight or whip in the off hand:** the main gun reloads by the gesture.

</details>

<details>
<summary><a name="guns-you-wont-find"></a><b>Guns you will not find</b></summary>

Six guns are switched off, each with a stand-in wherever a map would place it: MP40 (SMG), MG42 (the Machinegun, or the
Minigun with **Machinegun For MG42** off), Devastator and Hellish Missile Launcher (Rocket Launcher), Flame Cannon
(Flamethrower), Incendiary Launcher (Grenade Launcher). Cheats still give the MP40 and the MG42 (**Cheat Extra Weapons**, on).
The other four need their own switch, which is off.

</details>

<details>
<summary><a name="options"></a><b>Every option</b></summary>

**Options → BD22 VR Weapons** (also in Brutal Doom's own menu). Every option is on this one page:
**Legendary Economy** at the top, then hands and skin tone, the HUD (Brutal Doom's status bar or the **VR Row**: each
hand's ammo on its side, the face between health and armor), and blocks for **Reloading** (VR Reloading, the Reload
Gesture, what grabs the ammo, where a magazine comes from), **Combat** (True Bullets and its two sliders, Ballistics,
throwing, Instant Switch), **Weapons**, **Bullets**, **Grenades** and **Casings**. Under it are
**Dual Wield**, **Voxels** and **Test and Debug** (fine-tuning sliders and the debug switches). With LegenDoom loaded
there is a **LEGENDOOM x BD22 VR** page too.

**Off until you turn them on:**

- **Silvergun For Pistol** and **Two Silverguns**
- **Devastator, Hellish, Flame Cannon, Incendiary**: lets cheats give those four
- **Slow Motion Only**
- On the LegenDoom page: **Legendary Name**, and **Champions Drop** under its Test and Debug

Everything else described on this page is on. The pack binds no keys.

</details>

<details>
<summary><a name="good-to-know"></a><b>Good to know</b></summary>

- **With a gun in your off hand the main gun does not reload by hand.** Point it down and pull the trigger (the Reload
  Gesture) or press Reload. The nine guns with a drum, box or canister top up from your pouch by themselves.
- **The under-barrel launcher only unlatches while you two-hand the gun,** and the latch is always the off trigger.
- **Scopes and Hand Skin Tone are single player only.**
- **The Voxels page's Casings row overrides Casing Models.**
- **Your fists punch when you swing them, with RSQ Melee loaded.** The trigger does not throw a canned punch in VR
  (No Trigger Punch).
- **With LegenDoom loaded,** Brutal Doom's own Dual Pistols weapon is put away. Hold a pistol in each hand instead.

</details>

<details>
<summary><a name="whats-new"></a><b>What changed, 2.0.5n to 3.0.5.3</b></summary>

- **One standard throw** (3.0.5.3). The axe and the grenade throw exactly as every RSQ mod throws: the same reading of
  your swing (a late pose no longer makes a throw too fast), 3 times the hand's speed less a little for the weight, at
  most 30 m/s, nothing under 2.2 m/s (the axe stays in your hand, the grenade cooks).
- **BurningZombie no longer crashes the game** (3.0.5.3): Brutal Doom's burning man (XMVE troopers burned to death) looped
  in zero tics and took the engine down.
- **Legendary rolls fit the gun** (3.0.5.2). Quartermaster no longer rolls (it does nothing in single player), Energetic
  rolls on the BFG 9000 only, and the projectile effects that did nothing on rails never roll on the RailGun. Drops and
  the Boss kiosk follow the same rule.
- **Legendaries scale with the color** (3.0.5.1). A gun that carries a legendary hits harder as the World Tier's
  color rises (RSQ Monsters), so one found early stays worth carrying: at Red a Common +27%, an Epic +54%. Plain guns
  get nothing extra. On by default; LegenDoom x BD22 VR options, Scaling.
- **Legendary guns, one per gun** (3.0.5.0). Every gun carries its own LegenDoom legendary. A Boss kiosk offers three
  different guns you carry and upgrades the one you buy. All 180 effects checked on BD22 VR's guns, 48 fixed or retooled
  for VR, and two new ones: Harvesting and Flipping (toss a coin with your off hand, shoot it to ricochet).
- **Your settings survive loading a save** (3.0.5.0).
- **Your brass is right again with RSQ Optimization loaded** (3.0.4.5). Optimization swaps Brutal Doom's casings for its
  own copies, and those were not recognized: no ejection port, no real 3D casing, no real size. They are now.
- **Enemy brass stays with the enemy** (3.0.4.4). A zombie's spent casings were treated as yours: they flew out of your
  gun's ejection port and clinked at your hand every time an enemy fired. They now fall where the enemy drops them.
- **True Bullets are back to how they were before any speed-up** (3.0.4.3). Every dot, puff and spark is an ordinary
  actor again, as on 11-26. With True Bullets on, Brutal Doom's own little `DecorativeTracer` no longer flies beside
  each round, so you see one bullet per shot, not two.
- **Two new sliders under True Bullets:** **Bullet Dot Spacing** (12 to 48) and **Bullet Dot Limit** (100 to 600).
  The defaults (12 and 600) draw exactly what came before. Spacing 48 draws about a third of the dots.
- **The Reload Gesture works** (3.0.4.2). Point the gun down and pull the trigger, and it reloads. Before this, its
  gate was never made, so the gun just fired.
- **You no longer shoot yourself** pointing down. A True Bullet now never hits the player who fired it.
- **The Flamethrower in the off hand,** and a gun in each hand no longer stops nine guns reloading. When the hand
  reload stands down, the Minigun, Flamethrower, MG42, Machinegun, Unmaker, Devastator and the Incendiary, Nuke and
  Hellish launchers top up from your pouch at their own reload sounds.
- **Instant Switch for both hands.** Drawing a gun in the off hand no longer drops the main gun.
- **Legendary Economy** (on), at the top of the options. On: gold, Boss kiosks and legendary guns only from a
  Boss fight (with RSQ Miniboss). Off: LegenDoom's own drops.
- **The map-start stall is gone.** The first tic of a map took 0.5 to 1 second (the hand skin tones). It takes about
  60 ms now.
- **Still open:** the off-hand Rifle lets one round out on the tic it reloads (it does no damage).

Everything since is in the [changelog](CHANGELOG.md).

</details>

<details>
<summary><a name="under-the-hood"></a><b>Under the hood</b></summary>

No engine changes: all of it is script on stock QuestZDoom 17.3, about **40,900 lines of ZScript in 114 files**
under `src/zscript/`, each family with its own prefix so nothing collides with Brutal Doom or the Series.

| Family | Lines | What it does |
|---|---|---|
| `rsq/` | 12,128 in 44 files | The hands (`hands.zs`, the biggest at 1,435), dual wield (`dual.zs`, `dualtable.zs`), True Bullets (`playerrounds.zs`, `shotfx.zs`, the Dakka dots ported to ZScript), Ballistics, the muzzle and Two-Hand Spread, the Reload Gesture and its gate (`flick.zs`), live scopes, rocket lock-on, casings, skin tones, Instant Switch |
| `rsr/` | 8,188 in 9 files | Reloading by hand: magazines and the off hand (`vreload.zs`), break-open guns (`rsr_break.zs`), the pump and its shell port (`rsr_pump.zs`), the under-barrel launcher (`rsr_m203.zs`), revolvers, and the capture zones that guide a magazine home (`rsr_assist.zs`) |
| `rsvr/` | 4,274 in 7 files | Melee (`melee.zs`: the axe, the Dragonslayer, the chainsaw; punches and pistol whips are RSQ Melee's), the axe pool (carry ten, throw from either hand) |
| `rsld/` | 15,357 in 51 files | LegenDoom mode: 178 effects on Brutal Doom's guns, one file per group, the drops, the re-rolls and the Boss kiosk |
| `rsg/`, `nosniper/` | 912 in 2 files | The grenade (pins, teeth, cooking, shooting it out of the air) and the stand-ins for the six switched-off guns |

The rest of the repo:

- **`pk3/`**: the release: this pack and
  **XMVE**, the optional monster expansion (files 04 to 07).
- **`ldl_patch/`**: how the LegenDoom mode was built and proven, effect by effect, with every rig log in
  `ldl_patch/evidence/` (indexed in its `EVIDENCE.md`).
- **`tools/fitter/`**: the FBX hand fitter that can rebuild every hand in the pack. It moved here from RS_ModelSwapper
  when that repo was retired; `python3 tools/fitter/handfit/port/rebake.py check` proves the shipped hands match.
- **`pictures/`**: the pictures on this page.

</details>

<a name="changelog"></a>

[What each version changed](CHANGELOG.md)

<a name="credits"></a>

## Credits

**BD22 VR Weapons Q**: project conceptualized, directed and coordinated by **PresidentKoopa** (Radiant Silvergun). All coding done by agentic **Claude** (Anthropic), working under his direction.

Weapon models: **br_vr** by ajantaju (Brutal Doom VR Weapons, BD v21), made from:
- Grenade by Gomuz; MP40 by Krystian; Shotgun by serg-654; Beretta M9 by damkung13
- Axe by martn00; M4A1 by seandxyz; Minigun by overlordchaos; DBS-2 by ironcladmax501
- SemiAuto Shotgun by Derak Derantick; Grenade Launcher 2 by watercat; RPS-6 by David Short
- KRISS Vector by Bandit; Chainsaw by 3DHaupt; M16A3/M203 by rubenve; M249 by Buce
- M79 by omgitstallin; Rorsch Mk-1 by CrazyRusEnginer; M13-Gaus (plasma) by DigitalTales
- RD-100 (BFGs) by Cameron Chung Art; Flamethrower (TF2) by arminalcapon
- Mancubus flame cannon by Arthur Manhaes; Dragonslayer by Jakob Pihl; MG42 by TastyTony
- Taurus Judge by Tori-nyan; Boot by Nicolas.KoiSculpt; Fingerless Glove by 3DMaesen
- Revenant missile launcher and Reaper by id Software (Doom 2016)

(All from Sketchfab; textures edited.)

- VR hands: Ermac (Force Unleashed / Rusted Legacy, MIT). The 2.0 hands were fitted starting
  from his 1.92 holds.
- Brutal Doom: Sergeant Mark IV
- Minigun magazine (2.0.5e): Brutal Doom's voxel ammo box (BD_VoxelPack, `Voxels/Ammo/AMMOA.kvx`), made into an MD3
  by the RSQ UBQ Series (WoS_Reloaded `tools/ammobox_md3.py`), placed as GNRC Reloaded places it
- Sniper rifle pickup voxel (2026-12-14): Brutal Doom 22's own pickup sprite (WM14B0) extruded into a KVX by this pack
  (`tools/voxpickups/gen_sprite_kvx.py`, the series' `kvx.py`), as BD_VoxelPack has none for it
- QuestZDoom: Team Beef
- Shot tracers, impact sparks and their sprites (DPUF, shipped as RSDP): **Dakka** by ijon
  (https://github.com/0dot0repeating/dakka, WTFPL), ported to ZScript
- Player Ballistics (Bullet mode): ported from PresidentKoopa's RS_Ballistics `enemyfire.zs`
