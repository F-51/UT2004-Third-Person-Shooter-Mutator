class SV_RocketLauncher extends RocketLauncher
    CacheExempt;

simulated function PlayLoad(bool bFull)
{
    Super.PlayLoad(bFull);
    if (!bFull && SV_RocketAttachment(ThirdPersonActor) != None)
        SV_RocketAttachment(ThirdPersonActor).StartReload();
}

simulated function PlayFiring(bool bPlunge)
{
    Super.PlayFiring(bPlunge);
    if (bPlunge && SV_RocketAttachment(ThirdPersonActor) != None)
        SV_RocketAttachment(ThirdPersonActor).StartReload();
}

simulated function IncrementFlashCount(int Mode)
{
    Super.IncrementFlashCount(Mode);
    if (Role == ROLE_Authority && !Instigator.IsLocallyControlled()
        && SV_RocketAttachment(ThirdPersonActor) != None
        && (Mode == 0 || FireMode[1].Load >= RocketMultiFire(FireMode[1]).MaxLoad))
    {
        SV_RocketAttachment(ThirdPersonActor).StartReload();
    }
}

defaultproperties
{
    AttachmentClass=class'SV_RocketAttachment'
    FireModeClass(0)=class'SV_RocketFire'
    FireModeClass(1)=class'SV_RocketMultiFire'
    PickupClass=class'SV_RocketPickup'
}
