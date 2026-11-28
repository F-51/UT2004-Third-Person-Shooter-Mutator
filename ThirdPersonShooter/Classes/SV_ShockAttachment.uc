class SV_ShockAttachment extends ShockAttachment;

var transient SV_WeaponFlashLight FlashLight;

simulated function WeaponLight()
{
    class'SV_WeaponFlashLight'.static.Flash(self, FlashLight);
}
