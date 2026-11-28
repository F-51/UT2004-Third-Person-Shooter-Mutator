class SV_AssaultRifle extends AssaultRifle
    CacheExempt;

var float PrimaryFireInterval;

replication
{
    reliable if (Role == ROLE_Authority && bNetOwner)
        PrimaryFireInterval;
}

simulated function WeaponTick(float DeltaTime)
{
    Super.WeaponTick(DeltaTime);
    if (FireMode[0] == None)
        return;

    // The stock pickup adjusts FireRate on the server. Match that interval
    // for the owner's predicted shots, including any berserk adjustment.
    if (Role == ROLE_Authority)
    {
        if (PrimaryFireInterval != FireMode[0].FireRate)
        {
            PrimaryFireInterval = FireMode[0].FireRate;
            NetUpdateTime = Level.TimeSeconds - 1.0;
        }
    }
    else if (PrimaryFireInterval > 0.0 && FireMode[0].FireRate != PrimaryFireInterval)
        FireMode[0].FireRate = PrimaryFireInterval;
}

defaultproperties
{
    FireModeClass(0)=class'SV_AssaultFire'
    FireModeClass(1)=class'SV_AssaultGrenade'
    AttachmentClass=class'SV_AssaultAttachment'
    PickupClass=class'SV_AssaultRiflePickup'
}
