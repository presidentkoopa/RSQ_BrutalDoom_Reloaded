// RS VR fists (2026-10-16, owner): one fist per hand, and they never change hands.
//   main hand   BD22's fists weapon (Melee_Attacks). Ermac's fist is drawn on it (hands.zs). With RSQ Melee loaded
//               (3.0.5.4): RSQ Melee's own main-hand fist, RSQ_Glove, in its place (RSQ_Fists.TakeOver below).
//   off hand    our off-hand weapon (RSQ_Hands, "Hands"): a fist whenever it is free. It is
//               also what does the immersive reloads, so the main gun keeps reloading by hand.
// Neither fist can be moved to the other hand (WEAPON.NOHANDSWITCH).
// 2026-12-12 (owner: "STRIP BD22 VR's own punch ... RSQ Melee owns them"): THE VR PUNCH IS GONE FROM THIS PACK (it was
// RSQ_FistHand below, rsq_punch / rsq_punch_use, the VR Punching row). With RSQ Melee loaded a swung fist punches there
// (club.zs RSQML_BDPunch, the same numbers); without it a swing punches nothing. Kept here: the fists stay in their hands,
// No Trigger Punch (RSQ_NoTrigPunch), and the punch RECORD the LegenDoom mode reads (Record / Lookup: RSQ Melee's punch and
// this pack's chainsaw cut write it, rsvr/yield.zs RSVR_MeleeService).
class RSQ_Fists : EventHandler
{
	// 2.0.4a (LD mode, owner round 4: "fist legendaries on both fists", "damage scaled by swing speed"): every punch
	// thrown with an arm is recorded here for a few tics: the strike, the hand (0 main, 1 off) and the swing's speed in
	// m/s. Read by zscript/rsld (handler.zs StrikeHand, ld_g7_fx.zs Swing); nothing else changes.
	Array<Actor> recA;
	Array<int> recHand, recTic;
	Array<double> recMps;

	static RSQ_Fists Get() { return RSQ_Fists(RSQBV_CvKeep.Handler("RSQ_Fists")); }
	static void Record(Actor strike, int hand, double mps)
	{
		let f = Get();
		if (!f || !strike) return;
		for (int i = f.recA.Size() - 1; i >= 0; i--)
			if (!f.recA[i] || level.maptime - f.recTic[i] > 35) { f.recA.Delete(i); f.recHand.Delete(i); f.recTic.Delete(i); f.recMps.Delete(i); }
		// 3.0.5.4: an inflictor that lands punch after punch (RSQ Melee's glove, rsld/handler.zs MeleePunch) keeps one record,
		// its latest
		int k = f.recA.Find(strike);
		if (k < f.recA.Size()) { f.recHand[k] = hand; f.recTic[k] = level.maptime; f.recMps[k] = mps; return; }
		f.recA.Push(strike); f.recHand.Push(hand); f.recTic.Push(level.maptime); f.recMps.Push(mps);
	}
	// the recorded punch of a strike: its hand (-1 not an arm's punch) and swing speed (m/s)
	static int, double Lookup(Actor strike)
	{
		let f = Get();
		if (!f || !strike) return -1, 0;
		int i = f.recA.Find(strike);
		if (i >= f.recA.Size()) return -1, 0;
		return f.recHand[i], f.recMps[i];
	}

	static clearscope Class<Actor> Cls(Name n) { class<Actor> c = n; return c; }

	// map units a tic a fist's strike flies (it lives 2 tics): the LegenDoom mode's test punch (ld_g7_fx.zs TestPunch)
	const REACH = 16.0;

	// 3.0.5.4 MELEE'S HANDS ARE THE FISTS (owner 2026-12-14: "melee needs to take over from bd22 and legendoompatch needs to
	// be aware of it"; "fists are fists"). With RSQ Melee loaded and saying so by name (RSQML_Service "fists": 1; without
	// Melee, or from an older Melee that answers 0, BD22's fists stay as they were), BD22's fists weapon (Melee_Attacks,
	// every BD22 class's start item) leaves the inventory and RSQ Melee's main-hand fist (RSQ_Glove, "Melee Hands", slot 1)
	// is the main hand's fist: one pair of fists in the slots and on the wheel. Melee_Attacks leaves the hand first (the
	// glove is raised in its place) and the inventory once it is out of the hand; any given later (a new game's start
	// items, a respawn, a pickup) goes the same way. The off hand keeps this pack's RSQ_Hands: the free off fist, the hands
	// on the guns and the hand reloads. Nothing is linked: the glove is found by its class name.
	static bool MeleeFists()
	{
		let ml = RSVR_Lookup.Find("RSQML_Service").Next();
		return ml && ml.GetInt("fists", "", 0, 0, null) == 1;
	}
	// the main hand's fist this player owns: BD22's fists weapon, else RSQ Melee's glove (the empty main hand of
	// rsq/dual.zs EmptyHandOf, the out-of-grenades fist of rsg/grenade.zs, the LegenDoom mode's Fists slot)
	static clearscope Weapon MainFist(Actor mo)
	{
		if (!mo)
			return null;
		class<Inventory> mc = (class<Inventory>)(Cls('Melee_Attacks'));
		let w = mc ? Weapon(mo.FindInventory(mc)) : null;
		if (w)
			return w;
		class<Inventory> gc = (class<Inventory>)(Cls('RSQ_Glove'));
		return gc ? Weapon(mo.FindInventory(gc)) : null;
	}
	static void TakeOver(PlayerPawn mo)
	{
		let p = mo.player;
		if (!p || p.playerstate != PST_LIVE || mo.health <= 0)
			return;
		class<Inventory> gc = (class<Inventory>)(Cls('RSQ_Glove'));
		if (!gc)
			return;
		if (!mo.FindInventory(gc))
			mo.GiveInventory(gc, 1);
		let g = Weapon(mo.FindInventory(gc));
		class<Inventory> mc = (class<Inventory>)(Cls('Melee_Attacks'));
		let fw = mc ? Weapon(mo.FindInventory(mc)) : null;
		if (!g || !fw)
			return;
		if (p.PendingWeapon == fw)
			p.PendingWeapon = g;
		if (p.ReadyWeapon == fw)
		{
			// BD22's fists in the hand: the glove comes up in their place (the fists' own Ready lowers them)
			if (p.PendingWeapon == WP_NOCHANGE || p.PendingWeapon == null)
				p.PendingWeapon = g;
			return;
		}
		if (p.OffhandWeapon == fw)
			return;
		mo.RemoveInventory(fw);
		fw.Destroy();
		if (RSQ.PlayerInt(mo, 'rsq_switch_log', 0) > 0)
			Console.Printf("RSQ fists t%d: RSQ Melee's hands are the fists (BD22's Melee_Attacks taken)", mo.Level.maptime);
	}

	override void WorldTick()
	{
		bool melee = MeleeFists();
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo)
				continue;
			let mo = players[n].mo;
			if (melee)
				TakeOver(mo);

			// the fists weapon stays in the main hand
			class<Inventory> mc = (class<Inventory>)(Cls('Melee_Attacks'));
			let fw = mc ? Weapon(mo.FindInventory(mc)) : null;
			if (fw)
				fw.bNoHandSwitch = true;

			// 2.0.3y "No Trigger Punch" (owner 11-06): the button swallower rides on the player (RSQ_NoTrigPunch below)
			if (!mo.FindInventory('RSQ_NoTrigPunch'))
				mo.GiveInventory('RSQ_NoTrigPunch', 1);
		}
	}
}

// 2026-12-12: the old VR punch, one per hand (RSQ_Fists held two per player). A game saved before held them by this class
// name (a level's event handlers and the objects they point at are written into the save by name; a missing class fails
// the load), so the name stays, empty; its old fields are skipped on load. Nothing makes one now.
class RSQ_FistHand play {}

// 2.0.3y NO TRIGGER PUNCH (owner 11-06: "in bd my hands animate a punch, which isn't good... i just don't need the
// swinging fist automatically, when i swing it myself"; he chose "Nothing (option, on)"). rsq_no_trigger_punch, on, in VR:
// BD22's fists (Melee_Attacks, brutal22test6 actors/Weapons/Melee.dec, not redefined here) throw no canned punch on the
// trigger or alt fire. Read from Melee.dec: Fire is the jab (Hold -> Jab; a long hold -> LeftCrossHold; PSeq combos to
// RedoJab / LeftCross / Upper) and AltFire is the cross (A_Recoil(-2) -> Cross). Both spend at least two tics on their
// wind-up frames before the swing sound and the MeleeStrike, so when the fists' layer has just gone into the Fire
// sequence or the Cross sequence, it is put straight back to Ready (DoEffect runs after the player's think, the same tic).
// The buttons themselves are untouched (every mod still reads them), and so is everything else they do on the fists:
// Fire and AltFire with a grabbed enemy, a barrel, a fatality trophy, a Lost Soul or a fatality pending (GoFatality)
// jump to THEIR states (throw, shield, eat...), which this never touches. Punches you throw with your arm are untouched
// (RSQ Melee's punch; 2026-12-12: this pack's own VR punch is gone).
class RSQ_NoTrigPunch : Inventory
{
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET }
	override void DoEffect()
	{
		Super.DoEffect();
		let mo = PlayerPawn(Owner);
		if (!mo || !mo.player)
			return;
		let p = mo.player;
		let w = p.ReadyWeapon;
		if (!w || w.GetClassName() != 'Melee_Attacks' || !RSVR_VRHand.InVR(mo)
			|| RSQ.PlayerInt(mo, 'rsq_no_trigger_punch', 1) == 0)
			return;
		let psp = p.FindPSprite(PSP_WEAPON);
		if (!psp || !psp.CurState)
			return;
		State f = w.FindState('Fire');
		State c = w.FindState('Cross');
		if (!(f && Actor.InStateSequence(psp.CurState, f)) && !(c && Actor.InStateSequence(psp.CurState, c)))
			return;
		State r = w.FindState('Ready');
		if (!r)
			return;
		p.SetPsprite(PSP_WEAPON, r);
		psp = p.FindPSprite(PSP_WEAPON);
		if (psp)
		{
			psp.x = 0;
			psp.y = WEAPONTOP;	// Fire's wind-up moved the layer (OffSet 0, 38)
		}
		p.refire = 0;
		if (RSQ.PlayerInt(mo, 'rsq_switch_log', 0) > 0)
			Console.Printf("RSQ no trigger punch t%d: BD22's canned punch stopped", mo.Level.maptime);
	}
}
