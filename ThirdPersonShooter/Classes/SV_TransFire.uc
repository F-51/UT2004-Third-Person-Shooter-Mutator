class SV_TransFire extends TransFire;

function rotator AdjustAim(vector Start, float InAimError)
{
    local SV_Player PC;

    PC = SV_Player(Instigator.Controller);
    if (PC != None && PC.IsShoulderShot())
        return Super(WeaponFire).AdjustAim(Start, InAimError);
    return Super.AdjustAim(Start, InAimError);
}


function projectile SpawnProjectile(vector Start, rotator Direction)
{
    local vector Muzzle;
    local Projectile Shot;
    local bool bBlend;

    bBlend = class'SV_ProjectileLaunch'.static.Prepare(self, Start, Direction, Muzzle);
    Shot = Super.SpawnProjectile(Start, Direction);
    if (bBlend)
        class'SV_ProjectileLaunch'.static.Show(self, Shot, Muzzle);
    return Shot;
}
