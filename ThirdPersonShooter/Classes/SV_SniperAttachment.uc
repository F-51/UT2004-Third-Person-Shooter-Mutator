class SV_SniperAttachment extends SniperAttachment;


var transient SV_WeaponFlashLight FlashLight;

simulated function WeaponLight()
{
    class'SV_WeaponFlashLight'.static.Flash(self, FlashLight);
}


defaultproperties
{
    Mesh=SkeletalMesh'ThirdPersonShooter.LightningModels.LightningRifle_3rd'
}
