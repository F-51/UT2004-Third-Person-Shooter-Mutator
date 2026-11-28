class SV_SniperRifle extends SniperRifle
    CacheExempt;

replication
{
    reliable if (Role < ROLE_Authority)
        ServerStartShoulderBeam;
}

simulated event ClientStartFire(int Mode)
{
    local SV_Player PC;
    local int Pitch, Yaw;
    local float Distance, Side, ViewTime, EyeOffset;

    if (Mode == 0 && Role < ROLE_Authority && Instigator != None)
        PC = SV_Player(Instigator.Controller);
    if (PC == None || !PC.GetLocalShotView(Pitch, Yaw, Distance, Side, ViewTime, EyeOffset))
    {
        Super.ClientStartFire(Mode);
        return;
    }

    if (!PC.IsInState('GameEnded') && !PC.IsInState('RoundEnded') && StartFire(Mode))
        ServerStartShoulderBeam(Pitch, Yaw, Distance, Side, ViewTime, EyeOffset);
}

function ServerStartShoulderBeam(int Pitch, int Yaw, float Distance, float Side, float ViewTime, float EyeOffset)
{
    local SV_Player PC;

    if (Instigator != None)
        PC = SV_Player(Instigator.Controller);
    if (PC != None)
        PC.RecordBeamView(self, Pitch, Yaw, Distance, Side, ViewTime, EyeOffset);
    Super.ServerStartFire(0);
}

defaultproperties
{
    FireModeClass(0)=class'SV_SniperFire'
    AttachmentClass=class'SV_SniperAttachment'
    PickupClass=class'SV_SniperPickup'
}
