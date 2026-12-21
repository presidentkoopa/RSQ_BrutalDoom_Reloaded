// counters.zs (1.97) -- magazine COUNTERS for guns Brutal Doom never reloads (MG42 belt drum,
// Flamethrower2 canister, Unmaker skull). BD22's firing and ammo are untouched: the counter
// mirrors the reserve going down shot by shot, and when it is empty the gun's Reload runs
// (actors/Weapons/*.dec, "posefix rsr"). The real VR reload (vreload.zs) swaps the part; on
// the seat the counter takes the reserve's count up to its capacity. Idle unless VR reloading
// is on (RSR.WantsHands), so with it off the guns are Brutal Doom's exactly.

class RSQ_Counters : EventHandler
{
	static const Name GUN[] = { 'MG42', 'Flamethrower2', 'IncendiaryLauncher', 'Machinegun', 'Unmaker', 'Devastator', 'NukeLauncher', 'HellishMissileLauncher', 'Minigun' };
	static const Name MAG[] = { 'RSQ_Mag_MG42', 'RSQ_Mag_Flamethrower2', 'RSQ_Mag_IncendiaryLauncher', 'RSQ_Mag_Machinegun', 'RSQ_Mag_Unmaker', 'RSQ_Mag_Devastator', 'RSQ_Mag_NukeLauncher', 'RSQ_Mag_HellishMissileLauncher', 'RSQ_Mag_Minigun' };
	static const Name RES[] = { 'Clip2', 'Gas', 'AmmoRocket', 'Clip2', 'SoulAmmo', 'DevastatorAmmo', 'Nuke', 'MiniHellRocketAmmo', 'RSQ_MinigunAmmo' };	// 2.0 (owner 2026-10-28): the Minigun's own pool (Minigun.dec)
	static const int CAP[] = { 100, 100, 6, 100, 200, 50, 1, 6, 200 };
	// r6 (owner item 13, 2026-10-27): Flamethrower 100, Machinegun 100, Unmaker 200, chaingun (Minigun) 200, and
	// those four are REAL magazines (RealTick), not counters: a counter is a share of the reserve, so a
	// 200 box over Clip2's 200 could never run dry before the reserve did and never asked for a reload.
	// r5 lane rev-unmaker (owner 2026-10-27 20:47, "on top": the loaded rounds do not count toward the max carry):
	// all nine are REAL magazines now. A counter was a share of the reserve, so its loaded rounds ate the carry.
	static const int REAL[] = { 1, 1, 1, 1, 1, 1, 1, 1, 1 };
	// rounds of the magazine lent into the reserve item, so BD22's own fire code (A_JumpIfNoAmmo, DepleteAmmo)
	// finds ammo to spend. At most LEND; the reserve the HUD shows is the pouch plus these.
	const LEND = 10;
	int lastRes[MAXPLAYERS][9];
	bool inited[MAXPLAYERS][9];

	// Each gun's item classes, looked up by name once instead of nine string joins and class-by-name casts per gun per
	// player per tic (performance, 2026-11-27). The same lookups the casts made, so a missing class is null here too;
	// the class list never changes after startup. Transient: a loaded save looks them up again.
	transient Array<class<Inventory> > cMag, cRes, cEmpty, cFill, cNoMag, cLent, cPouch;
	void Classes()
	{
		if (cMag.Size() == GUN.Size())
			return;
		cMag.Clear(); cRes.Clear(); cEmpty.Clear(); cFill.Clear(); cNoMag.Clear(); cLent.Clear(); cPouch.Clear();
		for (int g = 0; g < GUN.Size(); g++)
		{
			class<Inventory> cm = MAG[g]; cMag.Push(cm);
			class<Inventory> cr = RES[g]; cRes.Push(cr);
			class<Inventory> ce = "RSQ_Empty_" .. GUN[g]; cEmpty.Push(ce);
			class<Inventory> cf = "RSQ_Fill_" .. GUN[g]; cFill.Push(cf);
			class<Inventory> cn = "RSQ_NoMag_" .. GUN[g]; cNoMag.Push(cn);
			class<Inventory> cl = "RSQ_Lent_" .. GUN[g]; cLent.Push(cl);
			class<Inventory> cp = "RSQ_Pouch_" .. GUN[g]; cPouch.Push(cp);
		}
	}

	// What he carries, remembered (bag.zs): seven items of each gun's, then the backpack and the HUD's five.
	const BAGN = 9 * 7 + 6;
	private transient RSQ_Bag bags[MAXPLAYERS], bag;	// (bag: the player being done now)
	int Cnt(int k, int g, class<Inventory> c) { return bag.Count(g * 7 + k, c); }	// k: 0 magazine 1 reserve 2 empty 3 fill 4 no magazine 5 lent 6 pouch
	void Drop1(int k, int g, class<Inventory> c) { bag.Take(g * 7 + k, c); }
	void Give1(PlayerPawn mo, int k, int g, class<Inventory> c) { if (bag.Count(g * 7 + k, c) < 1) mo.GiveInventory(c, 1); }	// (these hold one at most)
	void SetB(PlayerPawn mo, int i, class<Inventory> it, int n)	// SetCount, asked of the bag
	{
		int c = bag.Count(i, it);
		if (n > c) mo.GiveInventory(it, n - c);
		else if (n < c) mo.TakeInventory(it, c - n);
	}

	override void WorldTick()
	{
		Classes();
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn]) continue;
			PlayerPawn mo = players[pn].mo;
			if (!mo) continue;
			bag = bags[pn];
			if (!bag) { bag = new('RSQ_Bag'); bags[pn] = bag; }
			bag.Open(mo, BAGN);
			M202ToRockets(mo, pn);
			heldRes = null; heldBonus = 0;
			let w = players[pn].ReadyWeapon;
			for (int g = 0; g < GUN.Size(); g++)
			{
				class<Inventory> mag = cMag[g]; class<Inventory> res = cRes[g];
				class<Inventory> empty = cEmpty[g]; class<Inventory> fill = cFill[g];
				class<Inventory> nomag = cNoMag[g];
				if (!mag || !res || !empty || !fill || !nomag) continue;
				bool held = w && w.GetClassName() == GUN[g];
				if (REAL[g] != 0)
				{
					RealTick(mo, pn, g, mag, res, empty, fill, nomag, held);
					continue;
				}
				int r = Cnt(1, g, res);
				if (!held || !RSR_ReloadHandler.WantsHands(mo) || !NonStdOn(mo))
				{
					Drop1(2, g, empty);
					// 1.99x "Reload Non-Standard Guns" off: no magazine left out of the gun either
					// (a reload switched off half way), and the counter starts again from the
					// reserve when it is switched back on
					if (held && !NonStdOn(mo))
					{
						Drop1(4, g, nomag);
						inited[pn][g] = false;
					}
					lastRes[pn][g] = r;
					continue;
				}
				if (!inited[pn][g])
				{
					inited[pn][g] = true;
					SetB(mo, g * 7 + 0, mag, min(CAP[g], r));
					Drop1(4, g, nomag);
				}
				int d = lastRes[pn][g] - r;
				if (d > 0)
					SetB(mo, g * 7 + 0, mag, max(0, Cnt(0, g, mag) - d));
				if (Cnt(3, g, fill) > 0)
				{
					Drop1(3, g, fill);
					SetB(mo, g * 7 + 0, mag, min(CAP[g], r));
					Drop1(4, g, nomag);
				}
				bool e = Cnt(0, g, mag) <= 0 && r > 0;
				if (e) Give1(mo, 2, g, empty); else Drop1(2, g, empty);
				lastRes[pn][g] = r;
			}
			// r5 lane rev-unmaker: every gun's "reserve last tic" is read AFTER all nine ran. Guns share a reserve (Clip2:
			// MG42, Machinegun; the Minigun has its own since 2.0), and one gun handing its lent rounds back must not read as another one firing
			// (seen on the rig: MG42 drawn 100 -> 90 the tic after the Minigun was put away).
			for (int g = 0; g < GUN.Size(); g++)
			{
				class<Inventory> rc = RES[g];
				if (rc)
					lastRes[pn][g] = Cnt(1, g, rc);
			}
			CapPass(mo);
			Hud(mo);
		}
	}

	// r5 lane rev-unmaker (owner 20:47, "on top"): the max carry is the reserve's alone. A REAL gun lends up to LEND
	// rounds of its magazine into the reserve item (BD22's fire code needs to find them there), so while it is held
	// that item's cap is raised by exactly the lent rounds: a pickup still fills the pouch to its cap, never less.
	// Base cap: BD22's MaxAmount, or its BackpackMaxAmount with a backpack (the Incendiary Launcher's AmmoRocket: 50 / 100). Every other
	// reserve of the nine guns is put back to its base the same tic.
	class<Inventory> heldRes;
	int heldBonus;
	static int CapBase(PlayerPawn mo, Inventory am, int pack = -1)	// pack: 1 he has a backpack, 0 none, -1 look
	{
		let a = Ammo(am);
		if (!a)
			return am.MaxAmount;
		int b = a.Default.MaxAmount;
		if (pack < 0 ? mo.FindInventory('BackpackItem', true) != null : pack == 1)
			b = max(b, a.BackpackMaxAmount);
		// 2.0 (owner, 2026-10-28): a full magazine plus two more magazines' worth in reserve for the guns whose
		// magazine was the whole reserve. Magazines from CAP[]: NukeLauncher 1 -> Nuke 2 (BD22 gives Nuke no backpack
		// bonus, 1/1, so the backpack still adds nothing: 2 either way). IncendiaryLauncher: Brutal Doom's rockets, its own caps.
		// The Minigun has its OWN pool now (RSQ_MinigunAmmo, Minigun.dec: 400 / 800 by its own MaxAmount and
		// BackpackMaxAmount), so BD22's Clip2 (Rifle, Sniper, MG42, Machinegun) is back at BD22's 200 / 400 (owner
		// 2026-10-28 05:0x: the earlier shared Clip2 400 / 800 is reverted). The loaded magazine stays ON TOP (RealTick).
		if (a.GetClassName() == 'Nuke')
			b = max(b, NUKE_CARRY);
		return b;
	}
	void CapPass(PlayerPawn mo)
	{
		class<Inventory> bpc = 'BackpackItem';
		int pack = mo.FindInventory(bpc, true) ? 1 : 0;	// (once, not once a gun)
		for (int g = 0; g < RES.Size(); g++)
		{
			class<Inventory> rc = RES[g];
			let am = rc ? bag.Find(g * 7 + 1, rc) : null;
			if (!am || (heldRes && rc == heldRes))
				continue;
			int b = CapBase(mo, am, pack);
			if (am.MaxAmount != b)
				am.MaxAmount = b;
		}
	}

	// r5 lane rev-unmaker (owner 20:47): the HUD's ammo (SBARINFO.rsq). Magazine + Reserve (rsq_hud_ammo 0, default) or
	// Reserve Only (1). The magazine: a REAL gun's RSQ_Mag_<gun> while its magazine is live, else the gun's AmmoType2
	// when it has one; the reserve: the gun's AmmoType1 minus the rounds lent from the magazine. A dual gun in the off
	// hand (RSQ_Dual copy) shows its own magazine too (its AmmoType2; the reserve is shared).
	int, int GunAmmo(PlayerPawn mo, Weapon w)
	{
		if (!w)
			return -1, 0;
		int resv = w.Ammo1 ? w.Ammo1.Amount : 0;
		Name n = w.GetClassName();	// (ZScript names are case-insensitive: a local "res" would hide RES[])
		for (int g = 0; g < GUN.Size(); g++)
		{
			if (n != GUN[g])
				continue;
			class<Inventory> mag = MAG[g]; class<Inventory> lent = "RSQ_Lent_" .. GUN[g]; class<Inventory> rc = RES[g];
			if (!mag || !lent || !rc || !RSR_ReloadHandler.WantsHands(mo) || !NonStdOn(mo))
				return -1, resv;
			return mo.CountInv(mag), max(0, mo.CountInv(rc) - mo.CountInv(lent));
		}
		if (w.Ammo2 && w.Ammo2 != w.Ammo1)
			return w.Ammo2.Amount, resv;
		return -1, resv;
	}
	// `netevent rsq_ontop` (test and debug): the held gun's reserve item against its cap, its magazine, the lent rounds
	// and the HUD's items
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name != "rsq_ontop" || e.Player < 0 || !players[e.Player].mo)
			return;
		let mo = players[e.Player].mo;
		let w = mo.player.ReadyWeapon;
		if (!w)
			return;
		let a1 = w.Ammo1;
		int m, r;
		[m, r] = GunAmmo(mo, w);
		String lentS = "";
		class<Inventory> lc = "RSQ_Lent_" .. w.GetClassName();
		if (lc)
			lentS = String.Format(", lent %d", mo.CountInv(lc));
		int world = 0;		// that reserve's pickups lying within 256 units (a refused pickup stays)
		if (a1)
		{
			let it = BlockThingsIterator.Create(mo, 256);
			while (it.Next())
				if (it.thing && it.thing.GetClass() == a1.GetClass() && !Inventory(it.thing).Owner)
					world++;
		}
		Console.Printf("RSQ ontop t%d %s: reserve item %s %d / cap %d%s; magazine %d; pouch %d; %d %s pickups within 256; HUD: mag %d (shown %d), reserve %d; off-hand mag %d (shown %d); rsq_hud_ammo %d",
			Level.maptime, w.GetClassName(), a1 ? a1.GetClassName() : 'None', a1 ? a1.Amount : 0, a1 ? a1.MaxAmount : 0, lentS, m, r,
			world, a1 ? a1.GetClassName() : 'None',
			mo.CountInv('RSQ_HudMag'), mo.CountInv('RSQ_HudHasMag'), mo.CountInv('RSQ_HudRes'), mo.CountInv('RSQ_HudMagOff'),
			mo.CountInv('RSQ_HudHasMagOff'), RSQ.PlayerInt(mo, 'rsq_hud_ammo', 0));
	}

	void Hud(PlayerPawn mo)
	{
		let p = mo.player;
		bool magMode = RSQ.PlayerInt(mo, 'rsq_hud_ammo', 0) == 0;
		int m, r;
		[m, r] = GunAmmo(mo, p.ReadyWeapon);
		// 2.0.4s (owner 11-12 21:36, "0 axes but still an axe in hand"): the main hand with nothing to count (its fist) read
		// "0" here whatever the off hand held -- the off hand's axe too. Then the number is the off hand's count.
		if ((!p.ReadyWeapon || !p.ReadyWeapon.Ammo1) && p.OffhandWeapon && p.OffhandWeapon.Ammo1)
		{
			int m2;
			[m2, r] = GunAmmo(mo, p.OffhandWeapon);
		}
		SetB(mo, 63 + 0, 'RSQ_HudRes', r);
		SetB(mo, 63 + 1, 'RSQ_HudMag', max(m, 0));
		SetB(mo, 63 + 2, 'RSQ_HudHasMag', magMode && m >= 0 ? 1 : 0);
		int mo2 = -1, r2;
		if (RSQ_Dual.IsCopy(p.OffhandWeapon))
			[mo2, r2] = GunAmmo(mo, p.OffhandWeapon);
		SetB(mo, 63 + 3, 'RSQ_HudMagOff', max(mo2, 0));
		SetB(mo, 63 + 4, 'RSQ_HudHasMagOff', magMode && mo2 >= 0 ? 1 : 0);
	}

	// r6: a REAL magazine. M = RSQ_Mag_<gun> (rounds in the gun), P = the pouch (BD22's reserve item minus the
	// rounds lent to it), L = RSQ_Lent_<gun> (inventory, so it survives a map change and a save). BD22 fires as
	// it always did and takes its ammo from the reserve item; each round it took is charged to the magazine and
	// what the lent rounds did not cover is given back to the pouch. Seated (RSQ_Fill): min(CAP - M, P) moves
	// from the pouch into the magazine. Out (RSQ_NoMag): nothing is lent, so the gun cannot fire, and its
	// rounds stay in the magazine for the top-up. Not held / option off / not VR: the lent rounds are taken
	// back and the magazine keeps its rounds, so another gun on the same ammo never spends them.
	void RealTick(PlayerPawn mo, int pn, int g, class<Inventory> mag, class<Inventory> res, class<Inventory> empty,
		class<Inventory> fill, class<Inventory> nomag, bool held)
	{
		class<Inventory> lent = cLent[g];
		class<Inventory> pouchTok = cPouch[g];	// the gun's Reload starts only with rounds in the pouch
		if (!lent || !pouchTok)
			return;
		int L = Cnt(5, g, lent);
		int r = Cnt(1, g, res);
		bool on = held && RSR_ReloadHandler.WantsHands(mo) && NonStdOn(mo);
		if (!on)
		{
			Drop1(2, g, empty);
			if (L > 0)
			{
				mo.TakeInventory(res, min(L, r));
				mo.TakeInventory(lent, L);
			}
			if (held)
			{
				// VR reloading off for this gun (option off, or not in VR): Brutal Doom's gun, so the rounds in
				// the magazine go back to the reserve, as far as it holds them (the rest wait in the magazine)
				int inMag = Cnt(0, g, mag);
				if (inMag > 0)
				{
					int before = Cnt(1, g, res);
					mo.GiveInventory(res, inMag);
					SetB(mo, g * 7 + 0, mag, inMag - (Cnt(1, g, res) - before));
				}
				Drop1(4, g, nomag);
				inited[pn][g] = false;
			}
			Drop1(6, g, pouchTok);
			lastRes[pn][g] = Cnt(1, g, res);
			return;
		}
		int M = Cnt(0, g, mag);
		int M0 = M;
		int d = lastRes[pn][g] - r;
		if (inited[pn][g] && d > 0)
		{
			// (ZScript names are case-insensitive: a local "m" would be "M")
			int fromMag = min(d, M), fromLent = min(d, L);
			M -= fromMag;
			L -= fromLent;
			if (fromMag > fromLent)
				mo.GiveInventory(res, fromMag - fromLent);	// BD22's code took it from the pouch, but it was a magazine round
		}
		bool top = !inited[pn][g] || Cnt(3, g, fill) > 0;
		inited[pn][g] = true;
		if (top)
		{
			Drop1(3, g, fill);
			Drop1(4, g, nomag);
			int p = Cnt(1, g, res) - L;
			int n = clamp(min(CAP[g] - M, p), 0, CAP[g]);
			mo.TakeInventory(res, n);
			M += n;
			if (RSR.Debug(mo.player))
				Console.Printf("rsq t%d %s: RELOAD magazine %d -> %d, %d from the pouch, pouch %d -> %d", level.maptime, GUN[g], M - n, M, n, p, p - n);
		}
		bool magOut = Cnt(4, g, nomag) > 0;
		int want = magOut ? 0 : min(M, LEND);
		let resItem = bag.Find(g * 7 + 1, res);
		if (resItem)
		{
			// r5 "on top": the cap is the pouch's; room for the lent rounds on top of it (CapPass leaves this one alone)
			resItem.MaxAmount = CapBase(mo, resItem) + max(want, L);
			heldRes = res;
		}
		if (L > want)
		{
			mo.TakeInventory(res, min(L - want, Cnt(1, g, res)));
			L = want;
		}
		else if (L < want)
		{
			int b = Cnt(1, g, res);
			mo.GiveInventory(res, want - L);
			L += Cnt(1, g, res) - b;
		}
		SetB(mo, g * 7 + 0, mag, M);
		SetB(mo, g * 7 + 5, lent, L);
		if (resItem)
			resItem.MaxAmount = CapBase(mo, resItem) + L;
		int pouch = Cnt(1, g, res) - L;
		bool e = magOut || (M <= 0 && pouch > 0);
		if (e) Give1(mo, 2, g, empty); else Drop1(2, g, empty);
		if (pouch > 0) Give1(mo, 6, g, pouchTok); else Drop1(6, g, pouchTok);
		if (M != M0 && RSR.Debug(mo.player))
			Console.Printf("rsq t%d %s: mag %d pouch %d lent %d%s", level.maptime, GUN[g], M, pouch, L, e ? " EMPTY" : "");
		lastRes[pn][g] = Cnt(1, g, res);
	}

	// 1.99x (owner): "Reload Non-Standard Guns" (rsq_reload_nonstd). Non-standard = the guns in GUN[]:
	// Brutal Doom gives them no reload (parsed from brutal22test6: MG42, MiniGun, IncendiaryLauncher,
	// Unmaker, Devastator, NukeLauncher, HellishMissileLauncher have no Reload state; Flamethrower2's
	// "Reload" is only its dry-ready loop; the BD21 Machinegun's reloads only its grenade). Off: these
	// guns are Brutal Doom's -- no counter, no empty guard, and RSR_Start refuses them (vreload.zs).
	static bool IsNonStd(Weapon w)
	{
		if (!w)
			return false;
		// the same nine as GUN[] (a static function cannot read the handler's static array on 17.3)
		Name n = w.GetClassName();
		return n == 'MG42' || n == 'Flamethrower2' || n == 'IncendiaryLauncher' || n == 'Machinegun' || n == 'Unmaker'
			|| n == 'Devastator' || n == 'NukeLauncher' || n == 'HellishMissileLauncher' || n == 'Minigun';
	}

	// 3.0.5.4 (owner 12-14 14:52, "have the fucking thing use rockets"): the Incendiary Launcher's reserve is Brutal Doom's
	// AmmoRocket (RES[]), no longer BD22's AmmoM202 (the 1.99x 48-round AmmoM202 carry is gone with it). A save from before
	// still carries AmmoM202 (the pouch, and the cylinder's lent rounds, RSQ_Lent_IncendiaryLauncher, were in it): once,
	// it all becomes rockets, as far as the rocket cap takes them, and the launcher's "reserve last tic" is read again so
	// the change does not read as shots fired.
	const NUKE_CARRY = 2;		// 2.0: 2 x NukeLauncher's magazine (1)
	const GUN_M202 = 2;			// GUN[]'s IncendiaryLauncher
	void M202ToRockets(PlayerPawn mo, int pn)
	{
		let am = mo.FindInventory('AmmoM202');
		if (!am)
			return;
		int n = am.Amount;
		am.Destroy();
		Name rn = 'AmmoRocket';	// BD22's class (DECORATE), by name at run time
		class<Ammo> rc = rn;
		if (!rc)
			return;
		let rk = mo.FindInventory(rc);
		if (!rk)
		{
			// the launcher's reserve item has to exist for its Ammo1 below, even at 0 rockets
			rk = Inventory(Actor.Spawn(rc));
			if (!rk)
				return;
			rk.Amount = 0;
			rk.AttachToOwner(mo);
		}
		int lent = mo.CountInv('RSQ_Lent_IncendiaryLauncher');	// they ride on top of the cap (RealTick)
		if (rk.MaxAmount < CapBase(mo, rk) + lent)
			rk.MaxAmount = CapBase(mo, rk) + lent;
		if (n > 0)
			rk.Amount = min(rk.Amount + n, rk.MaxAmount);
		// a saved launcher (and its Purist / off-hand copies) still points at the AmmoM202 it was given
		for (let it = mo.Inv; it; it = it.Inv)
		{
			let w = Weapon(it);
			if (w && w.AmmoType1 == rc && w.Ammo1 != rk)
				w.Ammo1 = Ammo(rk);
			if (w && w.AmmoType2 == rc && w.Ammo2 != rk)
				w.Ammo2 = Ammo(rk);
		}
		lastRes[pn][GUN_M202] = rk.Amount;
		if (RSR.Debug(mo.player))
			Console.Printf("rsq: %d AmmoM202 from an older save turned into rockets (now %d)", n, rk.Amount);
	}

	// 2.0.5e THE OFF-HAND MINIGUN (DECORATE.rsqdualmg RSQ_Off_Minigun, its Reload: RSQ_OffFillMinigun). Its own magazine,
	// MinigunAmmoOff, tops up from the pouch the two hands share: the reserve item less the rounds lent to the main hand's
	// magazine (RealTick). The rounds it takes are no shots of the main hand's Minigun -- RealTick reads the reserve going
	// down since its last tic as shots -- so its "last tic" goes down with them.
	const GUN_MINIGUN = 8;			// GUN[]'s Minigun (a static function cannot read the static array on 17.3)
	const GUN_FLAMER = 1;			// 2.0.6c: GUN[]'s Flamethrower2
	const GUN_MG42 = 0;			// 3.0.6.3: GUN[]'s MG42
	const GUN_MG = 3;			// 3.0.6.3: GUN[]'s Machinegun
	static void OffFill(PlayerPawn mo)
	{
		OffFillGun(mo, 'MinigunAmmoOff', 'RSQ_MinigunAmmo', 'RSQ_Lent_Minigun', GUN_MINIGUN, 200);
	}

	// 2.0.6c: the same for any off-hand copy whose gun has a REAL magazine here (the Minigun, the Flamethrower): the copy's
	// own magazine (mn) tops up from the pouch the two hands share (rn less the rounds lent to the main hand's magazine, ln),
	// and gun g's "last tic" goes down with the rounds it took, so RealTick never reads them as main-hand shots.
	static void OffFillGun(PlayerPawn mo, Name mn, Name rn, Name ln, int g, int capDefault)
	{
		class<Inventory> mc = mn;
		class<Inventory> rc = rn;
		class<Inventory> lc = ln;
		if (!mo || !mc || !rc || !lc)
			return;
		let mag = mo.FindInventory(mc);
		int cap = mag ? mag.MaxAmount : capDefault;
		int have = mo.CountInv(mc);
		int pouch = mo.CountInv(rc) - mo.CountInv(lc);
		int n = clamp(min(cap - have, pouch), 0, cap);
		if (n <= 0)
			return;
		mo.TakeInventory(rc, n);
		mo.GiveInventory(mc, n);
		let h = RSQ_Counters(RSQBV_CvKeep.Handler('RSQ_Counters'));
		int pn = mo.PlayerNumber();
		if (h && pn >= 0 && pn < MAXPLAYERS)
			h.lastRes[pn][g] -= n;
		if (RSR.Debug(mo.player))
			Console.Printf("rsq t%d off-hand %s: RELOAD magazine %d -> %d, %d from the pouch", mo.Level.maptime, mn, have, have + n, n);
	}

	static bool NonStdOn(PlayerPawn mo)
	{
		return RSQ.PlayerInt(mo, 'rsq_reload_nonstd', 1) != 0;
	}

	static void SetCount(PlayerPawn mo, class<Inventory> it, int n)
	{
		int c = mo.CountInv(it);
		if (n > c) mo.GiveInventory(it, n - c);
		else if (n < c) mo.TakeInventory(it, c - n);
	}
}

class RSQ_Mag_MG42 : Inventory { Default { Inventory.MaxAmount 100; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_NoMag_MG42 : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Empty_MG42 : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Fill_MG42 : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Mag_Flamethrower2 : Inventory { Default { Inventory.MaxAmount 100; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_NoMag_Flamethrower2 : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Empty_Flamethrower2 : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Fill_Flamethrower2 : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Mag_IncendiaryLauncher : Inventory { Default { Inventory.MaxAmount 6; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_NoMag_IncendiaryLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Empty_IncendiaryLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Fill_IncendiaryLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Mag_Machinegun : Inventory { Default { Inventory.MaxAmount 100; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_NoMag_Machinegun : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Empty_Machinegun : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Fill_Machinegun : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Mag_Unmaker : Inventory { Default { Inventory.MaxAmount 200; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_NoMag_Unmaker : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Empty_Unmaker : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Fill_Unmaker : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Mag_Devastator : Inventory { Default { Inventory.MaxAmount 50; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_NoMag_Devastator : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Empty_Devastator : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Fill_Devastator : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Mag_NukeLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_NoMag_NukeLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Empty_NukeLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Fill_NukeLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Mag_HellishMissileLauncher : Inventory { Default { Inventory.MaxAmount 6; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_NoMag_HellishMissileLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Empty_HellishMissileLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Fill_HellishMissileLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Mag_Minigun : Inventory { Default { Inventory.MaxAmount 200; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_NoMag_Minigun : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Empty_Minigun : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Fill_Minigun : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Lent_Flamethrower2 : Inventory { Default { Inventory.MaxAmount 999; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Lent_Machinegun : Inventory { Default { Inventory.MaxAmount 999; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Lent_Unmaker : Inventory { Default { Inventory.MaxAmount 999; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Lent_Minigun : Inventory { Default { Inventory.MaxAmount 999; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Pouch_Flamethrower2 : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Pouch_Machinegun : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Pouch_Unmaker : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Pouch_Minigun : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Lent_MG42 : Inventory { Default { Inventory.MaxAmount 999; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Pouch_MG42 : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Lent_IncendiaryLauncher : Inventory { Default { Inventory.MaxAmount 999; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Pouch_IncendiaryLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Lent_Devastator : Inventory { Default { Inventory.MaxAmount 999; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Pouch_Devastator : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Lent_NukeLauncher : Inventory { Default { Inventory.MaxAmount 999; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Pouch_NukeLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Lent_HellishMissileLauncher : Inventory { Default { Inventory.MaxAmount 999; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_Pouch_HellishMissileLauncher : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }

// r5 lane rev-unmaker (owner 20:47): what the HUD shows (SBARINFO.rsq, tools/hud/make_sbarinfo.py), set by RSQ_Counters.Hud
class RSQ_HudMag : Inventory { Default { Inventory.MaxAmount 0x7fffffff; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_HudRes : Inventory { Default { Inventory.MaxAmount 0x7fffffff; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_HudHasMag : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_HudMagOff : Inventory { Default { Inventory.MaxAmount 0x7fffffff; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }
class RSQ_HudHasMagOff : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }

// 2.0.5e: the off-hand Minigun's Reload gives this (DECORATE.rsqdualmg): its magazine tops up (RSQ_Counters.OffFill)
class RSQ_OffFillMinigun : RSR_Call
{
	override void Called(PlayerPawn mo, RSR_State s)
	{
		RSQ_Counters.OffFill(mo);
	}
}

// 2.0.6c: the off-hand Flamethrower's Reload gives this (DECORATE.rsqdualfl RSQ_Off_Flamethrower2): its canister, RSQ_GasOff,
// tops up from the Gas pouch the two hands share (RSQ_Counters.OffFillGun)
// 3.0.6.3: the off-hand MG42's and Machinegun's Reload give these (DECORATE.rsqxdual): their magazine tops up from Clip2
class RSQ_OffFillMG42 : RSR_Call
{
	override void Called(PlayerPawn mo, RSR_State s)
	{
		RSQ_Counters.OffFillGun(mo, 'MG42AmmoOff', 'Clip2', 'RSQ_Lent_MG42', RSQ_Counters.GUN_MG42, 100);
	}
}
class RSQ_OffFillMachinegun : RSR_Call
{
	override void Called(PlayerPawn mo, RSR_State s)
	{
		RSQ_Counters.OffFillGun(mo, 'MachinegunAmmoOff', 'Clip2', 'RSQ_Lent_Machinegun', RSQ_Counters.GUN_MG, 100);
	}
}

class RSQ_OffFillFlamethrower2 : RSR_Call
{
	override void Called(PlayerPawn mo, RSR_State s)
	{
		RSQ_Counters.OffFillGun(mo, 'RSQ_GasOff', 'Gas', 'RSQ_Lent_Flamethrower2', RSQ_Counters.GUN_FLAMER, 100);
	}
}
