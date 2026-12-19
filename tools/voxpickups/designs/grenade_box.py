# BD22's GrenadeBox / HandGrenades (sprite GRND H): BD22 draws it as one grenade, without the ring showing.
import grenade


def build():
    return grenade.build(flip=True, ring=False)
