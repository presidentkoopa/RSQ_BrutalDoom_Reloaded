// THE GUN AS A CLUB AND THE VR PUNCH ARE RSQ MELEE'S (2026-12-12, owner: "STRIP BD22 VR's own punch, butt strike and pistol
// whip -- RSQ Melee owns them"). 2.0.4u moved them to RSQ Melee (RSQ_UBQSeries Melee/zscript/rsqml/club.zs, ported line for
// line) and kept this pack's own copies for play without RSQ Melee. Those copies are gone now:
//   the butt strike   melee.zs RSVR_Hand kinds RIFLEBUTT..MG42BUTT (rsq_butt, rsq_butt_speed, rsvr_butt_fwd)
//   the pistol whip   melee.zs RSVR_Hand kinds PISTOL, REVOLVER, either hand (rsq_pistol_whip, rsq_whip_speed, rsvr_melee_down)
//   the VR punch      rsq/fists.zs RSQ_FistHand (rsq_punch, rsq_punch_use; the VR Punching row)
// Without RSQ Melee no gun clubs and no fist punches by a swing here; Brutal Doom's own melee (the kick, the fists' trigger
// punch when No Trigger Punch is off) is untouched.
// Stays here, as each weapon's own attack: the axe (swing and throw), the Dragonslayer, the chainsaw. Also stays: the
// Melee Hit Flash (melee.zs WorldThingDamaged: it draws on any player's MeleeStrike / KickAttack hit, RSQ Melee's too),
// No Trigger Punch (fists.zs RSQ_NoTrigPunch), and the off hand's fist weapon RSQ_Hands (it does the immersive reloads).
//
// WHAT RSQ MELEE ASKS OF THIS PACK BY NAME (none of it linked), kept so RSQ Melee and its LegenDoom mode behave as before:
//   the class RSVR_MeleeYield exists   RSQ Melee's club.zs RSQML_Club.On(): this pack hands the butt strike, the pistol
//                                      whip and the VR punch over, so RSQ Melee does them (with RSVR_MeleeHandler and
//                                      Brutal Doom's BrutalWeapon). Without this class RSQ Melee would think an older
//                                      BD22 VR Reloaded is loaded that strikes by itself, and stand its own club down.
//   GetInt("punch.record", "", hand, mps, strike)   RSVR_MeleeService below: RSQ Melee's port of the VR punch records its
//                                      strike as the old punch did (hand 0 main / 1 off, the swing in m/s), so the
//                                      LegenDoom mode's fist effects read it (rsld handler.zs StrikeHand, ld_g7_fx.zs Swing).
// (RSQ Melee's RSQML_Service "owns" "club" / "punch" is no longer asked: there is nothing here to stand down.)
class RSVR_MeleeYield play
{
	// 2.0.4u-3.0.4.x asked RSQ Melee here whether it did the club and the punch. Kept as the name RSQ Melee looks for, and
	// so a caller of the old functions still compiles: this pack does neither now, whoever is loaded.
	static bool Club(PlayerPawn mo) { return true; }
	static bool Punch(PlayerPawn mo) { return true; }
}

class RSVR_MeleeService : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "punch.record")
		{
			let a = Actor(objectArg);
			if (!a) return 0;
			RSQ_Fists.Record(a, intArg, doubleArg);
			return 1;
		}
		return 0;
	}
}
