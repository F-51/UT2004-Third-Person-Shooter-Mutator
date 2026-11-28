class SV_AnimatedShieldGunAssets extends Object abstract;

#exec OBJ LOAD FILE=..\Textures\WeaponSkins.utx
#exec MESH MODELIMPORT MESH=AnimatedShieldGun_3rd MODELFILE=..\ThirdPersonShooter\Assets\AnimatedShieldGun\ShieldGun_1st.psk
#exec ANIM IMPORT ANIM=AnimatedShieldGun_3rd_Anims ANIMFILE=..\ThirdPersonShooter\Assets\AnimatedShieldGun\ShieldGunGrip.psa COMPRESS=0
#exec ANIM DIGEST ANIM=AnimatedShieldGun_3rd_Anims USERAWINFO
#exec MESH DEFAULTANIM MESH=AnimatedShieldGun_3rd ANIM=AnimatedShieldGun_3rd_Anims

// Match the stock third-person skeleton in the hand attachment's space.
// The animation keeps Bone_weapon in its reference pose so the grip stays put.
#exec MESH ORIGIN MESH=AnimatedShieldGun_3rd X=-0.31604 Y=0 Z=4.45878 YAW=128 ROLL=128
#exec MESHMAP SCALE MESHMAP=AnimatedShieldGun_3rd X=0.85470084 Y=0.85470084 Z=0.85470084
#exec MESH ATTACHNAME MESH=AnimatedShieldGun_3rd BONE=Bone_Flash TAG=tip X=0 Y=0 Z=0
#exec MESH ATTACHNAME MESH=AnimatedShieldGun_3rd BONE="Bone_probe 01" TAG=bp1 X=0 Y=0 Z=0
#exec MESHMAP SETTEXTURE MESHMAP=AnimatedShieldGun_3rd NUM=0 TEXTURE=WeaponSkins.Skins.ShieldTex0
