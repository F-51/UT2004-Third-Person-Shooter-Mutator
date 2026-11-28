class SV_LightningBolt extends NewLightningBolt;

var bool bFixedOrigin;

replication
{
    reliable if (Role == ROLE_Authority && bNetInitial)
        bFixedOrigin;
}

simulated function bool MoveToThirdPersonMuzzle()
{
    local xPawn Shooter;
    local SV_Player PC;
    local SV_SniperAttachment Attachment;
    local vector Tip;

    Shooter = xPawn(Instigator);
    if (Shooter == None || Shooter.IsFirstPerson())
        return false;

    PC = SV_Player(Level.GetLocalPlayerController());
    if (PC != None && PC.HiddenShoulderMuzzle(Shooter, Tip))
        return SetLocation(Tip);

    Attachment = SV_SniperAttachment(Shooter.WeaponAttachment);
    if (Attachment == None || Attachment.Base != Shooter)
    {
        if (Shooter.Weapon != None)
            Attachment = SV_SniperAttachment(Shooter.Weapon.ThirdPersonActor);
        if (Attachment == None || Attachment.Base != Shooter)
            foreach Shooter.BasedActors(class'SV_SniperAttachment', Attachment)
                break;
    }
    if (Attachment == None || Attachment.Base != Shooter || Attachment.Mesh == None)
        return false;

    Attachment.BoneRefresh();
    Tip = Attachment.GetTipLocation();
    if (VSize(Tip - Shooter.Location) > 128.0 || VSize(Tip - Attachment.Location) <= 1.0)
        return false;

    return SetLocation(Tip);
}

simulated function PostBeginPlay()
{
    local SV_SniperFire Fire;

    if (Role == ROLE_Authority && Instigator != None && Instigator.Weapon != None)
        Fire = SV_SniperFire(Instigator.Weapon.GetFireMode(0));
    if (Fire != None && Fire.bUseShotMuzzle)
    {
        bFixedOrigin = true;
        Fire.bUseShotMuzzle = false;
        SetLocation(Fire.ShotMuzzle);
    }
    else if (Role == ROLE_Authority && Level.NetMode != NM_DedicatedServer)
        MoveToThirdPersonMuzzle();
    Super.PostBeginPlay();
}

simulated function PostNetBeginPlay()
{
    if (!bFixedOrigin && !MoveToThirdPersonMuzzle())
        Super.PostNetBeginPlay();
}

defaultproperties
{
    bSkipActorPropertyReplication=False
}
