class SV_SniperFire extends SniperFire;

var transient bool bUseShotMuzzle;
var transient vector ShotMuzzle;

function DoTrace(vector Start, rotator Direction)
{
    local vector Hit, HitNormal, End;

    bUseShotMuzzle = class'SV_BeamTrace'.static.FromShoulderCamera(self, Start, Direction);
    if (bUseShotMuzzle)
    {
        End = Start + TraceRange * vector(Direction);
        if (Weapon.Trace(Hit, HitNormal, End, Start, true) == None)
            Hit = End;
        // The Lightning Gun grip can put the muzzle well below eye level on some meshes.
        ShotMuzzle = class'SV_BeamTrace'.static.VisualBeamStart(self, Start, Direction, Hit, true);
    }
    Super.DoTrace(Start, Direction);
    bUseShotMuzzle = false;
}

defaultproperties
{
    HitEmitterClass=class'SV_LightningBolt'
}
