class SV_AssaultGrenade extends AssaultGrenade;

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
