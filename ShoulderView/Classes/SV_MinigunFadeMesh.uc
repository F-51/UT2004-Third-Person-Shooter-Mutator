class SV_MinigunFadeMesh extends Actor;

var float StartScale;

simulated event PostBeginPlay()
{
    Super.PostBeginPlay();
    StartScale = Owner.DrawScale;
    SetDrawScale(StartScale);
    SetBoneLocation('Bone Weapon', -class'SV_Player'.default.HRMinigunPickupSpinCenter);
}

simulated event Tick(float DeltaTime)
{
    // Match the timing of the stock pickup emitter's size curve.
    SetDrawScale(FMax(0.01, StartScale * FMin(1.0, LifeSpan / 1.05)));
}

defaultproperties
{
    DrawType=DT_Mesh
    Mesh=SkeletalMesh'Weapons.Minigun_1st'
    LifeSpan=1.500000
    RemoteRole=ROLE_None
}
