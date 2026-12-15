// 3.0.5.4 THE VR KICK (owner 2026-12-14 17:18: "our kick attack has to hide the hand and weapon, the kick comes up and
// down, check BD21 melee file"; 17:20: "i want a badass vr kick, the boot model should be enough it just needs to animate").
//
// BEFORE: BD22's kick (DEFAULTWEAPON.dec DoKick / AirKick / SlideAttack) turns the gun's own layer into the boot
// (KICK / 1ICK-3ICK, SLID / 1LID-3LID) and MODELDEF.bd.txt draws Boot.md3 on it. In VR every weapon layer hangs off a
// controller (QZD's RenderHUDModel puts a psprite model on GetWeaponTransform, the main or the off hand, and nowhere
// else), so the boot was drawn floating off the gun hand, turned with the controller, while the gun hand (RSQ_GunSide),
// the off hand (RSQ_Hands, or whatever the off hand held) stayed in view. With RSQ Melee's hands in the main hand
// (RSQ_Glove) the kick key did nothing: the kick lives inside BD22's weapons.
//
// NOW, in VR, like BD21's Melee_Attacks KickRight / KickLeft (the weapon is simply replaced by the boot for the kick):
//  - every weapon and hand layer is hidden for the kick: the player's render style is None while it lasts (the engine
//    skips each psprite whose style is None, hw_weapon.cpp GetWeaponRenderStyle, and every layer takes the player's
//    style unless it sets its own; none of ours or BD22's does). The style it had comes back when the kick ends.
//  - the boot is a world actor (RSQ_KickBoot, Boot.md3 at real size) placed every tic in front of and below the eyes
//    along the body's facing: it rises from below, snaps out at the tic the blow is thrown, overshoots, holds the
//    impact a moment and drops back out of view. Not on a controller.
//  - with RSQ Melee's hands in the main hand (found by class name, RSQ_Glove*, never linked) the kick key runs BD22's
//    kick from here: the same missiles at the same tics (KickAttack / SuperKickAttack, AirKickAttack /
//    SuperAirKickAttack, the slide's SlideAttack), the same sounds, quakes, recoil and freeze.
// Out of VR nothing changes: BD22's own boot layer is the kick, as before.

class RSQ_KickHid : RSVR_Token
{
	int oldStyle;		// the player's render style and alpha before the kick hid the layers
	double oldAlpha;
}

class RSQ_Kick : EventHandler
{
	enum EKickKind
	{
		KK_NONE = 0,
		KK_STRAIGHT = 1,
		KK_AIR = 2,
		KK_SLIDE = 3,
	};

	RSQ_KickBoot boot[MAXPLAYERS];
	int seen[MAXPLAYERS];		// the kick a layer showed last tic (KK_*)
	bool zoomWas[MAXPLAYERS];	// the kick key last tic (player.oldbuttons is already this tic's in WorldTick)
	int ownKind[MAXPLAYERS];	// RSQ Melee's hands: the kick run from here (KK_*), its tic, and the slide's ending
	int ownTic[MAXPLAYERS];
	int ownEnd[MAXPLAYERS];		// 0 sliding; 1 normal ending, 2 hit a wall, 3 let go of crouch: tics into it in ownTic

	transient Array<int> kickSpr, slideSpr;

	static clearscope Class<Actor> Cls(Name n) { class<Actor> c = n; return c; }

	void Sprites()
	{
		if (kickSpr.Size() > 0)
			return;
		static const Name ks[] = { 'KICK', '1ICK', '2ICK', '3ICK' };
		static const Name ss[] = { 'SLID', '1LID', '2LID', '3LID' };
		for (int i = 0; i < ks.Size(); i++)
			kickSpr.Push(Actor.GetSpriteIndex(ks[i]));
		for (int i = 0; i < ss.Size(); i++)
			slideSpr.Push(Actor.GetSpriteIndex(ss[i]));
	}

	// the kick a weapon layer shows: BD22's straight kick (KICK A-M, and the stomps on KICK J-T), its air kick
	// (KICK N-]) or its slide (SLID). The air kick is told apart only where it starts, in Spawn's caller.
	int LayerKick(PSprite ps)
	{
		if (!ps || !ps.CurState)
			return KK_NONE;
		int s = ps.Sprite;
		if (slideSpr.Find(s) < slideSpr.Size())
			return KK_SLIDE;
		if (kickSpr.Find(s) < kickSpr.Size())
			return ps.Frame >= 13 ? KK_AIR : KK_STRAIGHT;
		return KK_NONE;
	}

	static bool MeleeHands(Weapon w)
	{
		if (!w)
			return false;
		String n = w.GetClassName();
		return n.Left(9) ~== "RSQ_Glove" && !w.FindState("DoKick");
	}

	override void WorldTick()
	{
		Sprites();
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo)
			{
				if (boot[n]) boot[n].Destroy();
				continue;
			}
			let mo = players[n].mo;
			let p = mo.player;
			bool alive = p.playerstate == PST_LIVE && mo.health > 0;

			int main = LayerKick(p.FindPSprite(PSP_WEAPON));
			int off = LayerKick(p.FindPSprite(PSP_OFFHANDWEAPON));

			// RSQ Melee's hands: the kick key throws BD22's kick from here
			bool zoom = (p.cmd.buttons & BT_ZOOM) != 0;
			if (alive && zoom && !zoomWas[n] && ownKind[n] == KK_NONE && main == KK_NONE && off == KK_NONE && MeleeHands(p.ReadyWeapon))
			{
				ownKind[n] = mo.vel.z != 0 ? KK_AIR : (mo.Height < 50 || Has(mo, 'IsCrouching')) ? KK_SLIDE : KK_STRAIGHT;
				ownTic[n] = 0;
				ownEnd[n] = 0;
			}
			zoomWas[n] = zoom;
			if (ownKind[n] != KK_NONE)
			{
				if (!alive)
				{
					p.cheats &= ~CF_FROZEN;
					ownKind[n] = KK_NONE;
				}
				else
					OwnKick(n, mo);
			}

			// what is kicking now, and whether a slide is still sliding
			int now = main != KK_NONE ? main : off != KK_NONE ? off : ownKind[n];
			if (now == KK_SLIDE && ownKind[n] == KK_SLIDE && ownEnd[n] != 0)
				now = KK_NONE;	// our slide is getting up: the boot drops

			bool vr = RSVR_VRHand.InVR(mo) && alive;
			if (vr && now != KK_NONE)
			{
				if (seen[n] == KK_NONE)
				{
					if (boot[n])
						boot[n].Destroy();
					// an air kick is told by where it starts; once going, a straight kick stays one
					boot[n] = RSQ_KickBoot(Actor.Spawn('RSQ_KickBoot', mo.pos));
					if (boot[n])
					{
						boot[n].who = mo;
						boot[n].kickKind = now;
					}
				}
				if (boot[n])
					boot[n].held = true;
			}
			else if (boot[n])
			{
				boot[n].held = false;
				if (!vr)
					boot[n].Destroy();
			}
			seen[n] = now;

			Hide(mo, vr && (now != KK_NONE || boot[n] != null));
		}
	}

	// the weapon and hand layers out of sight while the boot is out (the player's style; see the top)
	static void Hide(PlayerPawn mo, bool on)
	{
		let tok = RSQ_KickHid(mo.FindInventory('RSQ_KickHid'));
		if (on)
		{
			if (tok)
				return;
			if (mo.FindInventory('PowerInvisibility', true) || mo.GetRenderStyle() == STYLE_None)
				return;		// a power-up or someone else owns the player's look: leave it
			mo.GiveInventory('RSQ_KickHid', 1);
			tok = RSQ_KickHid(mo.FindInventory('RSQ_KickHid'));
			if (!tok)
				return;
			tok.oldStyle = mo.GetRenderStyle();
			tok.oldAlpha = mo.Alpha;
			mo.A_SetRenderStyle(mo.Alpha, STYLE_None);
		}
		else if (tok)
		{
			if (mo.GetRenderStyle() == STYLE_None)
				mo.A_SetRenderStyle(tok.oldAlpha, tok.oldStyle);
			mo.RemoveInventory(tok);
			tok.Destroy();
		}
	}

	// BD22's projectile kick, as A_FireCustomMissile(type, 0, 0, 0, height) throws it from a weapon state
	static void Missile(PlayerPawn mo, Name type, double height)
	{
		let c = Cls(type);
		if (!c)
			return;
		FTranslatedLineTarget t;
		Actor misl, realmisl;
		[misl, realmisl] = mo.SpawnPlayerMissile(c, mo.angle, 0, 0, height, t, false, false, 0, mo.pitch);
		if (!misl)
			return;
		if (t.linetarget && !t.unlinked && misl.bSeekerMissile)
			misl.tracer = t.linetarget;
		// in VR the weapon's own kick flies from the gun controller along it (A_FireProjectile's AttackDir)
		if (mo.OverrideAttackPosDir && mo.player && mo.player.PlayInVR)
		{
			Vector3 dir = mo.AttackDir(misl, misl.Angle, misl.Pitch);
			misl.Angle = dir.x;
			misl.Vel3DFromAngle(misl.Speed, misl.Angle, dir.y);
		}
	}

	// A_Recoil(v): pushed back along the facing by v (forward when v is negative)
	static void Recoil(PlayerPawn mo, double v)
	{
		mo.Thrust(-v, mo.angle);
	}

	static void Give(PlayerPawn mo, Name n)
	{
		let c = (class<Inventory>)(Cls(n));
		if (c)
			mo.GiveInventory(c, 1);
	}

	static void Take(PlayerPawn mo, Name n)
	{
		let c = (class<Inventory>)(Cls(n));
		if (c)
			mo.TakeInventory(c, 1);
	}

	static bool Has(PlayerPawn mo, Name n)
	{
		let c = (class<Inventory>)(Cls(n));
		return c && mo.CountInv(c) > 0;
	}

	// one tic of the kick for RSQ Melee's hands: DEFAULTWEAPON.dec's DoKick, AirKick and SlideAttack, tic for tic
	void OwnKick(int n, PlayerPawn mo)
	{
		let p = mo.player;
		int t = ownTic[n];
		bool berserk = mo.FindInventory('PowerStrength', true) != null;
		bool done = false;
		if (ownKind[n] == KK_STRAIGHT)
		{
			// KICK A B C, the blow, D E E E E F G H I J, unfrozen, K L M
			if (t == 0)
			{
				mo.A_StartSound("Kick/Swing", 5);
				p.cheats |= CF_FROZEN;
			}
			else if (t == 3)
			{
				mo.A_Quake(2, 3, 0, 12, "");
				Missile(mo, berserk ? 'SuperKickAttack' : 'KickAttack', -7);
			}
			else if (t == 13)
				p.cheats &= ~CF_FROZEN;
			done = t >= 15;
		}
		else if (ownKind[n] == KK_AIR)
		{
			// Recoil -4, N O P Q, the blow, R R S T U V W X Y Z [ ]
			if (t == 0)
			{
				mo.A_StartSound("Kick/Swing", 5);
				Recoil(mo, -4);
			}
			else if (t == 4)
			{
				mo.A_Quake(4, 3, 0, 12, "");
				Missile(mo, berserk ? 'SuperAirKickAttack' : 'AirKickAttack', -31);
			}
			done = t >= 15;
		}
		else if (ownKind[n] == KK_SLIDE)
		{
			if (ownEnd[n] == 0)
			{
				if (t == 0)
				{
					Give(mo, 'InAction');
					p.cheats |= CF_FROZEN;
					Recoil(mo, -12);
					mo.A_StartSound("Kick/SlideStart", 5);
					mo.A_Quake(4, 10, 0, 12, "");
				}
				else if (t >= 3)
				{
					// thirteen tics of sliding blows, as long as the crouch is held and nothing stops the slide
					int k = t - 3;
					if (k == 6)
						mo.A_Quake(2, 10, 0, 12, "");
					Missile(mo, 'SlideAttack', 10);
					Recoil(mo, k >= 12 ? -1 : -2);
					int fin = 0;
					if (k >= 1 && Has(mo, 'KickHasHit'))
						fin = 2;
					else if (!Has(mo, 'IsCrouching'))
						fin = 3;
					else if (k >= 12)
					{
						Take(mo, 'KickHasHit');
						fin = 1;
					}
					if (fin != 0)
					{
						ownEnd[n] = fin;
						Take(mo, 'InAction');
						mo.A_Quake(0, 2, 0, 12, "");
						if (fin == 2)
						{
							mo.vel = (0, 0, 0);	// A_Stop
							p.vel = (0, 0);
						}
						else
							mo.A_StartSound("Kick/SlideStop", 5);
						ownTic[n] = 0;
						return;
					}
				}
			}
			else
			{
				// getting up: D D F G H I J (normal, a wall) or K L M N (crouch let go)
				int len = ownEnd[n] == 3 ? 4 : 7;
				if (t >= len - 1)
				{
					if (ownEnd[n] == 2)
						Take(mo, 'KickHasHit');
					done = true;
				}
			}
		}
		if (done)
		{
			p.cheats &= ~CF_FROZEN;
			ownKind[n] = KK_NONE;
			ownEnd[n] = 0;
			return;
		}
		ownTic[n]++;
	}
}

// THE BOOT. Boot.md3 (BD21's, models/bd/Boot) at real size: its frames are in centimetres, scaled by MODELDEF.rsqkick to
// map units at vr_vunits_per_meter 34. Placed every tic along the body's facing from the real eyes (RSVR_VRHand.EyeZ);
// it thinks after its player has moved (spawned later, so later in the thinker list), so it keeps up with a run.
class RSQ_KickBoot : Actor
{
	PlayerPawn who;
	int kickKind;	// RSQ_Kick.KK_*
	bool held;		// the kick is still showing (a slide holds the boot out until it ends)
	int bootTic;
	int dropAt;		// a slide: the tic the drop began, -1 before

	// Boot.md3 frames 10-18 (KICK A-I here): the boot rising and turning its sole to the front. The centre of each
	// frame's box, cm (forward, up): placing a frame puts this point where the path says.
	const MODEL_SCALE = 0.34;	// MODELDEF.rsqkick Scale: Boot.md3's centimetres to map units at 34 a metre
	static const double CF[] = { 37.2, 40.05, 43.75, 46.75, 48.0, 46.3, 44.5, 53.85, 54.65 };
	static const double CU[] = { -37.35, -35.15, -31.15, -25.0, -14.75, -3.65, 4.35, 7.15, 4.25 };

	// THE PATHS, one row a tic: the boot's centre in cm from the eyes (forward, up) and its Boot.md3 frame (10-18).
	// Straight: up from below (3 tics, KICK A B C), the snap out on the tic the blow is thrown, an overshoot, a held
	// impact, and down out of sight.
	static const double SF[] = { 28, 38, 46, 82, 100, 93, 91, 89, 82, 70, 58, 49, 42, 37, 34, 32 };
	static const double SU[] = { -128, -102, -82, -63, -58, -61, -61, -63, -68, -78, -92, -108, -126, -146, -166, -186 };
	static const int SM[] = { 10, 11, 12, 16, 17, 17, 17, 17, 16, 14, 13, 12, 11, 10, 10, 10 };
	// Air: a longer wind-up (N O P Q) and a lower, harder stamp out (AirKickAttack aims 31 below)
	static const double AF[] = { 28, 38, 46, 52, 90, 106, 100, 98, 96, 86, 72, 60, 50, 42, 36, 32 };
	static const double AU[] = { -128, -112, -100, -94, -86, -82, -85, -86, -88, -95, -106, -120, -136, -154, -172, -190 };
	static const int AM[] = { 10, 11, 12, 13, 16, 17, 17, 17, 17, 16, 14, 13, 12, 11, 10, 10 };
	// Slide: out low in front (A B C), held there shaking while it slides; the drop is the straight kick's tail
	static const double LF[] = { 34, 52, 70 };
	static const double LU[] = { -125, -112, -100 };
	static const int LM[] = { 12, 14, 16 };

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+INTERPOLATEANGLES
		Radius 2;
		Height 4;
		RenderStyle "Normal";
	}

	override void BeginPlay()
	{
		Super.BeginPlay();
		dropAt = -1;
	}

	override void Tick()
	{
		if (!who || !who.player || who.health <= 0)
		{
			Destroy();
			return;
		}
		double f, u;
		int m;
		if (kickKind == RSQ_Kick.KK_SLIDE)
		{
			if (bootTic < LF.Size())
			{
				f = LF[bootTic]; u = LU[bootTic]; m = LM[bootTic];
			}
			else if (held && dropAt < 0)
			{
				// sliding: the sole out in front, juddering over the floor
				f = 76 + ((bootTic & 1) ? 2.0 : -1.0);
				u = -98 + ((bootTic & 2) ? 1.5 : -1.5);
				m = 17;
			}
			else
			{
				if (dropAt < 0)
					dropAt = bootTic;
				int k = 8 + (bootTic - dropAt);	// the straight kick's way down
				if (k >= SF.Size())
				{
					Destroy();
					return;
				}
				f = SF[k]; u = SU[k]; m = SM[k];
			}
		}
		else
		{
			bool air = kickKind == RSQ_Kick.KK_AIR;
			int len = air ? AF.Size() : SF.Size();
			if (bootTic >= len)
			{
				Destroy();
				return;
			}
			f = air ? AF[bootTic] : SF[bootTic];
			u = air ? AU[bootTic] : SU[bootTic];
			m = air ? AM[bootTic] : SM[bootTic];
		}
		Place(f, u, m);
		bootTic++;
	}

	// put frame m's centre (f, u) cm from the eyes along the body's facing, 10 cm to the right (the kicking foot)
	void Place(double f, double u, int m)
	{
		int k = clamp(m - 10, 0, CF.Size() - 1);
		double ps = who.Level.pixelstretch;
		if (ps <= 0)
			ps = 1.2;
		let cv = CVar.FindCVar('vr_vunits_per_meter');
		double vu = cv ? cv.GetFloat() : 34;
		if (vu <= 0)
			vu = 34;
		double s = vu / 100.0;		// the path: real centimetres at this player's scale
		double ms = MODEL_SCALE;		// the mesh: MODELDEF.rsqkick's Scale
		double eye = RSVR_VRHand.EyeZ(who, vu, ps);
		double df = f * s - CF[k] * ms;
		double dl = -10.0 * s;
		double du = (u * s - CU[k] * ms) / ps;	// heights in map units are taller by the pixel stretch (the mesh is squashed to match)
		Vector2 fw = AngleToVector(who.angle);
		Vector2 lf = AngleToVector(who.angle + 90);
		Vector3 to = (who.pos.x + fw.x * df + lf.x * dl, who.pos.y + fw.y * df + lf.y * dl, eye + du);
		SetOrigin(to, bootTic > 0);
		angle = who.angle;
		pitch = 0;
		roll = 0;
		if (bootTic == 0)
			ClearInterpolation();
		State st = FindState("Pose");
		for (int i = 0; i < k && st; i++)
			st = st.NextState;
		if (st && st != CurState)
			SetState(st);
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Pose:
		KICK ABCDEFGHI -1;
		Stop;
	}
}
