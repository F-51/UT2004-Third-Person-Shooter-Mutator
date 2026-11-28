class SV_LinkBeamStartFlash extends LinkMuzFlashBeam3rd;

event PreSpawned()
{
    local float Size;
    local LinkBeamEffect Beam;

    Size = default.mSizeRange[0] * class'SV_Player'.default.HRLinkFlashScale;
    Beam = LinkBeamEffect(Owner);
    if (Beam != None)
        Size *= 1.0 + 0.5 * class'LinkFire'.default.LinkScale[Min(Beam.Links, 5)];
    mSizeRange[0] = Size;
    mSizeRange[1] = Size;
    Super.PreSpawned();
}

defaultproperties
{
    bCallPreSpawn=True
}
