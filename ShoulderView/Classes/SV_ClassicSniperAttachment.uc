class SV_ClassicSniperAttachment extends UTClassic.ClassicSniperAttachment;

var transient SV_WeaponFlashLight FlashLight;

simulated function WeaponLight()
{
    class'SV_WeaponFlashLight'.static.Flash(self, FlashLight);
}

