class SV_MinigunPickup extends XWeapons.MiniGunPickup;

simulated event PostBeginPlay()
{
    Super.PostBeginPlay();
    ApplyVisualSettings();
}

simulated event PostNetBeginPlay()
{
    Super.PostNetBeginPlay();
    ApplyVisualSettings();
}

static function float VisualScale()
{
    local float Scale;

    Scale = class'SV_Player'.default.HRMinigunPickupScale;
    if (Scale <= 0.0)
        return default.DrawScale;
    return Scale;
}

simulated function ApplyVisualSettings()
{
    if (Level.NetMode == NM_DedicatedServer)
        return;

    SetDrawScale(VisualScale());
    // Bring the chosen mesh-space point onto the pickup's fixed rotation axis.
    SetBoneLocation('Bone Weapon', -class'SV_Player'.default.HRMinigunPickupSpinCenter);
}

simulated event ClientTrigger()
{
    local PlayerController PC;

    bHidden = true;
    PC = Level.GetLocalPlayerController();
    if (PC != None && EffectIsRelevant(Location, false) && !PC.BeyondViewDistance(Location, CullDistance))
    {
        Spawn(class'SV_MinigunFadeMesh', self);
        Spawn(class'SV_MinigunFadeParticles', self);
    }
}

defaultproperties
{
	InventoryType=Class'ThirdPersonShooter.SV_Minigun'
	DrawType=DT_Mesh
	Mesh=SkeletalMesh'Weapons.Minigun_1st'
	StaticMesh=None
	DrawScale=0.550000
}
