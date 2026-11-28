class SV_LinkFire extends LinkFire;

simulated function vector GetFireStart(vector X, vector Y, vector Z)
{
    local SV_Player PC;
    local vector StockStart, Camera, Point;
    local rotator Aim;

    StockStart = Super.GetFireStart(X, Y, Z);
    if (Instigator == None)
        return StockStart;

    PC = SV_Player(Instigator.Controller);
    if (PC == None || !PC.GetProjectileCamera(Camera, Aim))
        return StockStart;

    class'SV_BeamTrace'.static.CrosshairHit(Instigator, Camera, Aim,
        default.TraceRange + LinkGun(Weapon).Links * 250.0, Point);
    return class'SV_BeamTrace'.static.SafeShotStart(Instigator, StockStart, Point, Aim);
}

simulated function rotator GetPlayerAim(vector StartTrace, float InAimError)
{
    local SV_Player PC;
    local Actor Target;
    local vector Camera, Point;
    local rotator Aim;

    PC = SV_Player(Instigator.Controller);
    if (PC == None || !PC.GetProjectileCamera(Camera, Aim))
        return Super.GetPlayerAim(StartTrace, InAimError);

    Target = class'SV_BeamTrace'.static.CrosshairHit(Instigator, Camera, Aim, TraceRange, Point);
    return class'SV_BeamTrace'.static.AimAtTarget(StartTrace, Point, Aim, Target);
}

function StopFiring()
{
    local LinkAttachment Attachment;

    Super.StopFiring();
    Attachment = LinkAttachment(Weapon.ThirdPersonActor);
    if (Attachment != None)
    {
        if (LinkGun(Weapon).Links > 0)
            Attachment.SetLinkColor(LC_Gold);
        else
            Attachment.SetLinkColor(LC_Green);
    }
}

function FlashMuzzleFlash()
{
    local SV_Player PC;
    local float Scale;

    if (FlashEmitter != None && Instigator != None)
    {
        PC = SV_Player(Instigator.Controller);
        Scale = 1.0;
        if (PC != None && PC.UsesShoulderView())
            Scale = class'SV_Player'.default.HRLinkFlashScale;
        FlashEmitter.mSizeRange[0] = FlashEmitter.default.mSizeRange[0] * Scale;
        FlashEmitter.mSizeRange[1] = FlashEmitter.default.mSizeRange[1] * Scale;
    }
    Super.FlashMuzzleFlash();
}

defaultproperties
{
    BeamEffectClass=class'SV_LinkBeamEffect'
}
