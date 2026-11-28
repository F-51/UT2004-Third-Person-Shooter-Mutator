class SV_LinkGun extends LinkGun
    CacheExempt;

defaultproperties
{
    FireModeClass(0)=class'SV_LinkAltFire'
    FireModeClass(1)=class'SV_LinkFire'
    AttachmentClass=class'SV_LinkAttachment'
    PickupClass=class'SV_LinkPickup'
}
