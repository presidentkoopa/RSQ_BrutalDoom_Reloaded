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

## Where the files are

- Designs: `tools/voxpickups/designs/*.py` (`build()` returns a `forge.Model`; one quarter cube = one voxel).
- `tools/voxpickups/cubekit_design_kvx.py` (design -> KVX), `tools/voxpickups/cubekit_sprite_kvx.py` (sprite -> KVX).
- Then `kvx2md3.py one`, and a block in `src/MODELDEF.rsqvox` plus the sprite in `src/zscript/rsq/voxextra.zs`.
