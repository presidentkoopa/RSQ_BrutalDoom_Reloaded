# Voxel CubeKit: what making BD22 VR Reloaded's pickup voxels taught (2026-12-19)

Owner, 2026-12-19: "whatever you learn in this, document it, i want cubekit to improve". This is the running record from
building pickup voxels for BD22 VR Reloaded with presidentkoopa/blender-cubekit: what worked, what did not, and what
CubeKit itself should gain. Each lesson says where it came from.

## The job

Seven pickups had no voxel while every other pickup had one from the BD voxel pack: the flamethrower's jerrycan (Gas),
a hand grenade, a box of grenades, sniper magazines (two frames), the Silvergun and the axe stuck in a wall. They have to
**look like the pack's pickups** (owner: "we have a style we want to stick to ... they need to look similar to the
pickups we already have").

The route into the game, with no Blender in it: CubeKit `forge.Model` -> voxels -> KVX -> RSQ_UBQSeries
`lab/voxmd3/tools/kvx2md3.py` -> MD3 + atlas -> a `MODELDEF.rsqvox` block on a holder class (`RSV_Ammo`, `RSV_Weapons`).

## Lessons

### 1. Measure the style you have to match before building anything
I assumed the pack was "one voxel per sprite pixel". It is not. Its own `MODELDEF` scales run from 0.19 (shells) to 1.2:
- one voxel per world unit (scale 1): the flamethrower, rocket launcher, axe, cell pack, clip, rocket box;
- about two per unit (scale 0.45-0.6): the rifle, shotguns, plasma rifle, chaingun;
- finer still: the revolver (0.3), shells (0.19), the ammo box (0.35).
So "match the style" means matching the **nearest relative's density** (world units per voxel x the actor's scale), not
one global rule. A table of every pack voxel's size, scale and depth-to-length ratio took one script and should have
come first. (It came third, after two rounds the owner rightly questioned.)

### 2. Hand-modelled voxels and sprite extrusions do not mix
The pack's voxels were modelled: clean shapes, a handful of flat colours, readable details (SHELLS lettering, the cell
pack's glowing cells, a bright axe handle). Pushing a sprite into 3D, however well, carries the sprite's **painted shading
and dithering** into the voxels; next to the pack it reads as muddy and noisy. Cutting the colours cleaned the noise but
**dropped small accent colours** that carry the object (the jerrycan lost its orange band). The fix was not a better
extrusion: it was building the object as a CubeKit design (named parts: a bevelled box body, a pressed X, a rim, a red
stripe, a rusty foot, three handles, a capped spout), with the sprite only as the reference for size, proportions and
colours. That jerrycan sits in with the pack's shells, flamethrower, ammo box and cell in game.

### 3. One quarter cube = one voxel is a good unit for game pickups
At one voxel per world unit, a 15-unit jerrycan is 15 voxels long, so a design wants single-voxel control. Working in
quarter cubes (`V = 1 / forge.FINE` main units, `size=V`) gives exactly that, and all of the Forge's surface tools
(`raised`, `groove`, `decal`, `screw`) already work in quarter cubes, so a rib is one voxel tall, as in the pack.

### 4. `raised()` stacks where lines cross
`Model.raised` builds on the **outermost** cube seen from a side. Two crossing lines (the middle of an X, an X meeting a
frame) put the second line's voxel on top of the first: the jerrycan came out 13 deep instead of 9, with stubs sticking
out. Workaround used: gather every line's cells first (`_line_q`), then raise each cell once.
**CubeKit should have:** `raised(..., once=True)` or a `raise_cells(cells, side, col)` that takes a set, so crossing
ribs, frames and lettering come out one layer high.

### 5. `forge_sprite` is round by design; pickups need square sides and thin caps
`forge_sprite` gives every vertical run an ellipse's depth. Grenades, bottles and barrels come out right. Boxes, cans and
magazines come out bottle-shaped, and a blade or a thin handle comes out as fat as its run is tall. Added in our wrapper
(`cubekit_sprite_kvx.py`): `--box` (each column as deep as its deepest point), `--maxd N` (no thicker than N).
**CubeKit should have:** `forge_sprite.model(..., profile='round' | 'box', max_depth=N)`, and per part through the part
mask, as `round` already is.

### 6. Colour cutting needs protected colours
`forge_sprite`'s `colours=N` (median cut) merges small areas first, so the one stripe, label or light that identifies an
object is the first thing lost. **CubeKit should have:** `keep=[(r, g, b), ...]` (colours that survive the cut), or a
cut that weights by how different a colour is, not how common.

### 7. A pivot is part of the style
Every pack pickup stands on the floor: KVX pivot at the bottom centre. A thing that hangs (the axe in a wall: its sprite
is centred on its point) needs the pivot in its middle, or it floats or sinks. Added `--centre`.
**CubeKit should have:** a `pivot='bottom' | 'centre' | (x, y, z)` on the model, written by every exporter.

### 8. CubeKit has no exporter without Blender
`gz_world.py` (the GZDoom exporter) needs Blender. Here there is none, so the route is our own: `forge.Model` -> KVX
(`cubekit_design_kvx.py`, `cubekit_sprite_kvx.py`) -> `kvx2md3.py`. It works and gives the exact look of a voxel.
**CubeKit should have:** a Blender-free `forge_kvx.py` (KVX out of any `forge.Model`, quarter cubes as voxels, palette
to 254, pivot), so a model can be built, checked and shipped on a machine without Blender, and an MD3 route beside it.

### 9. Check in the game, beside its neighbours, at the game's own size
Previews alone hid the problems above. What settled them: one frame in the engine with the new pickup on the floor
between the pack's own (shells, flamethrower, ammo box, cell, shell box), and a sheet with each new voxel beside its
nearest pack relative, drawn at its in-game size (voxel size x MODELDEF scale x actor scale). **CubeKit should have** a
"beside" render: the model next to reference models at a common world scale.

### 10. A sprite can be shared; a voxel follows the sprite
The voxel holder lends models by sprite frame. BD22's thrown axe spins through the same frames (AXET A-H) as the axe
stuck in a wall (AXET A), so a voxel on AXET A would have flickered on the thrown axe once a turn. Fix: the stuck axe got
its own sprite name (AXEW, the same pictures). Not a CubeKit lesson, but any pipeline that maps models to sprites must
check who else draws that frame.

### 11. Check a non-spinning model's facing from three sides, against its sprite
A pickup that spins hides its facing; one that does not (a gun lying down, the axe stuck in a wall) shows it. The axe's
first design stood 90 degrees off (side-on where the sprite is edge-on) and then mirrored (the head on the wrong side).
What found both: the same three axes, side / back / other side, rendered once with voxels on and once off, side by side.
The fix is one number (`AngleOffset`), but only a three-way look tells you which. **CubeKit should have** a facing
convention written down for game exports (x = the actor's facing, +y = its left) and a "turntable vs sprite" check.

### 12. A design's colours come from the sprite, then go down a notch
Flat colours picked straight off a sprite's brightest pixels came out louder than the sprite in game (the axe's red
glowed next to its own sprite): the sprite's average tone is darker than its highlights, and the engine lights the model
on top. Picking each part's colour from the sprite's middle tone, highlight one step up, shadow one step down, matched.
**CubeKit should have** a palette helper: give it a sprite region, get back base / highlight / shadow.

### 13. A small helper layer made designs quick
`designs/voxkit.py`: boxes, ellipsoids and capsules (a round bar between any two points: handles, levers, angled
grips) in whole voxels, and painting by a test in voxel units. With it, a grenade, two magazine frames, a revolver and an
axe were designed, built and checked in under an hour. **CubeKit should have** these in the Forge: `capsule(a, b, r)`
(segment between any two points) and a voxel-unit mode (`Model(unit='quarter')`) so a design never multiplies by V.

### 14. The owner rejected the clean designs: the pack's look is the sprite's PAINTING, not a clean shape
3.0.6.9-3.0.6.10 shipped hand-built designs in a few flat colours. The owner: "WHAT THE FUCK IS ALL OF THIS WORTHLESS
SHIT". Studied up close (rendered big, counted), the pack's revolver is 62 x 12 x 38 voxels in 35 colours: the sprite's
own shading, black outlines and bright highlights carried into a solid, at about three voxels a world unit. A flat-colour
design reads as a toy beside that. Lessons 2 and 12 were wrong about colour: **keep every colour of the art**; what has
to change is the density and the shape, not the palette. Render the reference big and count its colours before choosing.

### 15. What matches the pack: density x2, every colour, depth per part
`forge_sprite` with `times=1` (Scale2x once: two voxels a sprite pixel, MODELDEF Scale 0.5), no colour cut, and a part
mask so each part gets its own roundness (the Silvergun: barrel 0.9, cylinder 0.7, frame 0.35, grip 0.4). Beside the
pack's revolver it reads as the same kind of model. **CubeKit should have** a part mask made from rectangles in the
design file (no extra picture to paint), and per-part depth caps.

### 16. A tiny sprite needs a designed shape, painted with the sprite
A 16-pixel sprite (the jerrycan, the magazines) pushed out at any density is a slab: there is no shape in it. What
worked (`cubekit_paint_kvx.py`): the design gives the shape and its relief (ribs, rims, bevels), the sprite gives every
colour, each voxel taking the pixel it projects onto times its design colour's brightness; an accent the sprite is too
small to hold (the magazines' brass) stays the design's. **CubeKit should have** "paint from picture" as a Forge step.

### 17. Light it for the game's floors
In game the grenades and magazines were black lumps on Doom's dark floors, where the pack's pickups carry lighter top
edges. `voxlight.py`: lift the colours (x1.45) and lighten every voxel with nothing above it (x1.25-1.35); too much
blows out brass. **CubeKit should have** baked top light as an export option, checked in the engine in a dark room.

### 18. Iterate while the owner is away; never sit idle
The owner authorized hours of refinement and left. One pass per pickup shipped, then an hour and a half went by with
nothing but reminder check-ins. Every idle stretch should be a refinement pass: rebuild, render beside the reference,
check in game, fix the worst thing, repeat.

## Suggestions for CubeKit (anything that would make it better, toward full HUD models)

The owner: "suggest absolutely anything for cubekit to make it a better tool, eventually i'd like it to make full hud
models for me." Beyond the "should have" lines above:

1. **A Blender-free pipeline end to end**: build, render (a software turntable like FlashFlare's voxrender), export
   (KVX, MD3 with one surface per part, MODELDEF), test. Blender stays the editor, not a requirement.
2. **Parts with pivots and hinges as data**: each part an object with a pivot, an axis and limits (a feed cover opens
   0-95 degrees, a bolt slides 0-6 voxels). Poses are then numbers, not re-modelling, and an exporter can write one MD3
   frame per pose or one model per part for the engine to move.
3. **Reload poses as a timeline**: named keyframes (cover open, box out, box in, belt in, cover shut, rack) exported as
   MD3 frames, with the frame list written into the MODELDEF so the weapon's states can call them by name.
4. **A belt / chain tool**: links that follow a curve, each link its own small part, so a belt can lie in a box, run
   into a tray, or hang. The same tool makes slings, chains, cables.
5. **Hand-fit helpers**: a hand model from the series' FBX hands placed on named grip points (grip, support, charging
   handle, magazine), so a HUD model ships with where the hands go; a check that every grabbed part is at least a hand's
   width.
6. **A VR scale check**: render the model at a real arm's length with the headset's FOV, and flag details under two
   screen pixels there (they will shimmer).
7. **Reference sheets**: put the model beside the game's existing models at world scale (lesson 9), and beside its
   sprite in the sprite's own view (lesson 11), automatically, on every build.
8. **Style presets**: "BD voxel pack pickup" (one size, flat colours, bevel 1, bottom pivot), "HUD weapon" (mixed sizes,
   finer near the hands), each a set of defaults a design starts from, so a new model is in style by default.
9. **Palette from art**: base / highlight / shadow from a sprite region (lesson 12), and protected accent colours in any
   colour cut (lesson 6).
10. **Variants**: one design, several builds (clean, worn, legendary colours, the off-hand mirror) by flags, so a gun's
    pickup, HUD model and dual-wield copy come from one source.
11. **Iteration log built in**: every build writes a contact sheet and a line in a log, so a run of 50 iterations can
    be read back as a flip book.
12. **Tests for the look, not just the code**: depth-to-length ratios and colour counts compared to a reference set,
    so "is this in style?" is a number before it is a picture.

## Where the files are

- Designs: `tools/voxpickups/designs/*.py` (`build()` returns a `forge.Model`; one quarter cube = one voxel): jerrycan, grenade,
  grenade_box, sniper_mags (+ _b), silvergun, axe_in_wall, and their helpers in `voxkit.py`.
- `tools/voxpickups/cubekit_design_kvx.py` (design -> KVX), `tools/voxpickups/cubekit_sprite_kvx.py` (sprite -> KVX).
- Then `kvx2md3.py one`, and a block in `src/MODELDEF.rsqvox` plus the sprite in `src/zscript/rsq/voxextra.zs`.
