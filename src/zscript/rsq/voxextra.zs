// 2026-12-14: the sprites of this pack's own pickup voxels (MODELDEF.rsqvox2), added to RSQ_VoxTable's generated list by
// RSQ_Voxels.WorldLoaded. Kept apart so a regenerate of voxtable.zs (voxaddon/gen_vox.py) cannot drop them.
class RSQ_VoxExtra play
{
	static void Sprites(out Array<Name> names, out Array<int> cats)
	{
		names.Push('WM14'); cats.Push(0);	// the sniper rifle (Sniper, PuristSniper, SniperSpawner): RSV_Weapons
	}
}
