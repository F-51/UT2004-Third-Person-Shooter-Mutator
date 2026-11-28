class SV_ClassicWeaponModels extends Object
    abstract
    CacheExempt;

#exec OBJ LOAD FILE=..\Animations\Weapons.ukx
#exec OBJ LOAD FILE=..\Textures\WeaponSkins.utx
#exec MESH MODELIMPORT MESH=ClassicShockRifle_3rd MODELFILE=..\ThirdPersonShooter\Assets\ClassicShockRifle\ShockRifle_3rd.psk
#exec MESHMAP SCALE MESHMAP=ClassicShockRifle_3rd X=1.0 Y=1.0 Z=1.0
#exec MESH ORIGIN MESH=ClassicShockRifle_3rd X=0 Y=0 Z=0 PITCH=128
#exec MESH ATTACHNAME MESH=ClassicShockRifle_3rd BONE=Bone_Flash TAG=tip X=9.56 Y=6.34 Z=-1.0
#exec MESH DEFAULTANIM MESH=ClassicShockRifle_3rd ANIM=Weapons.ShockRifle_3rd
#exec MESHMAP SETTEXTURE MESHMAP=ClassicShockRifle_3rd NUM=0 TEXTURE=WeaponSkins.Skins.ShockTex0
#exec MESHMAP SETTEXTURE MESHMAP=ClassicShockRifle_3rd NUM=1 TEXTURE=WeaponSkins.ShockLaser.LaserShader

const ShockModel = 1;
const AssaultModel = 2;
const LinkModel = 4;

static simulated function byte ReadPreferences()
{
    local byte Models;

    // The stock menu lists the base weapons. The mutator replacements are cache-exempt.
    if (class'ShockRifle'.default.bUseOldWeaponMesh)
        Models = Models | ShockModel;
    if (class'AssaultRifle'.default.bUseOldWeaponMesh)
        Models = Models | AssaultModel;
    if (class'LinkGun'.default.bUseOldWeaponMesh)
        Models = Models | LinkModel;
    return Models;
}

static simulated function bool Apply(Pawn P, xWeaponAttachment Attachment, byte Models)
{
    local Mesh ViewMesh;

    if (Attachment == None || Attachment.bDeleteMe || Attachment.Base != P)
        return false;

    ViewMesh = Attachment.default.Mesh;
    if (ShockAttachment(Attachment) != None && SV_SuperShockAttachment(Attachment) == None)
    {
        if ((Models & ShockModel) != 0)
            ViewMesh = SkeletalMesh'ThirdPersonShooter.ClassicShockRifle_3rd';
    }
    else if (AssaultAttachment(Attachment) != None)
    {
        if ((Models & AssaultModel) != 0)
            ViewMesh = SkeletalMesh'Weapons.AssaultRifle_3rd';
    }
    else if (LinkAttachment(Attachment) != None)
    {
        if ((Models & LinkModel) != 0)
            ViewMesh = SkeletalMesh'Weapons.LinkGun_3rd';
    }
    else
        return false;

    if (Attachment.Mesh == ViewMesh)
        return false;

    Attachment.LinkMesh(ViewMesh, true);
    if (ShockAttachment(Attachment) != None)
    {
        // The stock attachment's skin overrides only fit the 2004 mesh.
        if (ViewMesh == Attachment.default.Mesh)
            Attachment.Skins = Attachment.default.Skins;
        else
            Attachment.Skins.Length = 0;
    }
    return true;
}
