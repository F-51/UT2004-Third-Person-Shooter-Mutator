class SV_AssaultFire extends AssaultFire;

function DoTrace(vector Start, rotator Direction)
{
    class'SV_BeamTrace'.static.FromShoulderCamera(self, Start, Direction);
    Super.DoTrace(Start, Direction);
}
