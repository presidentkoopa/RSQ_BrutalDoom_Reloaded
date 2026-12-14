// RS voxel pickups (1.24, owner). The BD voxel pack's voxels, shown per category: Voxel Options
// has Weapons, Ammo, Health, Armor, Keys, Powerups, Decorations and Spent casings.
//
// How: the voxel pack as its author shipped it swaps a sprite for its voxel everywhere, always:
// QuestZDoom draws any file in a Voxels/ folder that is named like a sprite frame, and reads
// every VOXELDEF of every file, so nothing loaded after the pack can switch one off (until
// 3.0.5.4 this pack shipped an empty Voxeldef.txt that was meant to, and did not). This repo's
// copy of the voxel pack (pk3/02_BD22_VoxelPack.pk3) keeps the same voxel files in models/bdvox/
// and has no VOXELDEF, so the engine draws none of them by itself. They are models on one holder
// class per category (MODELDEF.rsqvox, generated). An actor whose sprite is one of a category's
// is lent that holder's models (A_ChangeModel's modeldef) while the category is on; frames the
// holder has no voxel for stay sprites. A frame that has NO sprite (the voxel pack's switches,
// candles and columns are voxel only) keeps its voxel with the category off, or it would vanish.
//
// Without the voxel pack loaded the holders have no models and everything stays a sprite.
// The options are what YOU see: they are read for the local player only and change nothing
// the game simulates, so they are safe in netplay.
class RSQ_Voxels : EventHandler
{
	const LEARN = 2;		// instances of a class that are watched for a late voxel sprite
	const LEARNTICS = 35;
	const KNOWNTICS = 350;

	Array<int> sprCat;		// sprite index -> category + 1 (0: none)
	Array<Actor> pending;	// spawned lately: their first frames may not be their own yet
	Array<int> pendingAge;
	Array<int> pendingMax;	// 3.0.5.4: how many tics each is watched for
	int lastMask;
	int blank;				// TNT1: the blank frame many pickups open on
	// 1.28 (owner: "I pick them up and get sprites"): a pickup that is picked up BECOMES the item
	// in your inventory, and a weapon's held (HUD) model is looked up through the same model
	// override. A voxel lent to a pickup must be taken back the moment it has an owner, or the
	// held weapon finds no model and is drawn as a sprite.
	Array<Inventory> lent;
	// 3.0.5.4: ... and lent again when it is dropped or thrown. A taken-back item is kept here
	// while it is carried.
	Array<Inventory> carried;
	// 3.0.5.4: class -> category + 1 once an instance has shown a category's sprite; 0 or less:
	// minus the number of instances watched so far that have not. Learned again after a load.
	transient Map<Name, int> seen;
	transient bool oldPackTold;

	void BuildTable()
	{
		sprCat.Clear();
		Array<Name> names;
		Array<int> cats;
		RSQ_VoxTable.Sprites(names, cats);
		for (int i = 0; i < names.Size(); i++)
		{
			int s = Actor.GetSpriteIndex(names[i]);
			if (s < 0)
				continue;
			while (sprCat.Size() <= s)
				sprCat.Push(0);
			sprCat[s] = cats[i] + 1;
		}
		blank = Actor.GetSpriteIndex('TNT1');
	}

	override void WorldLoaded(WorldEvent e)
	{
		BuildTable();
		// 3.0.5.4: a loaded save, and a hub map you come back to, keep the options they were left
		// with (lastMask is saved), so WorldTick sees what changed since and brings the map's
		// actors up to date. Setting lastMask here made every load look up to date.
		if (!e.IsSaveGame && !e.IsReopen)
			lastMask = Mask();
		// the voxel pack as its author shipped it: every voxel is drawn by the engine, always
		if (!oldPackTold && Wads.CheckNumForFullName("Voxels/Ammo/AMMOA.kvx") >= 0)
		{
			oldPackTold = true;
			Console.Printf("\cgVoxel Options: an unchanged BD voxel pack is loaded, so every voxel is always drawn. Load this release's 02_BD22_VoxelPack.pk3 instead.");
		}
	}

	static int Mask()
	{
		int m = 0;
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS)
			return m;
		for (int i = 0; i < RSQ_VoxTable.COUNT; i++)
		{
			let cv = CVar.GetCVar(RSQ_VoxTable.CVarName(i), players[consoleplayer]);
			if (cv ? cv.GetBool() : RSQ_VoxTable.Defaults(i) != 0)
				m |= 1 << i;
		}
		return m;
	}

	// 2.0: spent casings follow the Spent casings option from the moment they are thrown and are
	// left alone when it changes. Each was sized for what it got at spawn (a real-size mesh at
	// 1.0, or BD22's sprite / voxel at BD22's scale), so swapping its model afterwards would draw
	// one at the other's scale.
	bool IsCasing(Actor a)
	{
		int c = CatOf(a);
		return c >= 0 && RSQ_VoxTable.Holder(c) == 'RSV_Casings';
	}

	int CatOf(Actor a)
	{
		int s = a.sprite;
		return s >= 0 && s < sprCat.Size() ? sprCat[s] - 1 : -1;
	}

	// 3.0.5.4: is there a sprite to draw instead? The voxel pack's switches, candles, columns and
	// spheres name sprites that exist only as voxels; with their category off they drew nothing.
	bool HasSprite(Actor a)
	{
		if (!a.CurState)
			return true;
		TextureID tex = a.CurState.GetSpriteTexture(0, 0, (0, 0), a.sprite, a.frame);
		return tex.IsValid();
	}

	// lend (or take back) the category's voxel; true once the actor's sprite has a category
	//
	// 2.0 (owner: "a GIGANTIC shell casing when the AssaultShotgun fires"): only an option CHANGE
	// takes a model back. On a fresh actor (spawn, pending) A_ChangeModel('None') was never
	// a no-op: RSA_Casings runs first and has already lent the real 12 ga hull / rifle case
	// (casemodels.zs) and set the actor's scale to 1.0, because the mesh is real-size. Taking that
	// back left BD22's own C4S2 / C4S3 casing sprite drawn at scale 1.0: 4x (hull, BD 0.25) to 6.7x
	// (rifle brass, BD 0.15) its size, right at the port. Rig 2.0-int: ShotgunCasing scale 1.000
	// with the hull stripped, a 21 x 10 unit red hull filling the eye and side frames.
	//
	// 3.0.5.4: `changed` is the categories whose option moved. Only those are taken back: a pass
	// used to strip the model off every actor of every category that was off, changed or not,
	// including a model another part of this pack had lent it.
	bool Apply(Actor a, int mask, int changed = 0)
	{
		int c = CatOf(a);
		if (c < 0)
			return false;
		seen.Insert(a.GetClassName(), c + 1);
		let inv = Inventory(a);
		if (inv && inv.Owner)
			return true;		// owned: never lend (and see WorldTick)
		int bit = 1 << c;
		if ((mask & bit) || !HasSprite(a))
		{
			a.A_ChangeModel(RSQ_VoxTable.Holder(c));
			if (inv && lent.Find(inv) == lent.Size())
				lent.Push(inv);
		}
		else if (changed & bit)
			a.A_ChangeModel('None');
		return true;
	}

	// 3.0.5.4: how long a new actor that shows no category sprite yet is watched for one.
	// It was 2 tics, and only if it opened on the blank frame; anything slower stayed a sprite for
	// good. Now a class that has shown a voxel sprite before is watched for 10 seconds, and the
	// first LEARN instances of a class not met yet for one second. Everything else (Brutal Doom's
	// effects, by the thousand) is as before.
	int WatchTics(Actor a)
	{
		Name cn = a.GetClassName();
		int v = seen.CheckKey(cn) ? seen.Get(cn) : 0;
		if (v > 0)
			return KNOWNTICS;
		if (v > -LEARN)
		{
			seen.Insert(cn, v - 1);
			return LEARNTICS;
		}
		return a.sprite == blank ? 2 : 0;
	}

	void Watch(Actor a)
	{
		int n = WatchTics(a);
		if (n <= 0)
			return;
		pending.Push(a);
		pendingAge.Push(0);
		pendingMax.Push(n);
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.Thing;
		if (!a || a.player || a.bIsMonster)
			return;
		if (sprCat.Size() == 0)
			BuildTable();
		if (!Apply(a, lastMask))
			Watch(a);
	}

	override void WorldTick()
	{
		if (sprCat.Size() == 0)
			return;
		// picked up since last tic: give it back its own models
		for (int i = lent.Size() - 1; i >= 0; i--)
		{
			let inv = lent[i];
			if (!inv)
			{
				lent.Delete(i);
				continue;
			}
			if (inv.Owner)
			{
				inv.A_ChangeModel('None');
				lent.Delete(i);
				carried.Push(inv);
			}
		}
		// 3.0.5.4: dropped or thrown since last tic: it is a pickup again
		for (int i = carried.Size() - 1; i >= 0; i--)
		{
			let inv = carried[i];
			if (inv && inv.Owner)
				continue;
			carried.Delete(i);
			if (inv && !Apply(inv, lastMask))
				Watch(inv);
		}
		for (int i = pending.Size() - 1; i >= 0; i--)
		{
			let a = pending[i];
			int most = i < pendingMax.Size() ? pendingMax[i] : 2;	// a save from before 3.0.5.4 has none
			if (!a || Apply(a, lastMask) || ++pendingAge[i] > most)
			{
				pending.Delete(i);
				pendingAge.Delete(i);
				if (i < pendingMax.Size())
					pendingMax.Delete(i);
			}
		}
		// an option changed: everything already in the level follows it
		int m = Mask();
		if (m == lastMask)
			return;
		int changed = m ^ lastMask;
		lastMask = m;
		let it = ThinkerIterator.Create('Actor');
		Actor a;
		while (a = Actor(it.Next()))
			if (!a.player && !a.bIsMonster && !IsCasing(a))
				Apply(a, m, changed);
	}
}

// The BD voxel pack (made for an older Brutal Doom) replaces "DeathSphere", which BD22 no longer
// has; DECORATE stops the whole game on a missing replaced type. ZScript is compiled first, so
// this empty stand-in lets the voxel pack load. It is never spawned.
class DeathSphere : Inventory {}
