class SV_AssaultAttachment extends AssaultAttachment;

var transient SV_WeaponFlashLight FlashLight;

simulated function WeaponLight()
{
    class'SV_WeaponFlashLight'.static.Flash(self, FlashLight);
}

