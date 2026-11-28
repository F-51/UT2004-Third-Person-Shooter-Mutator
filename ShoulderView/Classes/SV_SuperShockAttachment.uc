class SV_SuperShockAttachment extends SV_ShockAttachment;

simulated event Tick(float DeltaTime)
{
    local Material TeamSkin;

    Super.Tick(DeltaTime);
    if (Level.NetMode == NM_DedicatedServer || Instigator == None)
        return;
    if (Instigator.PlayerReplicationInfo != None && Instigator.PlayerReplicationInfo.Team != None
        && Instigator.PlayerReplicationInfo.Team.TeamIndex == 1)
        TeamSkin = FinalBlend'UT2004Weapons.Shaders.BlueShockFinal';
    else
        TeamSkin = FinalBlend'UT2004Weapons.Shaders.RedShockFinal';
    if (Skins[1] != TeamSkin)
        Skins[1] = TeamSkin;
}

simulated event ThirdPersonEffects()
{
    FiringMode = 0;
    Super.ThirdPersonEffects();
    if (FlashCount > 0 && Level.NetMode != NM_DedicatedServer && Level.DetailMode != DM_Low
        && Instigator != None && SuperShockRifle(Instigator.Weapon) != None)
        class'SV_LocalShockFlash'.static.PlayFor(Instigator.Weapon);
}

defaultproperties
{
    Skins(1)=FinalBlend'UT2004Weapons.Shaders.RedShockFinal'
}
