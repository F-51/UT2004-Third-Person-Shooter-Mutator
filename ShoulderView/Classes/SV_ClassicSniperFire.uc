class SV_ClassicSniperFire extends ClassicSniperFire;

function DoTrace(vector Start, rotator Direction)
{
    class'SV_BeamTrace'.static.FromShoulderCamera(self, Start, Direction);
    Super.DoTrace(Start, Direction);
}
