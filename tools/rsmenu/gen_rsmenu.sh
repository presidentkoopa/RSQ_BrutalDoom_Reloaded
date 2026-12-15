#!/bin/sh
# gen_rsmenu.sh -- writes this repo's copy of the RSQ series' menu template under its own prefix.
# rsmenu_template.zs is a copy of the RSQ UBQ Series' tools/rsmenu/rsmenu_template.zs (the tooltip panel, <P>_TipMenu).
# To take a newer template: copy the series' file over rsmenu_template.zs, then run this. Never edit the stamped copy.
# Prefix RSQBV (BD22 VR): no class of this repo or of the series starts with it.
H="$(cd "$(dirname "$0")/../.." && pwd)"
T="$H/tools/rsmenu/rsmenu_template.zs"
gen() {   # <prefix> <path in this repo>
	mkdir -p "$(dirname "$H/$2")"
	sed "s/@P@/$1/g" "$T" > "$H/$2" && echo "wrote $2 ($1)"
}
gen RSQBV  src/zscript/rsq/rsmenu.zs
