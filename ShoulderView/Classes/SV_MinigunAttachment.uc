class SV_MinigunAttachment extends MinigunAttachment;

var transient SV_WeaponFlashLight FlashLight;

var float BarrelTargetSpeed, BarrelAcceleration;
var transient float BarrelSpeed, GearRoll;

replication
{
    reliable if (Role == ROLE_Authority)
        BarrelTargetSpeed, BarrelAcceleration;
}

function SetBarrelSpin(float TargetSpeed, float Acceleration)
{
    if (BarrelTargetSpeed == TargetSpeed && BarrelAcceleration == Acceleration)
        return;

    BarrelTargetSpeed = TargetSpeed;
    BarrelAcceleration = Acceleration;
    NetUpdateTime = Level.TimeSeconds - 1.0;
}

simulated function Tick(float DeltaTime)
{
    local Minigun LocalGun;
    local float RollDelta, SpeedStep;
    local rotator BoneRotation;

    if (Level.NetMode == NM_DedicatedServer)
        return;

    // The owning client already runs the minigun fire states for first person.
    if (Instigator != None && Instigator.IsLocallyControlled()
        && PlayerController(Instigator.Controller) != None)
        LocalGun = Minigun(Instigator.Weapon);

    if (LocalGun != None)
        BarrelSpeed = LocalGun.RollSpeed;
    else
    {
        SpeedStep = BarrelAcceleration * DeltaTime;
        BarrelSpeed += FClamp(BarrelTargetSpeed - BarrelSpeed, -SpeedStep, SpeedStep);
    }
    if (BarrelSpeed <= 0.0)
        return;

    RollDelta = BarrelSpeed * DeltaTime;

    mCurrentRoll = (mCurrentRoll + RollDelta) % 65536.0;
    BoneRotation.Roll = int(mCurrentRoll);
    SetBoneRotation('Bone Barrels', BoneRotation, 0, 1.0);

    GearRoll = (GearRoll + RollDelta * class'Minigun'.default.GearRatio) % 65536.0;
    BoneRotation.Roll = int(GearRoll);
    SetBoneRotation('Bone gear', BoneRotation, 0, 1.0);
}

state TickTracer
{
    simulated function Tick(float DeltaTime)
    {
        Global.Tick(DeltaTime);
    }
}

simulated function WeaponLight()
{
    class'SV_WeaponFlashLight'.static.Flash(self, FlashLight);
}

simulated function vector GetTracerStart()
{
    local SV_Player PC;
    local vector Muzzle;

    if (Instigator != None)
        PC = SV_Player(Instigator.Controller);
    if (PC != None && PC.HiddenShoulderMuzzle(Instigator, Muzzle))
        return Muzzle;
    if (Instigator != None && Instigator.IsFirstPerson())
        return Super.GetTracerStart();
    return GetTipLocation();
}

simulated function vector GetTipLocation()
{
    local coords Muzzle;

    Muzzle = GetBoneCoords('flash');
    return Muzzle.Origin;
}

simulated function UpdateTracer()
{
    // The first-person skeleton names its muzzle socket 'flash'.
    // Set up the emitter before the parent tries the third-person socket.
    if (mMuzFlash3rd == None && Level.NetMode != NM_DedicatedServer)
    {
        mMuzFlash3rd = Spawn(mMuzFlashClass);
        if (mMuzFlash3rd != None)
            AttachToBone(mMuzFlash3rd, 'flash');
    }
    Super.UpdateTracer();
}

defaultproperties
{
    Mesh=SkeletalMesh'Weapons.Minigun_1st'
    RelativeRotation=(Roll=32768)
}
