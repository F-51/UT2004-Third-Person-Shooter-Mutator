// A local flash follows the firing pawn in world coordinates. Weapon meshes
// and bone attachments can retain an old render position when hidden.
class SV_WeaponFlashLight extends Actor
    HideDropDown
    CacheExempt;

var Pawn Shooter;

static simulated function bool IsCurrent(xWeaponAttachment Attachment, Pawn P)
{
    if (Attachment == None || Attachment.bDeleteMe || P == None || P.bDeleteMe
        || P.Health <= 0 || P.bTearOff || Attachment.Instigator != P)
        return false;

    if (Attachment.Role == ROLE_Authority || P.IsLocallyControlled())
        return P.Weapon != None && P.Weapon.ThirdPersonActor == Attachment;

    return xPawn(P) != None && xPawn(P).WeaponAttachment == Attachment;
}

static simulated function Flash(xWeaponAttachment Attachment, out SV_WeaponFlashLight FX)
{
    local Pawn P;
    local Actor Palette;

    P = Attachment.Instigator;
    if (Attachment.Level.NetMode == NM_DedicatedServer || Attachment.Level.bDropDetail
        || Attachment.FlashCount == 0 || !IsCurrent(Attachment, P))
    {
        if (FX != None)
            FX.Destroy();
        FX = None;
        return;
    }
    if (Attachment.Level.TimeSeconds - Attachment.LastRenderTime >= 0.2
        && PlayerController(P.Controller) == None)
        return;

    if (FX == None || FX.bDeleteMe || FX.Shooter != P)
    {
        if (FX != None && !FX.bDeleteMe)
            FX.Destroy();
        FX = Attachment.Spawn(class'SV_WeaponFlashLight', Attachment,, P.Location + P.EyePosition());
        if (FX == None)
            return;
        FX.Shooter = P;
    }

    Palette = Attachment;
    if (P.IsFirstPerson() && P.Weapon != None)
        Palette = P.Weapon;
    FX.LightType = Palette.LightType;
    FX.LightEffect = Palette.LightEffect;
    FX.LightHue = Palette.LightHue;
    FX.LightSaturation = Palette.LightSaturation;
    FX.LightBrightness = Palette.LightBrightness;
    FX.LightRadius = Palette.LightRadius;
    FX.LightPeriod = Palette.LightPeriod;
    FX.LifeSpan = 0.15;
    FX.SetLocation(P.Location + P.EyePosition());
}

simulated event Tick(float DeltaTime)
{
    if (!IsCurrent(xWeaponAttachment(Owner), Shooter) || Level.bDropDetail)
    {
        Destroy();
        return;
    }
    SetLocation(Shooter.Location + Shooter.EyePosition());
}

defaultproperties
{
    DrawType=DT_None
    RemoteRole=ROLE_None
    bDynamicLight=True
    LightType=LT_None
    LifeSpan=0.15
}
