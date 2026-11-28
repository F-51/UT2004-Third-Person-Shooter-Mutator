class SV_RedeemerGuidedFire extends RedeemerGuidedFire;

function Projectile SpawnProjectile(vector Start, rotator Direction)
{
    local vector Muzzle;

    class'SV_ProjectileLaunch'.static.Prepare(self, Start, Direction, Muzzle);
    return Super.SpawnProjectile(Start, Direction);
}
