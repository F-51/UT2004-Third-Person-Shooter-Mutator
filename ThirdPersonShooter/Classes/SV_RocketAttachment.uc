class SV_RocketAttachment extends RocketAttachment;

var byte ReloadSequence, SeenReloadSequence;
var float ReloadElapsed, BarrelRoll, TargetBarrelRoll;
var bool bReloading, bReloadRotated;

replication
{
    reliable if (Role == ROLE_Authority && (!bNetOwner || bDemoRecording || bRepClientDemo))
        ReloadSequence;
}

simulated function StartReload()
{
    if (Role == ROLE_Authority)
    {
        ReloadSequence++;
        NetUpdateTime = Level.TimeSeconds - 1.0;
    }
    if (Level.NetMode != NM_DedicatedServer)
        BeginReloadAnimation();
}

simulated event PostNetReceive()
{
    Super.PostNetReceive();
    if (SeenReloadSequence != ReloadSequence)
    {
        SeenReloadSequence = ReloadSequence;
        BeginReloadAnimation();
    }
}

simulated function BeginReloadAnimation()
{
    ReloadElapsed = 0.0;
    bReloading = true;
    bReloadRotated = false;
}

simulated function Tick(float DT)
{
    local rotator BarrelRotation;

    Super.Tick(DT);
    if (!bReloading)
        return;

    ReloadElapsed += DT;
    if (!bReloadRotated && ReloadElapsed >= 0.15)
    {
        bReloadRotated = true;
        TargetBarrelRoll += 65536.0 / 3.0;
    }
    if (BarrelRoll < TargetBarrelRoll)
    {
        BarrelRoll = FMin(TargetBarrelRoll, BarrelRoll
            + FClamp(ReloadElapsed - 0.15, 0.0, DT) * 65536.0 * 2.95 / 3.0);
        BarrelRotation.Roll = int(BarrelRoll);
        SetBoneRotation('Bone_Barrel', BarrelRotation, 0, 1.0);
        if (BarrelRoll >= 65536.0)
        {
            BarrelRoll -= 65536.0;
            TargetBarrelRoll -= 65536.0;
        }
    }
    if (bReloadRotated && BarrelRoll >= TargetBarrelRoll)
        bReloading = false;
}

defaultproperties
{
    bFastAttachmentReplication=False
    bNetNotify=True
    Mesh=SkeletalMesh'Weapons.RocketLauncher_1st'
    RelativeRotation=(Roll=32768)
}
