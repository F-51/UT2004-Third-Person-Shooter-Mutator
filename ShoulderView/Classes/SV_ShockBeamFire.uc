class SV_ShockBeamFire extends ShockBeamFire;

var transient bool bShoulderMuzzleTrace;

function FlashMuzzleFlash()
{
    Super.FlashMuzzleFlash();
    class'SV_LocalShockFlash'.static.PlayFor(Weapon);
}

function DoTrace(vector Start, rotator Direction)
{
    MaxRange();
    bShoulderMuzzleTrace = class'SV_BeamTrace'.static.FromShoulderCamera(self, Start, Direction);
    Super.DoTrace(Start, Direction);
    bShoulderMuzzleTrace = false;
}

function SpawnBeamEffect(vector Start, rotator Dir, vector HitLocation, vector HitNormal, int ReflectNum)
{
    local SV_ShockMuzzleBeam Beam;

    if (!bShoulderMuzzleTrace || ReflectNum != 0)
    {
        Super.SpawnBeamEffect(Start, Dir, HitLocation, HitNormal, ReflectNum);
        return;
    }

    Start = class'SV_BeamTrace'.static.VisualBeamStart(self, Start, Dir, HitLocation);
    Beam = Weapon.Spawn(class'SV_ShockMuzzleBeam',,, Start, rotator(HitLocation - Start));
    if (Beam != None)
        Beam.AimAt(HitLocation, HitNormal);
}
