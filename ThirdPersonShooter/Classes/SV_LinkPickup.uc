class SV_LinkPickup extends LinkGunPickup;

#exec OBJ LOAD FILE=..\Textures\UT2004Weapons.utx
#exec STATICMESH IMPORT NAME=LinkGunColorPickup FILE=..\ThirdPersonShooter\Assets\LinkGun\LinkGunColorPickup.ase COLLISION=0

defaultproperties
{
    InventoryType=class'SV_LinkGun'
    StaticMesh=StaticMesh'ThirdPersonShooter.LinkGunColorPickup'
}
