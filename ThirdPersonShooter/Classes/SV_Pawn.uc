class SV_Pawn extends xPawn;


var transient vector AVRiLSelfPushDirection;
var transient bool bRobotCrouchAimApplied;
var transient float CrouchAimUntil;
const CrouchAimDeadZone = 546; // 3 degrees.
const MaxCrouchAimCorrection = 10923; // 60 degrees.

var transient bool bShoulderEyeSampled, bWasShoulderEyeCrouched;
var transient EPhysics PreviousShoulderPhysics;
var transient vector PreviousShoulderLocation;
var transient float PreviousShoulderCollisionHeight;
var transient float ShoulderStepOffset, ShoulderCrouchOffset, ShoulderLandingOffset;

var byte WeaponSwitchSequence;
var transient byte LastWeaponSwitchSequence;

replication
{
    reliable if (Role == ROLE_Authority)
        WeaponSwitchSequence;
}

simulated event PostNetBeginPlay()
{
    Super.PostNetBeginPlay();
    LastWeaponSwitchSequence = WeaponSwitchSequence;
}

simulated function float ShoulderStanceEyeHeight(bool bCrouched)
{
    // Stock dodge eye height can change midair without a change in stance.
    if (bCrouched)
        return FMin(0.8 * CrouchHeight, CrouchHeight - 10.0);
    return default.BaseEyeHeight;
}

event UpdateEyeHeight(float DeltaTime)
{
    local SV_Player PC;
    local float DeltaZ, StanceDeltaZ, Decay;
    local bool bWalking, bStep;

    Super.UpdateEyeHeight(DeltaTime);
    PC = SV_Player(Controller);
    if (Level.NetMode == NM_DedicatedServer || PC == None || PC.Pawn != self || !PC.UsesShoulderView())
    {
        bShoulderEyeSampled = false;
        ShoulderStepOffset = 0.0;
        ShoulderCrouchOffset = 0.0;
        ShoulderLandingOffset = 0.0;
        return;
    }

    bWalking = Physics == PHYS_Walking;
    if (bShoulderEyeSampled)
    {
        DeltaZ = Location.Z - PreviousShoulderLocation.Z;
        if (Base != None)
            DeltaZ -= Base.Velocity.Z * DeltaTime;
        bStep = bWalking && PreviousShoulderPhysics == PHYS_Walking && Abs(DeltaZ) > DeltaTime * GroundSpeed;

        if (bIsCrouched != bWasShoulderEyeCrouched)
        {
            // The capsule moves on a grounded stance change. Cancel that part once.
            if (bWalking && PreviousShoulderPhysics == PHYS_Walking)
            {
                StanceDeltaZ = CollisionHeight - PreviousShoulderCollisionHeight;
                StanceDeltaZ = FClamp(DeltaZ, FMin(0.0, StanceDeltaZ), FMax(0.0, StanceDeltaZ));
            }
            ShoulderCrouchOffset += ShoulderStanceEyeHeight(bWasShoulderEyeCrouched)
                - ShoulderStanceEyeHeight(bIsCrouched) - StanceDeltaZ;
        }
        else if (bStep)
        {
            // The camera, model and dome all use this same stair correction.
            ShoulderStepOffset = FClamp(ShoulderStepOffset - FClamp(DeltaZ, -MAXSTEPHEIGHT, MAXSTEPHEIGHT),
                -MAXSTEPHEIGHT, MAXSTEPHEIGHT);
        }
        else if (bWalking && PreviousShoulderPhysics == PHYS_Falling && DeltaZ > 0.0 && DeltaZ <= MAXSTEPHEIGHT)
            ShoulderLandingOffset = FClamp(ShoulderLandingOffset - DeltaZ, -MAXSTEPHEIGHT, 0.0);

        // A crouched mesh must never be drawn below its stock position.
        if (bIsCrouched)
            ShoulderStepOffset = FMax(0.0, ShoulderStepOffset);

        Decay = Exp(-10.0 * DeltaTime / FMax(Level.TimeDilation, 0.001));
        ShoulderStepOffset *= Decay;
        if (Abs(ShoulderStepOffset) < 0.01)
            ShoulderStepOffset = 0.0;
        ShoulderCrouchOffset *= Decay;
        ShoulderLandingOffset *= Decay;
    }

    bShoulderEyeSampled = true;
    bWasShoulderEyeCrouched = bIsCrouched;
    PreviousShoulderPhysics = Physics;
    PreviousShoulderLocation = Location;
    PreviousShoulderCollisionHeight = CollisionHeight;
}

simulated function StartFiring(bool bHeavy, bool bRapid)
{
    local SV_Player PC;

    Super.StartFiring(bHeavy, bRapid);
    PC = SV_Player(Level.GetLocalPlayerController());
    if (PC != None && PC.IsPoseLogTarget(self))
        Log("fire t=" $ Level.TimeSeconds $ " pawn=" $ self $ " crouch=" $ int(bIsCrouched)
            $ " heavy=" $ int(bHeavy) $ " rapid=" $ int(bRapid), 'SV_POSE');
}

function ClearRobotCrouchAim()
{
    if (!bRobotCrouchAimApplied)
        return;

    SetBoneDirection(SpineBone1, rot(0,0,0),, 0.0, 1);
    BoneRefresh();
    bRobotCrouchAimApplied = false;
}

function ApplyRobotCrouchAim(int CameraYaw)
{
    local coords Head, Spine;
    local vector Forward;
    local rotator HeadAim, SpineRotation;
    local int YawError, Correction;

    if (!ClassIsChildOf(Species, class'Species_Bot') || Mesh == None || bHidden
        || SpineBone1 == '' || HeadBone == '' || bRobotCrouchAimApplied)
        return;

    // Keep correcting while the stock pose blends back to standing.
    if (bIsCrouched)
        CrouchAimUntil = Level.TimeSeconds + 0.25 * Level.TimeDilation;
    if (Level.TimeSeconds >= CrouchAimUntil)
        return;

    Head = GetBoneCoords(HeadBone);
    Forward = -Head.YAxis * vect(1,1,0);
    if (VSize(Forward) <= 0.35 || VSize(Head.Origin - Location) > 100.0
        || (Forward dot vector(Rotation)) <= 0.0)
        return;

    HeadAim = rotator(Forward);
    YawError = ((HeadAim.Yaw - CameraYaw + 32768) & 65535) - 32768;
    Correction = Clamp(Clamp(YawError, -CrouchAimDeadZone, CrouchAimDeadZone) - YawError,
        -MaxCrouchAimCorrection, MaxCrouchAimCorrection);
    if (Correction == 0)
        return;

    Spine = GetBoneCoords(SpineBone1);
    SpineRotation = OrthoRotation(Spine.XAxis, Spine.YAxis, Spine.ZAxis);
    SpineRotation.Yaw += Correction;
    SetBoneDirection(SpineBone1, SpineRotation,, 1.0, 1);
    BoneRefresh();
    bRobotCrouchAimApplied = true;
}

function PlayWeaponSwitch(Weapon NewWeapon)
{
    ++WeaponSwitchSequence;
    NetUpdateTime = Level.TimeSeconds - 1.0;
    Super.PlayWeaponSwitch(NewWeapon);
}

simulated event SetAnimAction(name NewAction)
{
    // The sequence also covers consecutive switches with the same AnimAction.
    if (NewAction != 'Weapon_Switch' || Role == ROLE_Authority)
        Super.SetAnimAction(NewAction);
}

simulated function SpecialDrawCrosshair(Canvas C)
{
    local SV_Player PC;
    local HudCDeathmatch H;

    PC = SV_Player(Level.GetLocalPlayerController());
    if (PC == None || PC.ShoulderCrosshairPawn != self)
    {
        Super.SpecialDrawCrosshair(C);
        return;
    }

    H = HudCDeathmatch(PC.myHUD);
    if (H == None || !H.bCrosshairShow)
        return;

    // Use the normal HUD crosshair, then draw the obstruction marker over it.
    bSpecialCrosshair = false;
    H.DrawCrosshair(C);
    bSpecialCrosshair = true;
    PC.DrawShoulderObstruction(C);
}

function TakeDamage(int Damage, Pawn EventInstigator, vector HitLocation, vector Momentum,
    class<DamageType> DamageType)
{
    local SV_Player PC;
    local vector Push;

    if (EventInstigator == self && Momentum.Z > 0.0 && ClassIsChildOf(DamageType, class'WeaponDamageType'))
    {
        Push = AVRiLSelfPushDirection;
        if (Push == vect(0,0,0))
        {
            PC = SV_Player(Controller);
            if (PC != None)
                Push = PC.ShoulderSelfPush();
            if (Push.Z < 0.5 || (Push.Z < 0.9 && (Push dot Normal(Momentum)) < 0.65))
                Push = vect(0,0,0);
        }
        if (Push != vect(0,0,0))
            Momentum = VSize(Momentum) * Push;
    }
    Super.TakeDamage(Damage, EventInstigator, HitLocation, Momentum, DamageType);
}


simulated function bool PointOfView()
{
    local SV_Player PC;

    // Restart and ClientRestart both use this preference when spawning a pawn.
    PC = SV_Player(Controller);
    if (PC == None)
        PC = SV_Player(Level.GetLocalPlayerController());
    if (PC != None && PC.Pawn == self)
        return true;
    return Super.PointOfView();
}

function bool Dodge(eDoubleClickDir Direction)
{
    local SV_Player PC;
    local rotator Body, Aim;
    local bool bResult, bRotated;

    PC = SV_Player(Controller);
    if (PC == None)
        return Super.Dodge(Direction);
    Body = Rotation;
    Aim = Body;
    Aim.Yaw = PC.DodgeYaw(Body.Yaw);
    bRotated = (Aim.Yaw & 65535) != (Body.Yaw & 65535) && SetRotation(Aim);
    bResult = Super.Dodge(Direction);
    if (bRotated && !bDeleteMe)
        SetRotation(Body);
    if (bResult && !bDeleteMe && !PC.bUpdating && PC.IsPoseLogTarget(self))
        Log("dodge t=" $ Level.TimeSeconds $ " pawn=" $ self $ " dir=" $ Direction, 'SV_POSE');
    return bResult;
}

simulated function Tick(float DT)
{
    Super.Tick(DT);
    if (Role < ROLE_Authority && LastWeaponSwitchSequence != WeaponSwitchSequence)
    {
        LastWeaponSwitchSequence = WeaponSwitchSequence;
        if (Health > 0 && DrivenVehicle == None)
            Super.SetAnimAction('Weapon_Switch');
    }

}
