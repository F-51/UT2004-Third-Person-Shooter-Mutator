class SV_LinkAttachment extends LinkAttachment;

#exec OBJ LOAD FILE=..\Textures\UT2004Weapons.utx
#exec MESH MODELIMPORT MESH=LinkGunColor_3rd MODELFILE=..\ThirdPersonShooter\Assets\LinkGun\LinkGunColor_3rd.psk
#exec MESHMAP SCALE MESHMAP=LinkGunColor_3rd X=1.0022611 Y=0.9604708 Z=0.9956658
#exec MESH ATTACHNAME MESH=LinkGunColor_3rd BONE="bone flashA" TAG=tip
#exec MESH ATTACHNAME MESH=LinkGunColor_3rd BONE="Bone FlashB" TAG=tip2
#exec MESHMAP SETTEXTURE MESHMAP=LinkGunColor_3rd NUM=0 TEXTURE=UT2004Weapons.Shaders.LinkGunShader
#exec MESHMAP SETTEXTURE MESHMAP=LinkGunColor_3rd NUM=1 TEXTURE=UT2004Weapons.Shaders.PowerPulseShader
#exec MESHMAP SETTEXTURE MESHMAP=LinkGunColor_3rd NUM=2 TEXTURE=UT2004Weapons.Shaders.LinkGlassShader

var transient bool bAppliedLinkMaterials;
var transient ELinkColor AppliedLinkColor;

simulated event Tick(float DeltaTime)
{
    local ELinkColor Color;

    Super.Tick(DeltaTime);
    if (Level.NetMode == NM_DedicatedServer)
        return;
    if (Mesh != default.Mesh)
    {
        if (bAppliedLinkMaterials)
        {
            Skins.Length = 0;
            bAppliedLinkMaterials = false;
        }
        return;
    }

    Color = LinkColor;
    if (Color == LC_Green || Color == LC_Gold)
    {
        if (Links > 0)
            Color = LC_Gold;
        else
            Color = LC_Green;
    }
    if (bAppliedLinkMaterials && Color == AppliedLinkColor)
        return;
    bAppliedLinkMaterials = true;
    AppliedLinkColor = Color;

    switch (Color)
    {
        case LC_Red:
            Skins[0] = Shader'UT2004Weapons.Shaders.LinkgunRedShader';
            Skins[1] = Shader'UT2004Weapons.Shaders.PowerPulseShaderRed';
            break;
        case LC_Blue:
            Skins[0] = Shader'UT2004Weapons.Shaders.LinkgunBlueShader';
            Skins[1] = Shader'UT2004Weapons.Shaders.PowerPulseShaderBlue';
            break;
        case LC_Gold:
            Skins[0] = Shader'UT2004Weapons.Shaders.LinkgunYellowShader';
            Skins[1] = Shader'UT2004Weapons.Shaders.PowerPulseShaderYellow';
            break;
        default:
            Skins[0] = Shader'UT2004Weapons.Shaders.LinkGunShader';
            Skins[1] = Shader'UT2004Weapons.Shaders.PowerPulseShader';
            break;
    }
}

defaultproperties
{
    Mesh=SkeletalMesh'ThirdPersonShooter.LinkGunColor_3rd'
    bReplicateLinkColor=True
}
