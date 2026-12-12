// THE OLD DOOR LIFT, as empty shells (2026-12-12). Doors lifted by hand moved to RSQ Melee (owner decision: "door lift
// moves to RSQ Melee -- ONE copy, in Melee"; RSQ_UBQSeries Melee/zscript/rsqml/door.zs). This pack's copy
// (rsvr/door.zs, 2.0.3f, ported from RSQ Distance Grab) is gone: load RSQ Melee to lift doors with BD22 VR.
// RSVR_Door was a level handler and RSVR_DoorVoice an actor, so a game saved with them holds their class names (a
// level's handlers and actors are written into the save by name; a missing class fails the load). These keep such a
// save loading. Their old fields are skipped on load. Nothing registers or spawns them now and they do nothing.
class RSVR_Door : EventHandler {}
// A door's voice saved mid-lift: its looping sound is stopped and it goes on its first tic (the door it was lifting is
// left where it hangs; Use opens or closes it as any door).
class RSVR_DoorVoice : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		RenderStyle "None";
		Radius 1; Height 1;
	}
	override void Tick() { A_StopSound(CHAN_BODY); Destroy(); }
	States { Spawn: TNT1 A -1; Stop; }
}
