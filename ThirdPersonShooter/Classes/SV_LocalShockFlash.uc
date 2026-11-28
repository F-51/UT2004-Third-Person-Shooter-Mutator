class SV_LocalShockFlash extends ShockBeamMuzFlash;

var ShockAttachment MuzzleAttachment;

static simulated function PlayFor(Weapon W)
{
    local SV_Player PC;
    local ShockAttachment Attachment;
    local SV_LocalShockFlash Flash;
    local float Duration, Scale;
    local rotator Direction;
    local vector Muzzle;
    local bool bHiddenMuzzle;

    local Pawn Instigator;

    Instigator = W.Instigator;
    if (Instigator == None || !Instigator.IsLocallyControlled() || Instigator.IsFirstPerson())
        return;
    PC = SV_Player(Instigator.Controller);
    if (PC == None || PC.Pawn != Instigator || PC.ViewTarget != Instigator || !PC.bBehindView)
        return;

    bHiddenMuzzle = PC.HiddenShoulderMuzzle(Instigator, Muzzle);
    if (!bHiddenMuzzle)
    {
        if (xPawn(Instigator) != None)
            Attachment = ShockAttachment(xPawn(Instigator).WeaponAttachment);
        if (Attachment == None)
            Attachment = ShockAttachment(W.ThirdPersonActor);
        if (Attachment == None || Attachment.bHidden)
            return;
        if (Attachment.Mesh == SkeletalMesh'ThirdPersonShooter.ClassicShockRifle_3rd')
            Attachment.BoneRefresh();
        Muzzle = Attachment.GetTipLocation();
    }

    Direction = PC.Rotation;
    Direction.Roll = 0;
    Flash = W.Spawn(class'SV_LocalShockFlash', W,, Muzzle, Direction);
    if (Flash == None)
        return;
    Flash.Instigator = Instigator;
    Flash.MuzzleAttachment = Attachment;
    if (Attachment != None && Attachment.Mesh == SkeletalMesh'ThirdPersonShooter.ClassicShockRifle_3rd'
        && Attachment.AttachToBone(Flash, 'tip'))
    {
        Flash.SetRelativeLocation(vect(0,0,0));
        Flash.SetRelativeRotation(rot(0,0,0));
    }
    Scale = FMax(0.001, class'SV_Player'.default.HRShockFlashScale);
    Flash.mSizeRange[0] = Flash.default.mSizeRange[0] * Scale;
    Flash.mSizeRange[1] = Flash.default.mSizeRange[1] * Scale;
    Duration = FMax(0.001, class'SV_Player'.default.HRShockFlashDuration);
    Flash.mLifeRange[0] = Duration;
    Flash.mLifeRange[1] = Duration;
    // Shrink across the full particle lifetime so expiration has no visible edge.
    Flash.mGrowthRate = -Flash.mSizeRange[0] / Duration;
    Flash.LifeSpan = Duration + 0.05;
    if (ClassIsChildOf(W.AttachmentClass, class'SV_SuperShockAttachment'))
    {
        if (Instigator.PlayerReplicationInfo != None && Instigator.PlayerReplicationInfo.Team != None
            && Instigator.PlayerReplicationInfo.Team.TeamIndex == 1)
            Flash.mColorRange[0] = class'HUD'.default.BlueColor;
        else
            Flash.mColorRange[0] = class'HUD'.default.RedColor;
        Flash.mColorRange[1] = Flash.mColorRange[0];
    }
    Flash.Trigger(W, Instigator);
}

simulated event Tick(float DeltaTime)
{
    local SV_Player PC;
    local vector Muzzle;

    if (Instigator != None)
        PC = SV_Player(Instigator.Controller);
    if (PC == None || PC.ViewTarget != Instigator || !PC.bBehindView
        || Instigator.Health <= 0 || Instigator.Weapon != Owner)
    {
        Destroy();
        return;
    }
    if (PC.HiddenShoulderMuzzle(Instigator, Muzzle))
    {
        if (MuzzleAttachment != None && Base == MuzzleAttachment)
            MuzzleAttachment.DetachFromBone(self);
        SetLocation(Muzzle);
    }
    else if (MuzzleAttachment != None && !MuzzleAttachment.bHidden && Base != MuzzleAttachment)
        SetLocation(MuzzleAttachment.GetTipLocation());
}

defaultproperties
{
    RemoteRole=ROLE_None
}
