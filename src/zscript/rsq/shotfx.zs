// shotfx.zs (BD 2.0, owner 2026-10-27 20:02): the Dakka look of "True Bullets: On" (2.0.2: was its own
// option "Shot Tracers: Off / Dakka"; owner r3 item 39: True Bullets On = our rounds with the Dakka look, Off = stock BD22).
//
// The shot look of Dakka by ijon (github.com/0dot0repeating/dakka, WTFPL), ported from its DECORATE
// and ACS to ZScript, with its own sprites (DPUF A-E, renamed RSDP here so the two packs can load
// together). Nothing of BD22 is replaced: its puffs, blood, decals, DecorativeTracers stay; this adds.
//
//   THE TRACER   acs/dakka_tracers.h "Dakka_Tracer_Client": additive dots every 12 units from the gun
//                to the puff (density 0 = 12.0), revealed at 256 units a tic (dakka_cl_tracerspeed 256),
//                each dot's alpha the fraction of that tic's 256 units it sits at. A dot is
//                decorate/main/puffs.dec DakkaTracer: scale 0.4 + a*0.1, alpha 0.4 + a*0.1 additive,
//                then every tic 0.1 smaller and 0.1 fainter until gone.
//                Dakka starts it 12 units ahead of the eye; here it starts at the DRAWN MUZZLE
//                (RSQ_Muzzle.Where), so in VR it leaves the barrel you are holding.
//   THE IMPACT   puffs.dec DakkaPuff: by surface (FloorHit: within 8 of the floor, CeilingHit: within 8
//                of the ceiling, else WallHit), one DakkaBulletSpark and three DakkaBulletSpark2 with
//                Dakka's velocity ranges, thrown back toward the shooter (the puff's angle), plus the
//                DPUF A B C D puff (BulletPuff style: translucent 0.5).
//
// HITSCAN mode: on WorldHitscanFired, the tracer runs muzzle -> where the shot landed.
// BULLET mode (playerrounds.zs): the round IS a Dakka shotgun tracer (owner 20:09): its head is the DPUF A
// dot and it lays Dakka's dots behind itself each tic, at its own speed, whatever this option says. With the
// option on, its delivered hitscan also draws the last stretch and the impact. Rails are not traced (the
// Railgun is a railgun); the Ruger is a rifle and always gets one tracer, see IsRuger.
//
// QUEST BUDGET (not in Dakka, which is a PC mod): live dots and sparks are capped. Past the cap a dot
// or spark is simply not spawned. Melee hitscans (LAF_ISMELEEATTACK, a melee weapon held) draw nothing.
//
// sv_rsq_true_bullets (default On) is a server cvar: the sparks are real (bouncing) actors and use playsim random
// numbers (stream rsqdk), so every machine must make the same choice.

// 2026-12-12 code read: THE DOTS ARE ENGINE PARTICLES NOW (owner: "make them cheap"; they were the pack's largest spawn
// source, one Actor per 12 units of every shot's flight). Each dot was this Actor: spawned, linked into its sector, and run
// through a scripted state every tic for its six tics. A particle (LevelLocals.SpawnParticle, RSQ_ShotFX.PutDot) is flown,
// faded, shrunk and removed by the engine itself: no actor, no script per tic. The look is the actor's as it really drew:
// its Spawn state's action never ran (the first state of Spawn runs its action only with NoDelay), so every dot showed at
// the default Scale 0.5 / Alpha 0.5 additive, bright, then 0.1 smaller and 0.1 fainter a tic until gone; a0 changed nothing.
// This class stays only so a game saved with dots in flight still loads (an actor in a save is written by its class name);
// nothing spawns it now, and one restored from a save fades out as before.
class RSQ_DakkaDot : Actor
{
	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +DONTSPLASH; +NOTRIGGER; +FORCEXYBILLBOARD; +NOTELEPORT;
		Radius 0; Height 0;
		RenderStyle "Add";
		Alpha 0.5;
		Scale 0.5;
	}

	double a0;	// (kept for the save: it never changed the look)

	States
	{
	Spawn:
		RSDP A 1 Bright;
	Fade:
		RSDP A 1 Bright { A_SetScale(scale.x - 0.1); A_FadeOut(0.1); if (scale.x <= 0) Destroy(); }
		Loop;
	}
}

class RSQ_DakkaSpark : Actor
{
	Default
	{
		Radius 1; Height 1;
		Projectile;
		-NOGRAVITY;
		+THRUACTORS;
		BounceType "Doom"; +FORCEXYBILLBOARD; +DONTSPLASH; +NOTRIGGER; +NOTELEPORT;
		Gravity 0.5;
		BounceFactor 0.1;
		Damage 0;
		RenderStyle "Add";
		Scale 0.25;
	}

	override void OnDestroy()
	{
		RSQ_ShotFX.Count(0, -1);
		Super.OnDestroy();
	}

	States
	{
	Spawn:
		RSDP A 105 Bright;
		Stop;
	Death:
		TNT1 A 0;
		Stop;
	}
}

class RSQ_DakkaSpark2 : RSQ_DakkaSpark
{
	Default { Scale 0.5; }
}

// DakkaPuff's own sprite run (BulletPuff style), after the impact: DPUF AB 4 bright, CD 2
class RSQ_DakkaPuff : Actor
{
	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +DONTSPLASH; +NOTRIGGER; +FORCEXYBILLBOARD; +NOTELEPORT;
		Radius 0; Height 0;
		RenderStyle "Translucent";
		Alpha 0.5;
	}
	States
	{
	Spawn:
		RSDP AB 4 Bright;
		RSDP CD 2;
		Stop;
	}
}

// One tracer being revealed, muzzle to hit, at Dakka's 256 units a tic.
class RSQ_DakkaLine : Thinker
{
	Vector3 from, dir;
	double dist, step, tic, gap;

	const DENSITY = 12.0;	// dakka_cl_tracerdensity 0
	const SPEED = 256.0;	// dakka_cl_tracerspeed default

	static void Draw(Vector3 a, Vector3 b)
	{
		Vector3 d = b - a;
		double len = d.Length();
		if (len < 1)
			return;
		let l = new('RSQ_DakkaLine');
		l.ChangeStatNum(STAT_USER + 7);
		l.from = a;
		l.dir = d / len;
		l.dist = len;
		l.gap = RSQ_ShotFX.Gap();	// 2.0.6i: "Bullet Dot Spacing" (12 = as before)
		l.step = (len % l.gap) / 2;	// Dakka: startPoint = mod(dist, density) / 2
		l.tic = l.step;
		l.Tick();	// the first tic's stretch now, as Dakka's script runs inside the shot
	}

	override void Tick()
	{
		// code read 2026-12-14: the handler and the cap once a tic, not once a dot
		let h = RSQ_ShotFX.Get();
		int cap = RSQ_ShotFX.Cap();
		while (step < dist)
		{
			RSQ_ShotFX.PutDot(from + dir * step, tic / SPEED, cap, h);
			step += gap;
			tic += gap;
			if (tic >= SPEED)
			{
				tic -= SPEED * int(tic / SPEED);
				return;	// the rest next tic
			}
		}
		Destroy();
	}
}

class RSQ_ShotFX : EventHandler
{
	const MAX_DOTS = 600;
	const MAX_SPARKS = 96;

	int dots, sparks;	// (dots: unused since the dots are particles; dotN / dotAt count them)
	// 2026-12-12 code read: the dots are particles (RSQ_DakkaDot above), which tell nobody when they go, so the cap counts
	// them by the tic they were made: every dot lives DOT_LIFE tics, so the live ones are those of the last DOT_LIFE tics
	const DOT_LIFE = 6;
	int dotN[8], dotAt[8];
	transient TextureID dotTex;
	transient bool dotTexSet;

	// 2.0.6i (owner 12-05): two sliders, both defaulting to exactly what came before; they only change how many dots are
	// drawn. Server settings (they were playsim actors then; since 2026-12-12 they are particles, PutDot).
	static double Gap()	// units between a tracer's dots: 12 (Dakka's own) to 48
	{
		let cv = CVar.FindCVar('sv_rsq_tb_spacing');
		return cv ? clamp(cv.GetFloat(), 12.0, 48.0) : 12.0;
	}
	static int Cap()	// most dots alive at once: 600 as before, 100 to 600
	{
		let cv = CVar.FindCVar('sv_rsq_tb_maxdots');
		return cv ? clamp(cv.GetInt(), 100, MAX_DOTS) : MAX_DOTS;
	}

	// 2.0.6i (owner 12-05: "why do we fire a second projectile"): with True Bullets on, BD22's own DecorativeTracer (a
	// small tracer model the guns fire beside every shot, Tracers.dec, with its own random angle and 12 units lower) was
	// a second little bullet next to our round. Only the player's guns and the Mech fire it. True Bullets On: it spawns as
	// RSQ_NoTracer, which is gone before it is drawn; Off: BD22's own look, untouched. Replaced at the spawn itself, so it
	// never exists for a tic (hiding or removing it after the spawn left it on screen for one frame).
	override void CheckReplacement(ReplaceEvent e)
	{
		if (e.Replacee && e.Replacee.GetClassName() == 'DecorativeTracer' && !e.Replacement && On())	// by name: a DECORATE class
			e.Replacement = 'RSQ_NoTracer';
	}

	static bool On()
	{
		let cv = CVar.FindCVar('sv_rsq_true_bullets');	// "True Bullets: On / Off": one switch for the rounds and their look
		return cv && cv.GetBool();
	}

	static RSQ_ShotFX Get()
	{
		return RSQ_ShotFX(EventHandler.Find('RSQ_ShotFX'));
	}

	static void Count(int d, int s)
	{
		let h = Get();
		if (!h)
			return;
		h.dots = max(0, h.dots + d);
		h.sparks = max(0, h.sparks + s);
	}

	static void PutDot(Vector3 at, double a, int cap = MAX_DOTS, RSQ_ShotFX h = null)
	{
		if (!h)
			h = Get();
		if (!h)
			return;
		// the live dots: those made in the last DOT_LIFE tics (slot by tic, a slot of an older tic is empty)
		int now = level.maptime;
		int slot = now % 8;
		if (h.dotAt[slot] != now)
		{
			h.dotAt[slot] = now;
			h.dotN[slot] = 0;
		}
		int live = 0;
		for (int k = 0; k < 8; k++)
			if (now - h.dotAt[k] < DOT_LIFE)
				live += h.dotN[k];
		if (live >= cap)
			return;
		if (!h.dotTexSet)
		{
			h.dotTex = TexMan.CheckForTexture("RSDPA0", TexMan.Type_Sprite);
			h.dotTexSet = true;
		}
		// 2026-12-12 code read: a particle, not an actor (RSQ_DakkaDot above). The dot as it drew: additive, bright, alpha
		// 0.5 and 0.1 fainter a tic; RSDP A (5x5) at scale 0.5 and 0.1 smaller a tic, gone after its fifth step. A textured
		// particle is a square 2 x size x 2.5/7 / sqrt(pixelstretch) wide (hw_sprites.cpp ProcessParticle), so size DOT_SIZE
		// draws it 2.5 units wide, the sprite's 5 x 0.5.
		FSpawnParticleParams p;
		p.color1 = 0xFFFFFFFF;
		p.texture = h.dotTex;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.lifetime = DOT_LIFE;
		p.size = DOT_SIZE;
		p.sizestep = -DOT_SIZE / 5.0;
		p.pos = at;
		p.vel = (0, 0, 0);
		p.accel = (0, 0, 0);
		p.startalpha = 0.5;
		p.fadestep = 0.1;
		p.startroll = 0;
		p.rollvel = 0;
		p.rollacc = 0;
		level.SpawnParticle(p);
		h.dotN[slot]++;
	}
	const DOT_SIZE = 3.83;	// 2.5 / (2 x 2.5 / 7 / sqrt(1.2))

	// The round's own stretch this tic (playerrounds.zs, Bullet mode): Dakka's dots at the round's speed.
	// The round only exists with True Bullets On, and this IS how it looks (owner, 20:09:
	// "dakka has shotgun visuals that [I] want as our bullets").
	static void RoundStep(Vector3 a, Vector3 b, double speed, out double carry)
	{
		Vector3 d = b - a;
		double len = d.Length();
		if (len < 0.01)
			return;
		Vector3 u = d / len;
		double s = carry, g = Gap();
		int cap = Cap();
		let h = Get();
		while (s < len)
		{
			PutDot(a + u * s, s / max(speed, 1.0), cap, h);
			s += g;
		}
		carry = s - len;
	}

	// 2.0.5c: the hand that fired (an off-hand gun's shots are shots while the main hand holds fists or an axe)
	static bool Melee(Actor who, int flags, bool off = false)
	{
		return (flags & LAF_ISMELEEATTACK) || RSQ_Ballistics.MeleeHand(who, off);
	}

	// where the player's shot visibly starts: the drawn muzzle, else where the engine started it
	static Vector3 Start(PlayerPawn mo, Vector3 engine)
	{
		Vector3 at; bool ok;
		[at, ok] = RSQ_Muzzle.Where(mo);
		return ok ? at : engine;
	}

	int rugerTic[MAXPLAYERS * 2];	// 2.0.5c: level.maptime + 1 of the Ruger tracer drawn, per player PER HAND

	// THE RUGER (owner 20:05: our mesh is a sniper rifle, and the mesh wins). BD22's Sniper fires three
	// hitscans and two rails on one tic (actors/Weapons/Sniper.dec:261-266): a 50 point-blank ShotgunPuff
	// (range 500), two 50 SniperPuff "penetration" shots (range 15000), a damage-0 Gray "trail effect only"
	// rail (now commented out: no beam) and the 30-damage piercing rail (range 500, colour None: invisible).
	// It is drawn as ONE bullet: the Dakka tracer of the first SniperPuff shot each tic (True Bullets On).
	// With True Bullets Off, Sniper.dec fires BD22's own gray trail rail instead.
	// 2.0.5c: of one hand (it was always the main hand's gun, so the off gun's shots were judged as the main gun's: an
	// off-hand gun beside a main-hand Ruger lost its tracer and its impact, and an off-hand Ruger drew all three of its traces)
	static bool IsRuger(Actor who, bool off = false)
	{
		if (!who || !who.player)
			return false;
		let w = off ? who.player.OffhandWeapon : who.player.ReadyWeapon;
		return w && w.GetClassName() == 'Sniper';
	}

	override void WorldHitscanFired(WorldEvent e)
	{
		if (!e.Thing || !On())
			return;	// True Bullets Off: BD22's own hitscan look, no Dakka effect at all (the Ruger included)
		let rnd = RSQ_PlayerRound(e.Thing);
		Actor shooter = rnd ? rnd.target : e.Thing;
		// 2.0.5c: which hand fired it: the round remembers (its delivery carries no hand flag), a hitscan says
		bool off = rnd ? rnd.offHand : (e.AttackLineFlags & LAF_ISOFFHAND) != 0;
		if (!shooter || !shooter.player || Melee(shooter, e.AttackLineFlags, off))
			return;
		if (IsRuger(shooter, off))
		{
			Name pn = e.Inflictor ? e.Inflictor.GetClassName() : (rnd && rnd.puffType ? rnd.puffType.GetClassName() : 'None');
			if (pn != 'SniperPuff' && pn != 'SniperPuffDM')
				return;
			// one a tic per hand (Bullet mode: the round already drew its flight; the impact only, once)
			int k = clamp(shooter.PlayerNumber(), 0, MAXPLAYERS - 1) * 2 + (off ? 1 : 0);
			if (rugerTic[k] == level.maptime + 1)
				return;
			rugerTic[k] = level.maptime + 1;
			RSQ_DakkaLine.Draw(e.AttackPos, e.DamagePosition);
			Impact(e.DamagePosition, e.AttackPos);
			return;
		}
		// a hitscan starts at the muzzle already (muzzle.zs re-fires it from there) or, off the muzzle
		// table, at the controller; the round's delivery starts at the round
		RSQ_DakkaLine.Draw(e.AttackPos, e.DamagePosition);
		Impact(e.DamagePosition, e.AttackPos);
	}

	// DakkaPuff's spawn states: which surface, then one Spark and three Spark2 at Dakka's speeds,
	// thrown along the puff's angle (back toward the shooter), and the DPUF puff itself.
	void Impact(Vector3 at, Vector3 from)
	{
		let sec = level.PointInSector(at.xy);
		double fz = sec ? sec.floorplane.ZatPoint(at.xy) : at.z - 100;
		double cz = sec ? sec.ceilingplane.ZatPoint(at.xy) : at.z + 100;
		if (sec && sec.GetTexture(Sector.ceiling) == skyflatnum && cz - at.z < 8)
			return;	// into the sky: nothing to spark off
		Vector3 back = from - at;
		double ang = VectorAngle(back.x, back.y);
		Actor.Spawn('RSQ_DakkaPuff', at);
		if (at.z - fz < 8)
		{	// FloorHit
			Spark('RSQ_DakkaSpark', at, ang, 0, frandom[rsqdk](10.0, 16.0), frandom[rsqdk](-5.0, 5.0), frandom[rsqdk](2.5, 10.0));
			for (int i = 0; i < 3; i++)
				Spark('RSQ_DakkaSpark2', at, ang, 0, frandom[rsqdk](4.0, 14.0), frandom[rsqdk](-3.0, 3.0), frandom[rsqdk](0.5, 4.0));
		}
		else if (cz - at.z < 8)
		{	// CeilingHit
			Spark('RSQ_DakkaSpark', at, ang, -4, frandom[rsqdk](10.0, 32.0), frandom[rsqdk](-5.0, 5.0), -frandom[rsqdk](1.5, 12.0));
			for (int i = 0; i < 3; i++)
				Spark('RSQ_DakkaSpark2', at, ang, -4, frandom[rsqdk](4.0, 24.0), frandom[rsqdk](-3.0, 3.0), -frandom[rsqdk](0.5, 8.0));
		}
		else
		{	// WallHit
			Spark('RSQ_DakkaSpark', at, ang, -4, frandom[rsqdk](3.0, 8.0), frandom[rsqdk](-3.0, 3.0), -frandom[rsqdk](-6.0, 6.0));
			for (int i = 0; i < 3; i++)
				Spark('RSQ_DakkaSpark2', at, ang, -4, frandom[rsqdk](2.0, 6.0), frandom[rsqdk](-2.0, 2.0), -frandom[rsqdk](-4.0, 4.0));
		}
	}

	// A_SpawnItemEx's frame: x forward along the angle, y to the side
	void Spark(class<Actor> cls, Vector3 at, double ang, double zofs, double vx, double vy, double vz)
	{
		if (sparks >= MAX_SPARKS)
			return;
		let s = Actor.Spawn(cls, at + (0, 0, zofs));
		if (!s)
			return;
		double c = cos(ang), n = sin(ang);
		s.vel = (vx * c + vy * n, vx * n - vy * c, vz);
		sparks++;
	}
}

// 2.0.6i: what BD22's DecorativeTracer becomes with True Bullets on: nothing, gone on its first state.
class RSQ_NoTracer : Actor
{
	Default { +NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +NOTELEPORT; Radius 0; Height 0; RenderStyle "None"; }
	States { Spawn: TNT1 A 0; Stop; }
}
