class SV_FlakAttachment extends FlakAttachment;

var transient SV_WeaponFlashLight FlashLight;

simulated function WeaponLight()
{
    class'SV_WeaponFlashLight'.static.Flash(self, FlashLight);
}

