"""gen_off_more.py (3.0.6.3) -> src/DECORATE.rsqxdual, src/MODELDEF.rsqxdual, and the five copies' Gun Card blocks in
src/MODELDEF.rsqgc / src/RSQGCOFF.rsq

Owner 2026-12-19: "give dual for machine gun, mg42, sniper, rocket, grenadelauncher". Five off-hand copies, made the way every
copy is (DECORATE.rsqdual; tools/dual_minigun, tools/dual_flamer): the gun itself, renamed, its own magazine, the off hand
only. Generated from each gun's own .dec, so it fires, spreads and hits exactly as the gun does.

Magazine guns (BD22 keeps the magazine in AmmoType2): the Sniper (xm21Ammo, 11), the Rocket Launcher (RocketRounds, 6), the
Grenade Launcher (GLAmmo, 1). As gen_dual.py made the first eleven: the states whole, the magazine renamed to the copy's own
(...Off), each muzzle glow spawned with SXF_SETTRACER (muzzle.zs: the off hand's), the reload key's jump guarded so the off
hand never takes the main hand's Reload token. Per-hand chamber tokens are renamed too (the 2.0.5u Shotgun lesson: a shared
one let the hand that fired first decide the other's shot): the Sniper's SniperReloadToken, the Grenade Launcher's GLLoaded
and GLReloadToken (dual.zs SwapMags moves GLLoaded with the round). The hand reload (RSR_*/RSB_*) stays in the states: in the
off hand it is refused (the off hand holds the gun) and BD22's own reload runs, as on the off-hand Rifle.

Counter guns (counters.zs REAL magazine over a shared reserve): the MG42 and the Machinegun (Clip2, 100 each). As the
Minigun's copy (gen_off_minigun.py): the hand-reload states go; each shot takes one from the copy's own magazine
(MG42AmmoOff / MachinegunAmmoOff) instead of FBF_USEAMMO (which would spend the shared pouch and read as a main-hand shot in
counters.zs RealTick), an empty magazine sends it to Ready; its Reload tops the magazine up from the pouch
(RSQ_OffFillMG42 / RSQ_OffFillMachinegun, counters.zs OffFillGun) at the hand reload's drum sounds. The Machinegun's
under-barrel launcher keeps its own tokens per hand (RFGLoadedOff, FiredMGGrenadeOff): off VR it fires from rockets as the
gun's; in VR its round is loaded by hand (rsr_m203.zs), which only the main hand's launcher takes, so the off hand's clicks dry.

Model blocks: each gun's blocks from MODELDEF.bd.txt, .rsqdual, .rsr, .rsm, .rsb under the copy's class (as the off-hand
Rifle's in MODELDEF.rsqoff). Run from the repo root: python tools/dual_more/gen_off_more.py"""
import os, re
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, 'src')
rd = lambda p: open(os.path.join(SRC, p), encoding='latin-1').read()
wr = lambda p, s: open(os.path.join(SRC, p), 'w', encoding='latin-1', newline='\n').write(s)

GUNS = [
    # class, file, end marker, kind, ammo1, magazine (main), copy magazine, cap, tag, token renames
    ('Sniper', 'Sniper.dec', 'ACTOR PuristSniper', 'mag', 'SniperAmmo', 'xm21Ammo', 'xm21AmmoOff', 11, 'Off-hand Sniper',
     {'SniperReloadToken': 'SniperReloadTokenOff'}),
    ('Rocket_Launcher', 'RocketLauncher.dec', 'ACTOR PuristRocket_Launcher', 'mag', 'AmmoRocket', 'RocketRounds', 'RocketRoundsOff', 6,
     'Off-hand Rocket Launcher', {}),
    ('GrenadeLauncher', 'GrenadeLaunch.dec', 'ACTOR PuristGrenadeLauncher', 'mag', 'AmmoRocket', 'GLAmmo', 'GLAmmoOff', 1,
     'Off-hand Grenade Launcher', {'GLLoaded': 'GLLoadedOff', 'GLReloadToken': 'GLReloadTokenOff'}),
    ('MG42', 'MG42.dec', 'ACTOR PuristMG42', 'counter', 'Clip2', None, 'MG42AmmoOff', 100, 'Off-hand MG42', {}),
    ('Machinegun', 'Machinegun.dec', None, 'counter', 'Clip2', None, 'MachinegunAmmoOff', 100, 'Off-hand Machinegun',
     {'RFGLoaded': 'RFGLoadedOff', 'FiredMGGrenade': 'FiredMGGrenadeOff', 'RSM_KindLoaded': 'RSM_KindLoadedOff'}),
]

RELOAD_KEY = re.compile(r'A_JumpIfInventory\("Reloading",\s*1,\s*"Reload"\)')
GUARDED = 'A_JumpIf(OverlayID() != 1000000 && CountInv("Reloading") > 0, "Reload")'
MUZZLE = re.compile(r'A_SpawnItemEx\("(PlayerMuzzle\d)",\s*([^,()]+),\s*([^,()]+),\s*([^,()]+)\)')


def states_of(cls, fn, end):
    dec = rd('actors/Weapons/' + fn)
    i = re.search(r'(?m)^ACTOR %s\s*:\s*BrutalWeapon' % cls, dec).start()
    j = dec.index(end) if end else len(dec)
    body = dec[i:j].rstrip()
    st = body.index('\tStates\n\t{')
    s = body[st:]
    assert s.endswith('}'), cls
    return s


def rename(s, old, new):
    return re.sub(r'"%s"' % old, '"%s"' % new, s, flags=re.I)


def common(s, renames):
    for o, n in renames.items():
        s = rename(s, o, n)
    s = RELOAD_KEY.sub(GUARDED, s)
    s = MUZZLE.sub(r'A_SpawnItemEx("\1",\2,\3,\4,0,0,0,0,SXF_SETTRACER)', s)
    return s


def mag_copy(cls, fn, end, ammo1, mag, off, renames):
    s = states_of(cls, fn, end)
    n = len(re.findall(r'"%s"' % mag, s, flags=re.I))
    s = rename(s, mag, off)
    s = common(s, renames)
    assert n > 0 and not re.search(r'"%s"' % mag, s, flags=re.I)
    return s, n


def counter_copy(cls, fn, end, off, renames):
    s = states_of(cls, fn, end)
    # the hand-reload states go (the posefix rsr block at the top, and the Machinegun's own Reload)
    a = s.index('\t// posefix rsr (1.97)')
    b = s.index('\tKickFlash:') if cls == 'MG42' else s.index('\tSpawn:')
    s = s[:a] + s[b:]
    if cls == 'Machinegun':
        a = s.index('\t\tReload:\n'); b = s.index('\t\t// 1.97 rsm (zscript/rsr/rsr_m203.zs)')
        s = s[:a] + s[b:]
    out = []
    lines = s.split('\n')
    takes = 0
    for k, ln in enumerate(lines):
        if 'RSQ_Empty_%s' % cls in ln:
            nxt = lines[k + 1] if k + 1 < len(lines) else ''
            if 'A_FireBullets' in nxt:
                out.append('\t\t"####" "#" 0 A_JumpIf(CountInv("%s") < 1, "Ready")\t// this hand\'s magazine is empty' % off)
                out.append('\t\t"####" "#" 0 A_TakeInventory("%s", 1)\t// the shot\'s round, from this hand\'s magazine' % off)
                takes += 1
            continue
        out.append(ln)
    s = '\n'.join(out)
    s = re.sub(r'\s*\|\s*FBF_USEAMMO', '', s)
    s = re.sub(r'A_JumpIfNoAmmo\("(\w+)"\)', r'A_JumpIf(CountInv("%s") < 1, "\1")' % off, s)
    s = common(s, renames)
    for bad in ('FBF_USEAMMO', 'JumpIfNoAmmo', 'RSR_', 'RSQ_Empty', 'RSQ_NoMag', 'RSQ_Fill_', 'RSQ_Pouch', 'RSQ_Mag_'):
        assert bad not in re.sub(r'//[^\n]*', '', s), (cls, bad)
    reload = '''	Reload:		// gen_off_more.py: the magazine tops up from the pouch (zscript/rsq/counters.zs OffFillGun)
		"####" "#" 0 A_TakeInventory("Reloading", 1)
		"####" "#" 0 A_JumpIfInventory("%(off)s", 0, "Ready")	// full
		"####" "#" 0 A_JumpIf(CountInv("Clip2") - CountInv("RSQ_Lent_%(cls)s") > 0, "RSQ_OffFill")	// rounds in the pouch (the main gun's lent rounds are its own)
		Goto Ready	// nothing in the pouch
	RSQ_OffFill:
		"####" "#" 0 A_PlaySound("rsr/drumout", 5)
		"####" "#" 10 A_WeaponReady(WRF_NOFIRE | WRF_NOBOB)
		"####" "#" 0 A_GiveInventory("RSQ_OffFill%(cls)s", 1)
		"####" "#" 0 A_PlaySound("rsr/drumin", 5)
		"####" "#" 8 A_WeaponReady(WRF_NOFIRE | WRF_NOBOB)
		Goto Ready
''' % {'off': off, 'cls': cls}
    s = s.replace('\tStates\n\t{\n', '\tStates\n\t{\n' + reload, 1)
    return s, takes


dec_out = ['// 3.0.6.3 GENERATED by tools/dual_more/gen_off_more.py from each gun\'s actors/Weapons/*.dec. Do not edit by hand.\n'
           '// The off-hand copies of the Sniper, Rocket Launcher, Grenade Launcher, MG42 and Machinegun (owner 2026-12-19: "give\n'
           '// dual for machine gun, mg42, sniper, rocket, grenadelauncher"). See the script\'s header for every change.\n']
report = []
for cls, fn, end, kind, ammo1, mag, off, cap, tag, ren in GUNS:
    if kind == 'mag':
        s, n = mag_copy(cls, fn, end, ammo1, mag, off, ren)
        report.append('%s: %d magazine uses renamed' % (cls, n))
    else:
        s, n = counter_copy(cls, fn, end, off, ren)
        report.append('%s: %d shots from the copy\'s magazine' % (cls, n))
        assert n > 0
    dec_out.append('''ACTOR %(off)s : Ammo
{
	Inventory.Amount 0
	Inventory.MaxAmount %(cap)d
	Ammo.BackpackAmount 0
	Ammo.BackpackMaxAmount %(cap)d
	+INVENTORY.IGNORESKILL
}

ACTOR RSQ_Off_%(cls)s : %(cls)s
{
	Tag "%(tag)s"
	Weapon.AmmoGive1 0
	Weapon.AmmoGive2 0
	Weapon.SelectionOrder 99999
	+WEAPON.OFFHANDWEAPON
	-WEAPON.NOHANDSWITCH	// it passes between hands; in the main hand it becomes its gun (dual.zs Hands)
	+WEAPON.CHEATNOTWEAPON

	Weapon.AmmoType1 "%(ammo1)s"
	Weapon.AmmoType2 "%(off)s"
%(use2)s	-INVENTORY.UNDROPPABLE
''' % {'off': off, 'cap': cap, 'cls': cls, 'tag': tag, 'ammo1': ammo1,
       'use2': '\tWeapon.AmmoUse2 0\n' if kind == 'counter' else ''} + s + '\n')
    # per-hand tokens the renames introduced
    for o, n in ren.items():
        if n.startswith('RSM_'):
            continue		# DECORATE.rsm defines the RSM_ ones
        dec_out.append('ACTOR %s : bd_Token {}	// BD22\'s %s (Tokens.dec), the off hand\'s own\n' % (n, o))
dec_out = '\n'.join(dec_out)
wr('DECORATE.rsqxdual', dec_out)

# the model blocks
blocks = []
for cls, *_ in GUNS:
    nb = 0
    for f in ('MODELDEF.bd.txt', 'MODELDEF.rsqdual', 'MODELDEF.rsr', 'MODELDEF.rsm', 'MODELDEF.rsb'):
        txt = rd(f)
        for m in re.finditer(r'(?m)^Model %s\s*\n\{.*?\n\}' % cls, txt, flags=re.S):
            blocks.append('// from %s\n' % f + re.sub(r'^Model %s' % cls, 'Model RSQ_Off_%s' % cls, m.group(0)))
            nb += 1
    report.append('%s: %d model blocks' % (cls, nb))
wr('MODELDEF.rsqxdual', '// 3.0.6.3 GENERATED by tools/dual_more/gen_off_more.py: the off-hand copies use their gun\'s own model blocks.\n\n'
   + '\n\n'.join(blocks) + '\n')

# the Gun Card blocks (once), after the off-hand Flamethrower's, and the off-hand list
gc = rd('MODELDEF.rsqgc')
off = rd('RSQGCOFF.rsq')
for cls, *_ in GUNS:
    if re.search(r'(?m)^Model RSQ_Off_%s\b' % cls, gc):
        continue
    src = [m.group(0) for m in re.finditer(r'(?m)^Model %s\s*\n\{.*?\n\}' % cls, gc, flags=re.S)]
    assert len(src) == 38, (cls, len(src))
    last = list(re.finditer(r'(?m)^Model RSQ_Off_\w+\s*\n\{.*?\n\}', gc, flags=re.S))[-1]
    gc = gc[:last.end()] + '\n\n' + '\n\n'.join(re.sub(r'^Model %s' % cls, 'Model RSQ_Off_%s' % cls, x) for x in src) + gc[last.end():]
    if not re.search(r'(?m)^RSQ_Off_%s$' % cls, off):
        lines = off.split('\n')
        k = max(i for i, l in enumerate(lines) if l.startswith('RSQ_Off_'))
        lines.insert(k + 1, 'RSQ_Off_%s' % cls)
        off = '\n'.join(lines)
    report.append('%s: Gun Card blocks added' % cls)
wr('MODELDEF.rsqgc', gc)
wr('RSQGCOFF.rsq', off)
print('\n'.join(report))
