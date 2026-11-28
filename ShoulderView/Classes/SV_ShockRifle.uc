class SV_ShockRifle extends ShockRifle
    CacheExempt;

replication
{
    reliable if (Role < ROLE_Authority)
        ServerStartShoulderShot;
}

simulated event ClientStartFire(int Mode)
{
    local SV_Player PC;
    local int Pitch, Yaw;
    local float Distance, Side, ViewTime, EyeOffset;

    if ((Mode == 0 || Mode == 1) && Role < ROLE_Authority && Instigator != None)
        PC = SV_Player(Instigator.Controller);
    if (PC == None || !PC.GetLocalShotView(Pitch, Yaw, Distance, Side, ViewTime, EyeOffset))
    {
        Super.ClientStartFire(Mode);
        return;
    }

    if (!PC.IsInState('GameEnded') && !PC.IsInState('RoundEnded') && StartFire(Mode))
        ServerStartShoulderShot(Mode, Pitch, Yaw, Distance, Side, ViewTime, EyeOffset);
}

function ServerStartShoulderShot(byte Mode, int Pitch, int Yaw, float Distance, float Side, float ViewTime, float EyeOffset)
{
    local SV_Player PC;

    if (Mode > 1)
        return;
    if (Instigator != None)
        PC = SV_Player(Instigator.Controller);
    if (PC != None)
    {
        if (Mode == 0)
            PC.RecordBeamView(self, Pitch, Yaw, Distance, Side, ViewTime, EyeOffset);
        else
            PC.RecordShoulderAim(Pitch, Yaw, Distance, Side, ViewTime, EyeOffset);
    }
    Super.ServerStartFire(Mode);
}

defaultproperties
{
    FireModeClass(0)=class'SV_ShockBeamFire'
    PickupClass=class'SV_ShockPickup'
    AttachmentClass=class'SV_ShockAttachment'
}
