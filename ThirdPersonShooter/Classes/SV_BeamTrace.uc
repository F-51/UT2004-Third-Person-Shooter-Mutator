class SV_BeamTrace extends Object abstract;

static simulated function Actor CrosshairHit(Pawn Shooter, vector Camera, rotator Aim, float Range, out vector Point)
{
    local Actor Target;
    local vector End, HitNormal;

    End = Camera + Range * vector(Aim);
    Target = Shooter.Trace(Point, HitNormal, End, Camera, true);
    if (Target == None)
        Point = End;
    return Target;
}

static simulated function vector SafeShotStart(Pawn Shooter, vector Start, vector Point, rotator Aim)
{
    local vector Eye, Hit, HitNormal;

    Eye = Shooter.Location + Shooter.EyePosition();
    if (((Point - Start) dot vector(Aim)) <= 1.0
        || Shooter.Trace(Hit, HitNormal, Start, Eye, true) != None)
        return Eye;
    return Start;
}

static simulated function rotator AimAtTarget(vector Start, vector Point, rotator Aim, Actor Target)
{
    local vector Forward;

    Forward = vector(Aim);
    if (Pawn(Target) != None)
    {
        // A face-to-face target can overlap the nominal start of the shot.
        if (((Point - Start) dot Forward) <= 1.0
            && ((Target.Location - Start) dot Forward) >= -Target.CollisionRadius)
            Point = Target.Location;
        else
            Point += 2.0 * Forward;
        if (((Point - Start) dot Forward) >= -Target.CollisionRadius && VSize(Point - Start) > 1.0)
            return rotator(Point - Start);
    }
    else if (((Point - Start) dot Forward) > 1.0)
        return rotator(Point - Start);
    return Aim;
}

static function bool FromShoulderCamera(InstantFire Fire, out vector Start, out rotator Direction)
{
    local SV_Player PC;
    local Actor Target;
    local vector Camera, Point;
    local rotator Aim;

    PC = SV_Player(Fire.Instigator.Controller);
    if (PC == None || !PC.GetBeamCamera(Fire.Weapon, Camera, Aim))
        return false;

    if (Fire.Spread != 0.0)
        Aim = rotator((vector(Direction) << PC.ShoulderAimForShot(Start)) >> Aim);
    Target = CrosshairHit(Fire.Instigator, Camera, Aim, Fire.TraceRange, Point);
    Start = SafeShotStart(Fire.Instigator, Start, Point, Aim);
    Direction = AimAtTarget(Start, Point, Aim, Target);
    return true;
}

static function vector VisualBeamStart(InstantFire Fire, vector Start, rotator Direction, vector HitLocation,
    optional bool bAllowLowMuzzle)
{
    local SV_Player PC;
    local Pawn Shooter;
    local xWeaponAttachment Attachment;
    local vector Muzzle, Forward;

    Shooter = Fire.Instigator;
    PC = SV_Player(Shooter.Controller);
    if (!PC.HiddenShoulderMuzzle(Shooter, Muzzle))
    {
        Attachment = xWeaponAttachment(Fire.Weapon.ThirdPersonActor);
        if ((Attachment == None || Attachment.Base != Shooter) && xPawn(Shooter) != None)
        {
            Attachment = xPawn(Shooter).WeaponAttachment;
            if (Attachment != None && !ClassIsChildOf(Attachment.Class, Fire.Weapon.AttachmentClass))
                Attachment = None;
        }
        if (Attachment == None || Attachment.Base != Shooter || Attachment.Mesh == None)
            return Start;
        Attachment.BoneRefresh();
        Muzzle = Attachment.GetTipLocation();
        if (VSize(Muzzle - Attachment.Location) <= 1.0)
            return Start;
    }

    Forward = vector(Direction);
    if ((!bAllowLowMuzzle && Muzzle.Z < Start.Z - 12.0) || VSize(Muzzle - Start) > 110.0
        || ((HitLocation - Muzzle) dot Forward) <= 2.0
        || !Fire.Weapon.FastTrace(Muzzle, Start)
        || !Fire.Weapon.FastTrace(HitLocation - 2.0 * Forward, Muzzle))
        return Start;
    return Muzzle;
}
