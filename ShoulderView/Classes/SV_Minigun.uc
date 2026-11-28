class SV_Minigun extends Minigun
    CacheExempt;

simulated function UpdateRoll(float DeltaTime, float Speed, int Mode)
{
    local MinigunFire Fire;
    local SV_MinigunAttachment Attachment;
    local float TargetSpeed;

    Super.UpdateRoll(DeltaTime, Speed, Mode);

    if (Role != ROLE_Authority || Mode != CurrentMode)
        return;

    Attachment = SV_MinigunAttachment(ThirdPersonActor);
    if (Attachment == None)
        return;

    Fire = MinigunFire(FireMode[Mode]);
    if (Fire.IsInState('WindUp') || Fire.IsInState('FireLoop'))
        TargetSpeed = Fire.MaxRollSpeed;
    Attachment.SetBarrelSpin(TargetSpeed, Fire.MaxRollSpeed / Fire.WindUpTime);
}

simulated function ReturnToIdle()
{
    local SV_MinigunAttachment Attachment;

    Super.ReturnToIdle();
    if (Role == ROLE_Authority)
    {
        Attachment = SV_MinigunAttachment(ThirdPersonActor);
        if (Attachment != None)
            Attachment.SetBarrelSpin(0.0, Attachment.BarrelAcceleration);
    }
}

defaultproperties
{
	PickupClass=Class'ThirdPersonShooter.SV_MinigunPickup'
	AttachmentClass=Class'ThirdPersonShooter.SV_MinigunAttachment'
}
