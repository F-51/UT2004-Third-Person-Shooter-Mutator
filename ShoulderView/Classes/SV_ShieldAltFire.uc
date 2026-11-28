class SV_ShieldAltFire extends ShieldAltFire;

function DoFireEffect()
{
    Super.DoFireEffect();
    SetShieldRaised(true);
}

function StopFiring()
{
    if (Weapon.Role == ROLE_Authority)
        SetShieldRaised(false);
    Super.StopFiring();
}

function SetShieldRaised(bool bRaised)
{
    local SV_ShieldAttachment Attachment;

    Attachment = SV_ShieldAttachment(Weapon.ThirdPersonActor);
    if (Attachment != None && Attachment.bShieldRaised != bRaised)
    {
        Attachment.bShieldRaised = bRaised;
        Attachment.NetUpdateTime = Level.TimeSeconds - 1.0;
    }
}
