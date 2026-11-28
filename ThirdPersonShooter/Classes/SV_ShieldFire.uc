class SV_ShieldFire extends ShieldFire;

function rotator AdjustAim(vector Start, float InAimError)
{
    local SV_Player PC;
    local Actor Target;
    local vector Camera, Point;
    local rotator Aim;

    PC = SV_Player(Instigator.Controller);
    if (PC == None || !PC.GetProjectileCamera(Camera, Aim))
        return Super.AdjustAim(Start, InAimError);

    Target = class'SV_BeamTrace'.static.CrosshairHit(Instigator, Camera, Aim,
        VSize(Start - Camera) + ShieldRange, Point);
    return class'SV_BeamTrace'.static.AimAtTarget(Start, Point, Aim, Target);
}
