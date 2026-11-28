class SV_LinkBeamEffect extends LinkBeamEffect;

simulated function Destroyed()
{
    local LinkAttachment Attachment;

    if (MuzFlash != None && xPawn(Instigator) != None && !Instigator.IsFirstPerson())
    {
        Attachment = LinkAttachment(xPawn(Instigator).WeaponAttachment);
        // The stock flash trails the beam actor, which is about to vanish.
        if (!MuzFlash.bHidden && Attachment != None && !Attachment.bHidden)
        {
            MuzFlash.SetPhysics(PHYS_None);
            if (Attachment.AttachToBone(MuzFlash, 'tip'))
            {
                MuzFlash.SetOwner(Attachment);
                MuzFlash.SetRelativeLocation(vect(0,0,0));
                MuzFlash.LifeSpan = MuzFlash.mLifeRange[1];
            }
            else
                MuzFlash.Destroy();
        }
        else
            MuzFlash.Destroy();
    }

    Super.Destroyed();
}

simulated function SetBeamLocation()
{
    local SV_Player PC;
    local vector Muzzle, Tip;
    local LinkAttachment Attachment;
    local xPawn Shooter;

    if (Instigator != None && Instigator.IsLocallyControlled())
    {
        PC = SV_Player(Instigator.Controller);
        if (PC != None && PC.HiddenShoulderMuzzle(Instigator, Muzzle))
        {
            SetLocation(Muzzle);
            return;
        }
    }
    Shooter = xPawn(Instigator);
    if (Level.NetMode != NM_DedicatedServer && Shooter != None && !Shooter.IsFirstPerson())
    {
        Attachment = LinkAttachment(Shooter.WeaponAttachment);
        if (Attachment == None || Attachment.Base != Shooter || Attachment.bDeleteMe)
        {
            Attachment = None;
            if (Shooter.Weapon != None)
                Attachment = LinkAttachment(Shooter.Weapon.ThirdPersonActor);
            if (Attachment == None || Attachment.Base != Shooter || Attachment.bDeleteMe)
            {
                Attachment = None;
                foreach Shooter.BasedActors(class'LinkAttachment', Attachment)
                    if (!Attachment.bDeleteMe && !Attachment.bHidden)
                        break;
            }
        }

        // The effect can arrive before the weapon. Keep the stock fallback
        // visible and retry the socket on the next beam tick.
        Muzzle = Shooter.Location + Normal(EndEffect - Shooter.Location) * 25.0;
        if (Attachment != None && !Attachment.bDeleteMe && !Attachment.bHidden
            && Attachment.Base == Shooter && Attachment.Mesh != None)
        {
            if (Level.TimeSeconds - Attachment.LastRenderTime > 0.15 || Attachment.LastRenderTime <= 0.0)
                Attachment.BoneRefresh();
            Tip = Attachment.GetTipLocation();
            if (VSize(Tip - Attachment.Location) > 1.0 && VSize(Tip - Shooter.Location) <= 128.0)
                Muzzle = Tip;
        }
        SetLocation(Muzzle);
        if (Role == ROLE_Authority)
            StartEffect = Location;
        return;
    }
    Super.SetBeamLocation();
}

simulated function Tick(float DT)
{
    local float FlashSize;
    if (MuzFlash == None && Level.NetMode != NM_DedicatedServer
        && Instigator != None && !Instigator.IsFirstPerson())
    {
        SetBeamLocation();
        MuzFlash = Spawn(class'SV_LinkBeamStartFlash', self);
    }
    Super.Tick(DT);

    if (bDeleteMe || Level.NetMode == NM_DedicatedServer)
        return;

    if (MuzFlash != None)
    {
        FlashSize = MuzFlash.default.mSizeRange[0] * (1.0 + 0.5 * class'LinkFire'.default.LinkScale[Min(Links, 5)]);
        FlashSize *= class'SV_Player'.default.HRLinkFlashScale;
        MuzFlash.mSizeRange[0] = FlashSize;
        MuzFlash.mSizeRange[1] = FlashSize;
    }

}
