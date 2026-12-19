// 2026-12-14: the sprites of this pack's own pickup voxels (MODELDEF.rsqvox2), added to RSQ_VoxTable's generated list by
// RSQ_Voxels.WorldLoaded. Kept apart so a regenerate of voxtable.zs (voxaddon/gen_vox.py) cannot drop them.
class RSQ_VoxExtra play
{
	static void Sprites(out Array<Name> names, out Array<int> cats)
	{
		names.Push('WM14'); cats.Push(0);	// the sniper rifle (Sniper, PuristSniper, SniperSpawner): RSV_Weapons
		// 2026-12-19 (owner: "ensure all weapon pickups and related have voxels"): MODELDEF.rsqvox's last blocks
		names.Push('RVMP'); cats.Push(0);	// the Silvergun (BrutalRevolver)
		names.Push('GSLN'); cats.Push(1);	// the flamethrower's jerrycan (Gas): RSV_Ammo
		names.Push('GRND'); cats.Push(1);	// hand grenades (GrenadeAmmo I, GrenadeBox / HandGrenades H)
		names.Push('BRMG'); cats.Push(1);	// sniper magazines (SniperAmmo)
		names.Push('AXEW'); cats.Push(0);	// 3.0.6.8: the axe stuck in a wall (BrutalAxeOnWall)
	}
}
