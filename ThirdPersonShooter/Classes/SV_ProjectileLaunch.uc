class SV_ProjectileLaunch extends Object abstract;

static function bool ClearTransition(Weapon W, vector Muzzle, vector Start, rotator Aim)
{
    local vector Hit, HitNormal, Reach;

    Reach = 96.0 * vector(Aim);
    return W.Trace(Hit, HitNormal, Start, Muzzle, false, vect(2,2,2)) == None
        && W.Trace(Hit, HitNormal, Muzzle + Reach, Muzzle, false, vect(2,2,2)) == None
        && W.Trace(Hit, HitNormal, Start + Reach, Muzzle, false, vect(2,2,2)) == None;
}

static function bool Prepare(ProjectileFire Fire, out vector Start, out rotator Direction, out vector Muzzle,
    optional bool bPreview, optional rotator PreviewEyeAim)
{
    local SV_Player PC;
    local Actor Target;
    local vector Eye, Camera, Along, Center, Projected, AdjustedStart, Hit, NormalHit, Point, X, Y, Z;
    local rotator CameraAim, OriginalAim, ShotAim;
    local bool bGrenade;

    PC = SV_Player(Fire.Instigator.Controller);
    if (PC == None || !PC.GetProjectileCamera(Camera, CameraAim))
        return false;

    bGrenade = AssaultGrenade(Fire) != None || ONSGrenadeFire(Fire) != None;
    if (bGrenade)
    {
        // If a nearby surface prevents the offset, keep the launch direction parallel to the view.
        Direction = CameraAim;
        Direction.Roll = 0;
    }

    Along = vector(CameraAim);
    Eye = Fire.Instigator.Location + Fire.Instigator.EyePosition();
    if (bPreview)
        GetAxes(PreviewEyeAim, X, Y, Z);
    else
        Fire.Weapon.GetViewAxes(X, Y, Z);
    Center = Eye + X * Fire.ProjSpawnOffset.X;
    if (!Fire.Weapon.WeaponCentered())
        Center += Fire.Weapon.Hand * Y * Fire.ProjSpawnOffset.Y + Z * Fire.ProjSpawnOffset.Z;

    if (RocketMultiFire(Fire) != None && Fire.SpreadStyle != SS_Line
        && Fire.Load >= 2 && Fire.Weapon.WeaponCentered())
        Center += Z * Fire.ProjSpawnOffset.Z;

    Projected = Camera + Along * ((Center - Camera) dot Along);
    if (!bPreview)
    {
        Target = class'SV_BeamTrace'.static.CrosshairHit(Fire.Instigator, Camera, CameraAim, 16384.0, Point);
        if (Pawn(Target) != None && ((Point - Projected) dot Along) <= 32.0)
        {
            // Spawn on the weapon side of the target, even if the camera projection is already past it.
            OriginalAim = PC.ShoulderAimForShot(Center);
            Start = class'SV_BeamTrace'.static.SafeShotStart(Fire.Instigator, Start, Point, CameraAim);
            ShotAim = class'SV_BeamTrace'.static.AimAtTarget(Start, Point, CameraAim, Target);
            if (bGrenade || (Fire.ProjPerFire == 1 && Fire.Load <= 1.0 && Fire.Spread == 0.0))
                Direction = ShotAim;
            else
                Direction = rotator((vector(Direction) << OriginalAim) >> ShotAim);
            return false;
        }
    }
    if (VSize(Projected - Eye) > 78.0
        || Fire.Weapon.Trace(Hit, NormalHit, Start, Eye, false, vect(2,2,2)) != None
        || !ClearTransition(Fire.Weapon, Center, Projected, CameraAim)
        || Fire.Weapon.Trace(Hit, NormalHit, Projected, Eye, false, vect(2,2,2)) != None)
        return false;

    if (bPreview)
    {
        Start = Projected;
        Direction = CameraAim;
        return true;
    }

    // Preserve each projectile's yaw/pitch relative to the original spread axis.
    if (bGrenade || (Fire.ProjPerFire == 1 && Fire.Load <= 1.0 && Fire.Spread == 0.0))
    {
        AdjustedStart = Projected;
        ShotAim = CameraAim;
    }
    else
    {
        OriginalAim = PC.ShoulderAimForShot(Center);
        AdjustedStart = Projected + ((Start - Center) << OriginalAim >> CameraAim);
        ShotAim = rotator((vector(Direction) << OriginalAim) >> CameraAim);
    }
    if (!ClearTransition(Fire.Weapon, Start, AdjustedStart, ShotAim)
        || Fire.Weapon.Trace(Hit, NormalHit, AdjustedStart, Projected, false, vect(2,2,2)) != None
        || Fire.Weapon.Trace(Hit, NormalHit, AdjustedStart, Eye, false, vect(2,2,2)) != None)
        return false;

    Muzzle = Start;
    Start = AdjustedStart;
    Direction = ShotAim;
    return true;
}

static function Show(ProjectileFire Fire, Projectile Shot, vector Muzzle)
{
    local SV_Player PC;
    local SV_ShotVisual Visual;

    if (Shot == None || Shot.bDeleteMe)
        return;
    PC = SV_Player(Fire.Instigator.Controller);
    if (PC == None)
        return;

    Visual = Shot.Spawn(class'SV_ShotVisual', PC,, Shot.Location, Shot.Rotation);
    if (Visual != None)
        Visual.Setup(Shot, Fire.Weapon, Muzzle);
}
