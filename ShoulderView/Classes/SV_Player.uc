class SV_Player extends xPlayer config(user);

var transient Weapon ZoomSoundWeapon;
var transient float NextZoomInSoundTime;

var config bool bShoulderView;
var transient float ReplayDodgeTime;

struct DodgeSample
{
    var float Time;
    var int Yaw;
    var Pawn Body;
};
var transient DodgeSample Dodges[16];
var transient int NextDodge;

var config float ShieldChargeSize, ShieldChargeSpread, ShieldChargeDrawScale;
var config float ShoulderDistance, HRLinkFlashScale, HRShockFlashScale, HRShockFlashDuration, HRMinigunPickupScale;
var config vector HRMinigunPickupSpinCenter;
var config float ShoulderSide;
var config float ShoulderCrosshairRange;
const ShoulderTorsoPitchRange = 1.35;
const ShoulderTorsoExtensionStart = 0.65;
var transient byte ShoulderObstructionAlpha;
var bool bShowShoulderObstruction;
var transient bool bManualShoulderDistance, bManualShoulderSide;
var transient float ManualShoulderDistance, ManualShoulderSide;
var transient float ShoulderPreset, DistanceFrom, DistanceStart, DistanceDuration;
var transient int ShoulderCycleRequest;
var bool bServerAllowsBehindView, bDisableFirstPersonView;
const ShoulderHeight = 0.0;
var transient bool bShoulderAim;
var transient bool bShoulderDeath;
var transient bool bShoulderWasRendered;
var transient Pawn ShoulderBody, ShoulderHiddenPawn;
var transient SV_Pawn ShoulderCrosshairPawn;
var transient Actor ShoulderHiddenAttachment;
var transient Weapon ShoulderMuzzleWeapon;
var transient vector ShoulderMuzzleOffset;
var transient bool bShoulderPawnWasHidden, bShoulderAttachmentWasHidden;
var transient vector ShoulderLastPivot;
var transient rotator ShoulderViewRotation;
var transient vector ShoulderAimPoint;
var transient rotator RemoteShoulderAim;
var transient Pawn RemoteShoulderAimPawn;
var transient float RemoteShoulderAimTime, RemoteShoulderViewTime, NextShoulderAimSample;
var transient float RemoteShoulderDistance, RemoteShoulderSide;
var transient Weapon BeamViewWeapon;
var transient rotator BeamViewRotation;
var transient float BeamViewTime, BeamViewDistance, BeamViewSide;
var transient float PoseLogUntil, NextPoseLogSample;
var transient float CameraLogUntil;
var transient SV_Pawn ShoulderDrawPawn;
var transient ShieldEffect3rd ShoulderDrawDome, ShoulderSampleDome;
var transient float ShoulderDomeRelativeZ, ShoulderDomePawnZ, ShoulderDomeSampleTime;
var transient int ShoulderDomePitch;
var transient bool bShoulderDomeCrouched;
var transient SV_ShieldDomeRender ShieldDomeRender;
var transient vector ShoulderDrawPawnPivot, ShoulderDrawDomeLocation;
var transient SV_Pawn RobotCrouchPawn;
var transient float RemoteEyeOffset, BeamEyeOffset;
const MaxShoulderEyeOffset = 64.0;



replication
{
    reliable if (Role < ROLE_Authority)
        ServerShoulderDodgeYaw, ServerCycleShoulderDistance;
    unreliable if (Role < ROLE_Authority)
        ServerSampleShoulderAim;
    reliable if (Role == ROLE_Authority)
        ClientCorrectShoulderCycle;
    reliable if (Role == ROLE_Authority && bNetOwner)
        bServerAllowsBehindView, bDisableFirstPersonView, bShowShoulderObstruction;
}

simulated event PostBeginPlay()
{
    Super.PostBeginPlay();
    if (Role == ROLE_Authority && Level.Game != None)
        bServerAllowsBehindView = Level.Game.bAllowBehindView;
}

simulated function bool CanCycleShoulder()
{
    return Pawn != None && Pawn.Health > 0 && Vehicle(Pawn) == None
        && !IsInState('GameEnded') && !IsInState('RoundEnded');
}

simulated function bool IsFirstPersonViewDisabled()
{
    return bDisableFirstPersonView && CanCycleShoulder() && ViewTarget == Pawn;
}

function bool CanChangeShoulderView()
{
    return Level.NetMode == NM_Standalone || bDemoOwner || bServerAllowsBehindView
        || IsA('Admin') || (PlayerReplicationInfo != None
        && (PlayerReplicationInfo.bOnlySpectator || PlayerReplicationInfo.bAdmin));
}

simulated function float NextShoulderPreset()
{
    if (!bBehindView)
        return 50.0;
    if (ShoulderPreset == 50.0)
        return 90.0;
    if (ShoulderPreset == 130.0)
    {
        if (IsFirstPersonViewDisabled())
            return 50.0;
        return 0.0;
    }
    return 130.0;
}

exec function ToggleBehindView()
{
    local float NextDistance;

    if ((!bShoulderView && !bDisableFirstPersonView) || !CanCycleShoulder() || ViewTarget != Pawn)
    {
        Super.ToggleBehindView();
        return;
    }

    ++ShoulderCycleRequest;
    if (Level.NetMode != NM_Client)
    {
        ServerCycleShoulderDistance(ShoulderCycleRequest, bBehindView, ShoulderPreset);
        return;
    }

    if (CanChangeShoulderView())
    {
        NextDistance = NextShoulderPreset();
        ApplyLocalShoulderCycle(NextDistance > 0.0, NextDistance);
    }
    ServerCycleShoulderDistance(ShoulderCycleRequest, bBehindView, ShoulderPreset);
}

exec function BehindView(bool B)
{
    if (B || !IsFirstPersonViewDisabled())
        Super.BehindView(B);
}

function ServerToggleBehindView()
{
    if (!bBehindView || !IsFirstPersonViewDisabled())
        Super.ServerToggleBehindView();
}

function ClientSetBehindView(bool B)
{
    Super.ClientSetBehindView(B || IsFirstPersonViewDisabled());
}

function ServerCycleShoulderDistance(int Request, bool bClientBehindView, float ClientPreset)
{
    local bool bNextBehindView;
    local float NextDistance;

    if (Level.Game != None)
        bServerAllowsBehindView = Level.Game.bAllowBehindView;

    if (CanCycleShoulder() && CanChangeShoulderView())
    {
        NextDistance = NextShoulderPreset();
        bNextBehindView = NextDistance > 0.0;
        if (Viewport(Player) != None)
        {
            ApplyLocalShoulderCycle(bNextBehindView, NextDistance);
            return;
        }

        ApplyShoulderPreset(NextDistance, bBehindView);
        bBehindView = bNextBehindView;
    }

    if (Viewport(Player) == None && (bClientBehindView != bBehindView || ClientPreset != ShoulderPreset))
        ClientCorrectShoulderCycle(Request, bBehindView, ShoulderPreset);
}

function ClientCorrectShoulderCycle(int Request, bool bNewBehindView, float Distance)
{
    // An older reply must not interrupt a newer local F4 press.
    if (Request == ShoulderCycleRequest && CanCycleShoulder() && ViewTarget == Pawn
        && (bNewBehindView != bBehindView || Distance != ShoulderPreset))
        ApplyLocalShoulderCycle(bNewBehindView, Distance);
}

function ApplyLocalShoulderCycle(bool bNewBehindView, float Distance)
{
    if (!bNewBehindView && IsFirstPersonViewDisabled())
    {
        bNewBehindView = true;
        Distance = 50.0;
    }
    if (Distance != ShoulderPreset || bNewBehindView != bBehindView)
        ApplyShoulderPreset(Distance, bBehindView);
    if (bNewBehindView != bBehindView)
        ClientSetBehindView(bNewBehindView);

    if (UsesShoulderView())
    {
        if (!bShoulderAim)
            ShoulderViewRotation = Rotation;
        bShoulderAim = true;
        RefreshShoulderAim();
    }
    else if (bShoulderAim && !bBehindView)
    {
        SetRotation(ShoulderViewRotation);
        bShoulderAim = false;
    }
}

simulated function ApplyShoulderPreset(float Distance, bool bBlend)
{
    DistanceFrom = CurrentShoulderDistance();
    bManualShoulderDistance = false;
    bManualShoulderSide = false;
    DistanceStart = Level.TimeSeconds;
    DistanceDuration = 0.0;
    if (bBlend && Distance > 0.0)
        DistanceDuration = 0.15 * Level.TimeDilation;
    ShoulderPreset = Distance;
}

simulated function float CurrentShoulderDistance()
{
    local float Alpha;

    if (bManualShoulderDistance)
        return ManualShoulderDistance;
    if (ShoulderPreset == 0.0)
        return ShoulderDistance;
    if (DistanceDuration <= 0.0 || Level.TimeSeconds >= DistanceStart + DistanceDuration)
        return ShoulderPreset;
    Alpha = FClamp((Level.TimeSeconds - DistanceStart) / DistanceDuration, 0.0, 1.0);
    return DistanceFrom + (ShoulderPreset - DistanceFrom) * Alpha * Alpha * (3.0 - 2.0 * Alpha);
}

simulated function float CurrentShoulderSide()
{
    if (bManualShoulderSide)
        return ManualShoulderSide;
    return ShoulderSide;
}

simulated function bool UsesShoulderView()
{
    return (bShoulderView || bDisableFirstPersonView) && bBehindView && Pawn != None && ViewTarget == Pawn
        && Pawn.Health > 0 && Pawn.IsLocallyControlled() && !bFreeCamera
        && !bInterpolating && !Pawn.bInterpolating && Vehicle(Pawn) == None;
}

simulated function bool IsShoulderShot()
{
    return Pawn != None && Vehicle(Pawn) == None && bBehindView
        && ((Role == ROLE_Authority && !Pawn.IsLocallyControlled())
            || (bShoulderAim && UsesShoulderView()));
}

simulated function rotator GetViewRotation()
{
    if (IsShoulderShot())
        return Rotation;
    return Super.GetViewRotation();
}

function rotator AdjustAim(FireProperties Ammunition, vector Start, int Error)
{
    if (!IsShoulderShot())
        return Super.AdjustAim(Ammunition, Start, Error);

    return ShoulderAimForShot(Start);
}

function rotator ShoulderAimForShot(vector Start)
{
    local vector Camera;
    local rotator Aim;

    if (Pawn.IsLocallyControlled())
        return ShoulderAimFrom(Start);
    if (GetProjectileCamera(Camera, Aim))
        return AimAtShoulderPoint(Start, ShoulderWorldAimPoint(Camera, Aim), Aim);

    return Rotation;
}

simulated function vector ShoulderWorldAimPoint(vector Camera, rotator Aim)
{
    local vector End, Hit, HitNormal;

    End = Camera + 16384.0 * vector(Aim);
    if (Pawn.Trace(Hit, HitNormal, End, Camera, false) != None)
        return Hit;
    return End;
}

simulated function bool GetLocalShotView(out int Pitch, out int Yaw, out float Distance, out float Side, out float ViewTime, out float EyeOffset)
{
    if (!bShoulderAim || !UsesShoulderView())
        return false;

    // Send the full engine angle in each axis to keep the shot on the rendered ray.
    Pitch = ShoulderViewRotation.Pitch & 65535;
    Yaw = ShoulderViewRotation.Yaw & 65535;
    ViewTime = Level.TimeSeconds;
    Distance = CurrentShoulderDistance();
    Side = CurrentShoulderSide();
    EyeOffset = ShoulderEyeOffset();
    return true;
}

function RecordBeamView(Weapon W, int Pitch, int Yaw, float Distance, float Side, float ViewTime, float EyeOffset)
{
    if (!IsShoulderShot() || !CanChangeShoulderView() || W == None || W.Instigator != Pawn
        || Distance < 0.0 || Distance > 150.0 || Abs(Side) > 50.0)
        return;

    RecordShoulderAim(Pitch, Yaw, Distance, Side, ViewTime, EyeOffset);
    BeamViewWeapon = W;
    BeamViewTime = Level.TimeSeconds;
    BeamViewRotation.Pitch = Pitch & 65535;
    BeamViewRotation.Yaw = Yaw & 65535;
    BeamViewRotation.Roll = 0;
    BeamViewDistance = Distance;
    BeamViewSide = Side;
    BeamEyeOffset = FClamp(EyeOffset, -MaxShoulderEyeOffset, MaxShoulderEyeOffset);
}

function bool GetBeamCamera(Weapon W, out vector Camera, out rotator Aim)
{
    if (IsShoulderShot() && BeamViewWeapon == W && !Pawn.IsLocallyControlled())
    {
        BeamViewWeapon = None;
        if (Level.TimeSeconds - BeamViewTime <= 0.25 * Level.TimeDilation
            && (vector(BeamViewRotation) dot vector(Rotation)) > 0.0)
        {
            Aim = BeamViewRotation;
            Camera = ClipShoulderCamera(Aim, ShoulderEye(BeamEyeOffset),
                BeamViewDistance, BeamViewSide);
            return true;
        }
    }

    return GetProjectileCamera(Camera, Aim);
}

function ServerSampleShoulderAim(int Pitch, int Yaw, float Distance, float Side, float ViewTime, float EyeOffset)
{
    RecordShoulderAim(Pitch, Yaw, Distance, Side, ViewTime, EyeOffset);
}

function RecordShoulderAim(int Pitch, int Yaw, float Distance, float Side, float ViewTime, float EyeOffset)
{
    if (!IsShoulderShot() || !CanChangeShoulderView()
        || Distance < 0.0 || Distance > 150.0 || Abs(Side) > 50.0)
        return;

    if (RemoteShoulderAimPawn == Pawn && ViewTime < RemoteShoulderViewTime)
        return;

    RemoteShoulderViewTime = ViewTime;
    RemoteShoulderAim.Pitch = Pitch & 65535;
    RemoteShoulderAim.Yaw = Yaw & 65535;
    RemoteShoulderAim.Roll = 0;
    RemoteShoulderDistance = Distance;
    RemoteShoulderSide = Side;
    RemoteEyeOffset = FClamp(EyeOffset, -MaxShoulderEyeOffset, MaxShoulderEyeOffset);
    RemoteShoulderAimPawn = Pawn;
    RemoteShoulderAimTime = Level.TimeSeconds;
}

function vector ShoulderSelfPush()
{
    local vector Camera;
    local rotator Aim;

    if (GetProjectileCamera(Camera, Aim))
        return -vector(Aim);
    return vect(0,0,0);
}

simulated function bool GetProjectileCamera(out vector Camera, out rotator Aim)
{
    local vector Eye, AimPoint, Hit, HitNormal;
    local int i;

    if (!IsShoulderShot())
        return false;
    if (Pawn.IsLocallyControlled())
    {
        Aim = ShoulderViewRotation;
        Camera = ShoulderLocation(Aim);
        return true;
    }

    if (RemoteShoulderAimPawn == Pawn
        && Level.TimeSeconds - RemoteShoulderAimTime <= 0.25 * Level.TimeDilation
        && (vector(RemoteShoulderAim) dot vector(Rotation)) > 0.0)
    {
        Aim = RemoteShoulderAim;
        Camera = ClipShoulderCamera(Aim, ShoulderEye(RemoteEyeOffset),
            RemoteShoulderDistance, RemoteShoulderSide);
        return true;
    }

    // Fall back to stock movement aim when no camera sample is available.
    // Actors on this ray would make each projectile deflect subsequent shots.
    Eye = Pawn.Location + Pawn.EyePosition();
    Aim = Rotation;
    AimPoint = Eye + 16384.0 * vector(Aim);
    if (Pawn.Trace(Hit, HitNormal, AimPoint, Eye, false) != None)
        AimPoint = Hit;
    for (i = 0; i < 4; i++)
    {
        Camera = ShoulderLocation(Aim);
        if (((AimPoint - Camera) dot vector(Aim)) <= 1.0)
            return false;
        Aim = rotator(AimPoint - Camera);
    }
    Camera = ShoulderLocation(Aim);
    return (vector(Aim) dot vector(Rotation)) >= 0.86;
}

function ServerShoulderDodgeYaw(float MoveTime, int Yaw)
{
    if (!bBehindView || Pawn == None || MoveTime <= 0.0
        || MoveTime < CurrentTimeStamp - 0.01 || Yaw < 0 || Yaw > 65535)
        return;
    RememberDodgeYaw(MoveTime, Yaw);
}

function RememberDodgeYaw(float MoveTime, int Yaw)
{
    Dodges[NextDodge].Time = MoveTime;
    Dodges[NextDodge].Yaw = Yaw;
    Dodges[NextDodge].Body = Pawn;
    NextDodge = (NextDodge + 1) % ArrayCount(Dodges);
}

function int SavedDodgeYaw(float MoveTime, int Fallback, bool bServer)
{
    local int i, Best;
    local float Difference, Nearest;

    if (MoveTime <= 0.0)
        return Fallback;
    Best = -1;
    Nearest = 0.003;
    for (i = 0; i < ArrayCount(Dodges); i++)
    {
        if (Dodges[i].Body != Pawn)
            continue;
        Difference = Abs(Dodges[i].Time - MoveTime);
        if (Difference < Nearest)
        {
            Best = i;
            Nearest = Difference;
        }
    }
    if (Best < 0)
        return Fallback;
    if (bServer && Abs(((Dodges[Best].Yaw - Rotation.Yaw + 32768) & 65535) - 32768) > 16400)
        return Fallback;
    return Dodges[Best].Yaw;
}

function int DodgeYaw(int BodyYaw)
{
    local int Yaw;

    if (bUpdating)
        return SavedDodgeYaw(ReplayDodgeTime, BodyYaw, false);
    if (Role == ROLE_Authority && Pawn != None && !Pawn.IsLocallyControlled())
    {
        if (bBehindView)
            return SavedDodgeYaw(CurrentTimeStamp, BodyYaw, true);
        return BodyYaw;
    }
    if (!bShoulderAim || !UsesShoulderView())
        return BodyYaw;

    Yaw = ShoulderViewRotation.Yaw & 65535;
    if (Abs(((Yaw - Rotation.Yaw + 32768) & 65535) - 32768) > 16384)
        Yaw = Rotation.Yaw & 65534;
    if (Role < ROLE_Authority)
    {
        RememberDodgeYaw(Level.TimeSeconds, Yaw);
        ServerShoulderDodgeYaw(Level.TimeSeconds, Yaw);
    }
    return Yaw;
}

function ClientUpdatePosition()
{
    local SavedMove CurrentMove;
    local int realbRun, realbDuck;
    local bool bRealJump;

	// Dont do any network position updates on things running PHYS_Karma
	if( Pawn != None && (Pawn.Physics == PHYS_Karma || Pawn.Physics == PHYS_KarmaRagDoll) )
		return;

    bUpdatePosition = false;
    realbRun= bRun;
    realbDuck = bDuck;
    bRealJump = bPressedJump;
    CurrentMove = SavedMoves;
    bUpdating = true;

    while ( CurrentMove != None )
    {
		if ( (PendingMove == CurrentMove) && (Pawn != None) )
			PendingMove.SetInitialPosition(Pawn);
        if ( CurrentMove.TimeStamp <= CurrentTimeStamp )
        {
            SavedMoves = CurrentMove.NextMove;
            CurrentMove.NextMove = FreeMoves;
            FreeMoves = CurrentMove;
            FreeMoves.Clear();
            CurrentMove = SavedMoves;
        }
        else
        {
            ReplayDodgeTime = CurrentMove.TimeStamp;
            MoveAutonomous(CurrentMove.Delta, CurrentMove.bRun, CurrentMove.bDuck, CurrentMove.bPressedJump, CurrentMove.bDoubleJump, CurrentMove.DoubleClickMove, CurrentMove.Acceleration, rot(0,0,0));
            ReplayDodgeTime = 0.0;
			if ( Pawn != None )
			{
				CurrentMove.SavedLocation = Pawn.Location;
				CurrentMove.SavedVelocity = Pawn.Velocity;
				CurrentMove.EndBase = Pawn.Base;
				if ( (CurrentMove.EndBase != None) && !CurrentMove.EndBase.bWorldGeometry )
					CurrentMove.SavedRelativeLocation = Pawn.Location - CurrentMove.EndBase.Location;
			}
            CurrentMove = CurrentMove.NextMove;
        }
    }

    bUpdating = false;
    bDuck = realbDuck;
    bRun = realbRun;
    bPressedJump = bRealJump;
}

simulated function vector ShoulderLocation(rotator ViewRotation)
{
    return ClipShoulderCamera(ViewRotation, ShoulderEye(ShoulderEyeOffset()), CurrentShoulderDistance(), CurrentShoulderSide());
}

simulated function float ShoulderEyeOffset()
{
    local SV_Pawn P;
    local float Height;

    P = SV_Pawn(Pawn);
    Height = Pawn.BaseEyeHeight;
    if (P != None)
    {
        Height = P.ShoulderStanceEyeHeight(P.bIsCrouched);
        if (P.bShoulderEyeSampled)
            Height += P.ShoulderStepOffset + P.ShoulderCrouchOffset + P.ShoulderLandingOffset;
    }
    return FClamp(Height - Pawn.default.BaseEyeHeight, -MaxShoulderEyeOffset, MaxShoulderEyeOffset);
}

simulated function vector ShoulderEye(float EyeOffset)
{
    return Pawn.Location + (Pawn.default.BaseEyeHeight + EyeOffset) * vect(0,0,1);
}

simulated function vector ShoulderClip(rotator ViewRotation, vector Eye)
{
    return ClipShoulderCamera(ViewRotation, Eye, CurrentShoulderDistance(), CurrentShoulderSide());
}

simulated function vector ClipShoulderCamera(rotator ViewRotation, vector Eye, float CameraDistance, float CameraSide,
    optional bool bLogCamera)
{
    local vector X, Y, Z, Goal, Hit, HitNormal, Travel, Camera;
    local float Distance, ClearDistance, ExtentClearDistance, Approach;
    local Actor ExtentBlocker, LineBlocker;

    ViewRotation.Roll = 0;
    GetAxes(ViewRotation, X, Y, Z);
    Goal = Eye - CameraDistance * X + CameraSide * Y + ShoulderHeight * vect(0,0,1);
    Travel = Normal(Goal - Eye);
    Distance = VSize(Goal - Eye);
    ClearDistance = Distance;
    ExtentBlocker = Trace(Hit, HitNormal, Goal, Eye, false, vect(14,14,14));
    if (ExtentBlocker != None)
        ClearDistance = FMin(ClearDistance, ((Hit - Eye) dot Travel) - 4.0);
    ExtentClearDistance = ClearDistance;

    // Some surfaces block a line trace but do not block an extent trace.
    // Convert the wall-normal gap to travel distance, even at grazing angles.
    LineBlocker = Trace(Hit, HitNormal, Goal, Eye, false);
    if (LineBlocker != None)
    {
        Approach = FMax(0.15, Abs(Travel dot HitNormal));
        ClearDistance = FMin(ClearDistance, ((Hit - Eye) dot Travel) - 14.0 / Approach);
    }
    ClearDistance = FClamp(ClearDistance, 0.0, Distance);
    Camera = Eye + Travel * ClearDistance;
    if (bLogCamera)
        LogShoulderCamera(ViewRotation, Eye, Goal, Camera, Distance, ExtentClearDistance, ClearDistance,
            ExtentBlocker, LineBlocker);
    return Camera;
}

simulated function LogShoulderCamera(rotator ViewRotation, vector Eye, vector Goal, vector Camera,
    float Distance, float ExtentClearDistance, float ClearDistance, Actor ExtentBlocker, Actor LineBlocker)
{
    local SV_Pawn P;
    local float StepOffset, CrouchOffset, LandingOffset, ModelOffset, BaseVelocityZ;

    P = SV_Pawn(Pawn);
    if (P != None && P.bShoulderEyeSampled)
    {
        StepOffset = P.ShoulderStepOffset;
        CrouchOffset = P.ShoulderCrouchOffset;
        LandingOffset = P.ShoulderLandingOffset;
    }
    if (ShoulderDrawPawn != None)
        ModelOffset = ShoulderDrawPawn.PrePivot.Z - ShoulderDrawPawnPivot.Z;
    if (Pawn.Base != None)
        BaseVelocityZ = Pawn.Base.Velocity.Z;
    Log("t=" $ Level.TimeSeconds $ " physics=" $ Pawn.Physics $ " crouch=" $ int(Pawn.bIsCrouched)
        $ " pawn=" $ Pawn.Location $ " vz=" $ Pawn.Velocity.Z $ " base=" $ Pawn.Base $ " baseVz=" $ BaseVelocityZ
        $ " collisionHeight=" $ Pawn.CollisionHeight $ " baseEyeHeight=" $ Pawn.BaseEyeHeight
        $ " stepOffset=" $ StepOffset $ " crouchOffset=" $ CrouchOffset
        $ " landingOffset=" $ LandingOffset $ " modelOffset=" $ ModelOffset
        $ " pitch=" $ Normalize(ViewRotation).Pitch $ " eyeZ=" $ Eye.Z $ " goalZ=" $ Goal.Z
        $ " cameraZ=" $ Camera.Z $ " clipDz=" $ (Camera.Z - Goal.Z)
        $ " distance=" $ Distance $ " extentClear=" $ ExtentClearDistance $ " clear=" $ ClearDistance
        $ " extentBlocker=" $ ExtentBlocker $ " lineBlocker=" $ LineBlocker, 'SV_CAM');
}

simulated function RestoreShoulderMeshes()
{
    if (ShoulderHiddenPawn != None && !ShoulderHiddenPawn.bDeleteMe)
        ShoulderHiddenPawn.bHidden = bShoulderPawnWasHidden;
    if (ShoulderHiddenAttachment != None && !ShoulderHiddenAttachment.bDeleteMe)
        ShoulderHiddenAttachment.bHidden = bShoulderAttachmentWasHidden;
    ShoulderHiddenPawn = None;
    ShoulderHiddenAttachment = None;
    ShoulderMuzzleWeapon = None;
}

function UpdateShoulderMeshes(vector CameraLocation)
{
    local vector Offset;
    local float Padding;
    local Actor Attachment;

    // Only change visibility where it cannot replicate to other players.
    if (Level.NetMode != NM_Client && Level.NetMode != NM_Standalone)
        return;

    if (ShoulderHiddenPawn != Pawn)
        RestoreShoulderMeshes();
    Offset = CameraLocation - Pawn.Location;
    Padding = 6.0;
    if (ShoulderHiddenPawn == Pawn)
        Padding += 8.0;
    if (VSize(Offset * vect(1,1,0)) > Pawn.CollisionRadius + Padding
        || Abs(Offset.Z) > Pawn.CollisionHeight + Padding)
    {
        RestoreShoulderMeshes();
        return;
    }

    if (ShoulderHiddenPawn == None)
    {
        ShoulderHiddenPawn = Pawn;
        bShoulderPawnWasHidden = Pawn.bHidden;
        CaptureShoulderMuzzle();
    }
    Pawn.bHidden = true;

    if (Pawn.Weapon != None)
        Attachment = Pawn.Weapon.ThirdPersonActor;
    if (Attachment != ShoulderHiddenAttachment)
    {
        if (ShoulderHiddenAttachment != None && !ShoulderHiddenAttachment.bDeleteMe)
            ShoulderHiddenAttachment.bHidden = bShoulderAttachmentWasHidden;
        ShoulderHiddenAttachment = Attachment;
        if (Attachment != None)
            bShoulderAttachmentWasHidden = Attachment.bHidden;
    }
    if (Attachment != None)
        Attachment.bHidden = true;
}

function CaptureShoulderMuzzle()
{
    local xWeaponAttachment Attachment;
    local vector Tip;

    if (Pawn.Weapon == None || xPawn(Pawn) == None)
        return;
    Attachment = xPawn(Pawn).WeaponAttachment;
    if (Attachment == None || Attachment.bHidden || Level.TimeSeconds - Attachment.LastRenderTime > 0.15)
        return;

    Tip = Attachment.GetTipLocation() - Pawn.Location;
    if (VSize(Tip) > 128.0)
        return;
    ShoulderMuzzleWeapon = Pawn.Weapon;
    ShoulderMuzzleOffset = Tip << Rotation;
}

simulated function bool HiddenShoulderMuzzle(Pawn Shooter, out vector Muzzle)
{
    local vector X, Y, Z;

    if (Shooter == None || Shooter != Pawn || Shooter != ShoulderHiddenPawn || !UsesShoulderView())
        return false;

    if (ShoulderMuzzleWeapon != None && ShoulderMuzzleWeapon == Shooter.Weapon)
        Muzzle = Shooter.Location + (ShoulderMuzzleOffset >> Rotation);
    else
    {
        GetAxes(Rotation, X, Y, Z);
        Muzzle = Shooter.Location + Shooter.EyePosition() + 25.0 * X + 10.0 * Y - 8.0 * Z;
    }
    return true;
}

simulated function bool UsesStatsOrbit()
{
    return bShoulderView && bBehindView && Viewport(Player) != None
        && IsInState('GameEnded');
}

function CalcBehindView(out vector CameraLocation, out rotator CameraRotation, float Dist)
{
    if (UsesStatsOrbit())
    {
        Super.CalcBehindView(CameraLocation, CameraRotation, Dist);
        return;
    }

    if (bShoulderAim && UsesShoulderView())
    {
        ShoulderBody = Pawn;
        bShoulderWasRendered = true;
        ShoulderLastPivot = ShoulderEye(ShoulderEyeOffset());
        CameraRotation = ShoulderViewRotation;
        CameraLocation = ClipShoulderCamera(CameraRotation, ShoulderLastPivot, CurrentShoulderDistance(),
            CurrentShoulderSide(), Level.TimeSeconds < CameraLogUntil && Viewport(Player) != None);
        return;
    }
    Super.CalcBehindView(CameraLocation, CameraRotation, Dist);
}

function ApplyShoulderStepVisuals()
{
    local SV_Pawn P;
    local vector Offset;

    P = SV_Pawn(Pawn);
    if (P == None || !P.bShoulderEyeSampled || P.ShoulderStepOffset == 0.0)
        return;

    Offset.Z = P.ShoulderStepOffset;
    ShoulderDrawPawn = P;
    ShoulderDrawPawnPivot = P.PrePivot;
    P.PrePivot += Offset;
    P.BoneRefresh();

}

function ApplyShoulderDomeVisual()
{
    local ShieldAttachment Attachment;
    local ShieldEffect3rd Dome;
    local vector Offset, OriginalLocation;

    RestoreShoulderDomeVisual();
    if (bShoulderAim && UsesShoulderView() && !UsesStatsOrbit() && xPawn(Pawn) != None && !Pawn.bHidden)
    {
        Attachment = ShieldAttachment(xPawn(Pawn).WeaponAttachment);
        if (Attachment != None)
            Dome = Attachment.ShieldEffect3rd;
    }
    if (Dome == None || Dome.bDeleteMe || Dome.bHidden)
    {
        ShoulderSampleDome = None;
        return;
    }

    OriginalLocation = Dome.Location;
    // Preserve the aim-relative height while the pawn moves vertically on the ground.
    if (ShoulderSampleDome != Dome || Pawn.Physics != PHYS_Walking
        || ShoulderDomePitch != (Dome.Rotation.Pitch & 65535)
        || bShoulderDomeCrouched != Pawn.bIsCrouched
        || (ShoulderDomeSampleTime != Level.TimeSeconds && Abs(Pawn.Location.Z - ShoulderDomePawnZ) < 0.01))
        ShoulderDomeRelativeZ = OriginalLocation.Z - Pawn.Location.Z;

    ShoulderSampleDome = Dome;
    ShoulderDomePitch = Dome.Rotation.Pitch & 65535;
    bShoulderDomeCrouched = Pawn.bIsCrouched;
    ShoulderDomeSampleTime = Level.TimeSeconds;
    ShoulderDomePawnZ = Pawn.Location.Z;
    Offset.Z = Pawn.Location.Z + ShoulderDomeRelativeZ - OriginalLocation.Z;
    if (ShoulderDrawPawn == Pawn)
        Offset.Z += Pawn.PrePivot.Z - ShoulderDrawPawnPivot.Z;
    if (Abs(Offset.Z) >= 0.01 && Dome.SetLocation(OriginalLocation + Offset))
    {
        ShoulderDrawDome = Dome;
        ShoulderDrawDomeLocation = OriginalLocation;
    }
    if (Level.TimeSeconds < CameraLogUntil)
        Log("t=" $ Level.TimeSeconds $ " domeOffset=" $ (Dome.Location.Z - OriginalLocation.Z)
            $ " requestedOffset=" $ Offset.Z $ " domeRelZ=" $ (Dome.Location.Z - Pawn.Location.Z), 'SV_CAM');
}

function RestoreShoulderDomeVisual()
{
    if (ShoulderDrawDome != None && !ShoulderDrawDome.bDeleteMe)
        ShoulderDrawDome.SetLocation(ShoulderDrawDomeLocation);
    ShoulderDrawDome = None;
}

function RestoreShoulderStepVisuals()
{
    if (ShoulderDrawPawn != None && !ShoulderDrawPawn.bDeleteMe)
    {
        ShoulderDrawPawn.PrePivot = ShoulderDrawPawnPivot;
        ShoulderDrawPawn.BoneRefresh();
    }
    ShoulderDrawPawn = None;
    RestoreShoulderDomeVisual();
}

function bool SkipClassicSniperZoomFade()
{
    return bBehindView && Pawn != None && ViewTarget == Pawn
        && ClassicSniperRifle(Pawn.Weapon) != None;
}

function StartZoomWithMax(float MaxZoomLevel)
{
    if (!SkipClassicSniperZoomFade())
    {
        Super.StartZoomWithMax(MaxZoomLevel);
        return;
    }

    DesiredZoomLevel = MaxZoomLevel;
    ZoomLevel = 0.0;
    bZooming = true;
}

function EndZoom()
{
    if (!SkipClassicSniperZoomFade())
    {
        Super.EndZoom();
        return;
    }

    bZooming = false;
    DesiredFOV = DefaultFOV;
}

function UpdateSniperZoomSound()
{
    local SniperRifle LightningGun;
    local ClassicSniperRifle Sniper;
    local float LastZoom;

    if (Viewport(Player) == None || Pawn == None || ViewTarget != Pawn || Pawn.Health <= 0)
    {
        ZoomSoundWeapon = None;
        return;
    }

    // Consume the FOV change before first-person RenderOverlays can play it again.
    LightningGun = SniperRifle(Pawn.Weapon);
    Sniper = ClassicSniperRifle(Pawn.Weapon);
    if (LightningGun != None)
    {
        LastZoom = LightningGun.LastFOV;
        LightningGun.LastFOV = DesiredFOV;
    }
    else if (Sniper != None)
    {
        LastZoom = Sniper.LastFOV;
        Sniper.LastFOV = DesiredFOV;
    }
    else
    {
        ZoomSoundWeapon = None;
        return;
    }

    if (ZoomSoundWeapon != Pawn.Weapon)
    {
        ZoomSoundWeapon = Pawn.Weapon;
        NextZoomInSoundTime = 0.0;
    }

    if (LastZoom <= 0.0)
        return;
    if (LastZoom > DesiredFOV && Level.TimeSeconds >= NextZoomInSoundTime)
    {
        ClientPlaySound(Sound'WeaponSounds.LightningGun.LightningZoomIn',,, SLOT_Misc);
        // Low-latency OpenAL makes frame-by-frame restarts audible as a buzz.
        NextZoomInSoundTime = Level.TimeSeconds + 0.05;
    }
    else if (LastZoom < DesiredFOV)
    {
        NextZoomInSoundTime = 0.0;
        ClientPlaySound(Sound'WeaponSounds.LightningGun.LightningZoomOut',,, SLOT_Misc);
    }
}

exec function TPSCameraLog(optional float Seconds)
{
    if (Seconds == 0.0)
        Seconds = 6.0;
    Seconds = FClamp(Seconds, 0.0, 15.0);
    CameraLogUntil = Level.TimeSeconds + Seconds * Level.TimeDilation;
    Log("capture seconds=" $ Seconds $ " map=" $ Level, 'SV_CAM');
    ClientMessage("TPS camera log " $ Seconds $ " s (SV_CAM)");
}

exec function TPSPoseLog(optional float Seconds)
{
    if (Seconds == 0.0)
        Seconds = 6.0;
    Seconds = FClamp(Seconds, 0.0, 15.0);
    PoseLogUntil = Level.TimeSeconds + Seconds;
    NextPoseLogSample = 0.0;
    ClientMessage("TPS pose log " $ Seconds $ " s (SV_POSE)");
}

simulated function bool IsPoseLogTarget(Pawn Subject)
{
    return Subject != None && Viewport(Player) != None && Level.TimeSeconds < PoseLogUntil
        && (Subject == ViewTarget || (ViewTarget == None && Subject == Pawn));
}

function string PoseBoneAngles(xPawn Subject, name Bone)
{
    local coords Axes;
    local rotator Angle;

    if (Bone == '')
        return "-";
    Axes = Subject.GetBoneCoords(Bone);
    if (VSize(Axes.XAxis) < 0.01 || VSize(Axes.YAxis) < 0.01 || VSize(Axes.ZAxis) < 0.01)
        return "-";
    Angle = Normalize(OrthoRotation(Axes.XAxis, Axes.YAxis, Axes.ZAxis) - Subject.Rotation);
    return string(Angle.Yaw) $ "," $ Angle.Pitch $ "," $ Angle.Roll;
}

function LogCharacterPose(xPawn Subject, rotator ViewRotation, vector ViewLocation)
{
    local name Legs, Torso;
    local float LegsFrame, TorsoFrame, Rate;
    local coords Pelvis, FootL, FootR;
    local string HeightSample;
    local xWeaponAttachment Attachment;
    local int Flash;

    if (!IsPoseLogTarget(Subject) || Subject.Mesh == None || Level.TimeSeconds < NextPoseLogSample)
        return;
    NextPoseLogSample = Level.TimeSeconds + 0.015 * Level.TimeDilation;
    if (string(Subject.Mesh) ~= "SkaarjAnims.Skaarj2")
    {
        Pelvis = Subject.GetBoneCoords('Bip01 Pelvis');
        FootL = Subject.GetBoneCoords('Bip01 L Foot');
        FootR = Subject.GetBoneCoords('Bip01 R Foot');
        HeightSample = " pawnZ=" $ Subject.Location.Z $ " cameraRelZ=" $ (ViewLocation.Z - Subject.Location.Z)
            $ " pelvisRelZ=" $ (Pelvis.Origin.Z - Subject.Location.Z)
            $ " footRelZ=" $ (FMin(FootL.Origin.Z, FootR.Origin.Z) - Subject.Location.Z)
            $ " collisionHeight=" $ Subject.CollisionHeight;
    }
    Subject.GetAnimParams(0, Legs, LegsFrame, Rate);
    Subject.GetAnimParams(1, Torso, TorsoFrame, Rate);
    Attachment = Subject.WeaponAttachment;
    Flash = -1;
    if (Attachment != None)
        Flash = Attachment.FlashCount;
    Log("t=" $ Level.TimeSeconds $ " pawn=" $ Subject $ " mesh=" $ Subject.Mesh
        $ " crouch=" $ int(Subject.bIsCrouched) $ " flash=" $ Flash $ " fireState=" $ int(Subject.FireState)
        $ " body=" $ Subject.Rotation $ " camera=" $ ViewRotation $ " viewPitch=" $ Subject.ViewPitch
        $ " legs=" $ Legs $ "@" $ LegsFrame $ " torso=" $ Torso $ "@" $ TorsoFrame
        $ " fireRoot=" $ PoseBoneAngles(Subject, Subject.FireRootBone)
        $ " spine1=" $ PoseBoneAngles(Subject, Subject.SpineBone1)
        $ " spine2=" $ PoseBoneAngles(Subject, Subject.SpineBone2)
        $ " head=" $ PoseBoneAngles(Subject, Subject.HeadBone)
        $ " rightHand=" $ PoseBoneAngles(Subject, 'righthand')
        $ " leftHand=" $ PoseBoneAngles(Subject, 'lefthand') $ HeightSample, 'SV_POSE');
}

event PlayerCalcView(out Actor ViewActor, out vector CameraLocation, out rotator CameraRotation)
{
    local bool bShoulderVisible;

    RestoreShoulderStepVisuals();
    UpdateSniperZoomSound();

    bShoulderVisible = bShoulderAim && UsesShoulderView()
        && !UsesStatsOrbit();
    if (!bShoulderVisible)
        RestoreShoulderMeshes();

    if (bShoulderDeath && IsInState('Dead') && !UsesStatsOrbit())
    {
        ViewActor = ShoulderBody;
        if (ViewActor != None && !ViewActor.bDeleteMe)
            ShoulderLastPivot = ShoulderBody.Location + ShoulderBody.default.BaseEyeHeight * vect(0,0,1);
        else
            ViewActor = self;
        CameraRotation = Rotation;
        CameraRotation.Roll = 0;
        CameraLocation = ShoulderClip(CameraRotation, ShoulderLastPivot);
        CacheCalcView(ViewActor, CameraLocation, CameraRotation);
        return;
    }
    if (Pawn != None && Pawn == ViewTarget && Pawn.Health > 0 && !UsesShoulderView())
    {
        ShoulderBody = None;
        bShoulderWasRendered = false;
    }
    if (bShoulderVisible && Viewport(Player) != None)
    {
        if (ShieldDomeRender == None && Player.InteractionMaster != None)
            ShieldDomeRender = SV_ShieldDomeRender(Player.InteractionMaster.AddInteraction(
                string(class'SV_ShieldDomeRender'), Player));
        ApplyShoulderStepVisuals();
    }
    Super.PlayerCalcView(ViewActor, CameraLocation, CameraRotation);
    if (bShoulderVisible && ViewActor == Pawn && SV_Pawn(Pawn) != None)
    {
        RobotCrouchPawn = SV_Pawn(Pawn);
        RobotCrouchPawn.ApplyRobotCrouchAim(CameraRotation.Yaw);
    }
    if (Level.TimeSeconds < PoseLogUntil)
        LogCharacterPose(xPawn(ViewActor), CameraRotation, CameraLocation);
    if (ShoulderCrosshairPawn != None)
        ShoulderCrosshairPawn.bSpecialCrosshair = false;
    ShoulderCrosshairPawn = SV_Pawn(Pawn);
    if (!bShoulderVisible || ViewActor != Pawn || ShoulderCrosshairPawn == None
        || ShoulderCrosshairPawn.bSpecialCrosshair || HudCDeathmatch(myHUD) == None)
        ShoulderCrosshairPawn = None;
    if (ShoulderCrosshairPawn != None)
        ShoulderCrosshairPawn.bSpecialCrosshair = true;
    if (bShoulderVisible && Pawn != None && ViewActor == Pawn)
    {
        UpdateShoulderMeshes(CameraLocation);
    }
    else
        RestoreShoulderMeshes();

}

event PlayerTick(float DeltaTime)
{
    RestoreShoulderStepVisuals();
    if (RobotCrouchPawn != None && !RobotCrouchPawn.bDeleteMe)
        RobotCrouchPawn.ClearRobotCrouchAim();
    RobotCrouchPawn = None;
    Super.PlayerTick(DeltaTime);
}

function UpdateRotation(float DeltaTime, float MaxPitch)
{
    local bool bPrevious;

    if (!bBehindView && IsFirstPersonViewDisabled())
        ApplyLocalShoulderCycle(true, 50.0);
    bPrevious = bShoulderAim;
    if (bPrevious && (UsesShoulderView() || !bBehindView))
        SetRotation(ShoulderViewRotation);
    Super.UpdateRotation(DeltaTime, MaxPitch);
    bShoulderAim = UsesShoulderView();
    if (!bShoulderAim)
        return;

    ShoulderViewRotation = Rotation;
    RefreshShoulderAim();
    if (Role < ROLE_Authority && Level.TimeSeconds >= NextShoulderAimSample)
    {
        NextShoulderAimSample = Level.TimeSeconds + 0.05 * Level.TimeDilation;
        ServerSampleShoulderAim(ShoulderViewRotation.Pitch & 65535, ShoulderViewRotation.Yaw & 65535,
            CurrentShoulderDistance(), CurrentShoulderSide(), Level.TimeSeconds, ShoulderEyeOffset());
    }
}

simulated function RefreshShoulderAim()
{
    local rotator Aim;

    ShoulderViewRotation.Roll = 0;
    ShoulderAimPoint = ShoulderWorldAimPoint(ShoulderLocation(ShoulderViewRotation), ShoulderViewRotation);

    Aim = ShoulderAimFrom(Pawn.Location + Pawn.EyePosition());
    Aim.Pitch = Pawn.LimitPitch(Aim.Pitch);
    SetRotation(Aim);
    // Super faced the pawn along the view. Convergence only affects the shot.
}

exec function TPSSetShoulderObstructionAlpha(int Alpha)
{
    ShoulderObstructionAlpha = Clamp(Alpha, 0, 255);
    ClientMessage("Shoulder obstruction alpha: " $ ShoulderObstructionAlpha $ " / 255");
}

simulated function DrawShoulderObstruction(Canvas C)
{
    local vector Offset;
    local Texture Marker;
    local byte SavedStyle;
    local color SavedColor;
    local float Size, Tolerance, SavedX, SavedY, SavedAlpha;

    if (!bShowShoulderObstruction || ShoulderObstructionAlpha == 0 || !GetShoulderImpactOffset(C, Offset))
        return;

    // Ignore impacts that still land within the center of the crosshair.
    Tolerance = FMax(5.0, C.SizeY / 90.0);
    if ((Offset dot Offset) <= Square(Tolerance))
        return;

    Marker = Texture'HUDContent.Generic.NoEntry';
    Size = FClamp(C.SizeY * 0.055, 24.0, 72.0);
    SavedStyle = C.Style;
    SavedColor = C.DrawColor;
    SavedAlpha = C.ColorModulate.W;
    SavedX = C.CurX;
    SavedY = C.CurY;
    C.Style = 5; // STY_Alpha
    C.ColorModulate.W = 1.0;
    C.SetDrawColor(255, 96, 96, ShoulderObstructionAlpha);
    C.SetPos((C.SizeX - Size) * 0.5, (C.SizeY - Size) * 0.5);
    C.DrawTile(Marker, Size, Size, 0, 0, Marker.USize, Marker.VSize);
    C.SetPos(SavedX, SavedY);
    C.ColorModulate.W = SavedAlpha;
    C.DrawColor = SavedColor;
    C.Style = SavedStyle;
}

simulated function bool GetShoulderImpactOffset(Canvas C, out vector Offset)
{
    local Weapon W;
    local WeaponFire Fire;
    local ProjectileFire ProjectileMode;
    local InstantFire InstantMode;
    local LinkFire BeamMode;
    local vector Eye, Start, End, Hit, HitNormal, X, Y, Z, Muzzle;
    local rotator Aim, EyeAim;
    local vector Camera, AimPoint;
    local float Range;

    if (!bShoulderAim || !UsesShoulderView()
        || ShoulderCrosshairRange <= 0.0 || C.SizeX <= 0 || C.SizeY <= 0)
        return false;

    W = Pawn.Weapon;
    if (W == None)
        return false;
    Fire = W.GetFireMode(0);
    if (Fire == None)
        return false;

    Eye = Pawn.Location + Pawn.EyePosition();
    // Keep the HUD's convergence independent of pawns and projectiles.
    Camera = ShoulderLocation(ShoulderViewRotation);
    AimPoint = Camera + 16384.0 * vector(ShoulderViewRotation);
    if (Pawn.Trace(Hit, HitNormal, AimPoint, Camera, false) != None)
        AimPoint = Hit;

    EyeAim = ShoulderAimAt(Eye, AimPoint);
    Start = Eye;
    Range = 16384.0;
    ProjectileMode = ProjectileFire(Fire);
    InstantMode = InstantFire(Fire);
    BeamMode = LinkFire(Fire);
    if (BeamMode != None)
    {
        GetAxes(EyeAim, X, Y, Z);
        Start = BeamMode.GetFireStart(X, Y, Z);
        Range = BeamMode.default.TraceRange + LinkGun(W).Links * 250.0;
    }
    else if (ProjectileMode != None)
    {
        GetAxes(EyeAim, X, Y, Z);
        Start = Eye + X * ProjectileMode.ProjSpawnOffset.X;
        if (!W.WeaponCentered())
            Start += W.Hand * Y * ProjectileMode.ProjSpawnOffset.Y + Z * ProjectileMode.ProjSpawnOffset.Z;
        if (W.Trace(Hit, HitNormal, Start, Eye, false) != None)
            Start = Hit;
    }
    if (InstantMode != None)
        Range = InstantMode.TraceRange;

    Aim = ShoulderAimAt(Start, AimPoint);
    if (ProjectileMode != None && !Fire.bInstantHit)
        class'SV_ProjectileLaunch'.static.Prepare(ProjectileMode, Start, Aim, Muzzle, true, EyeAim);

    End = Start + FMin(Range, ShoulderCrosshairRange) * vector(Aim);
    if (Pawn.Trace(Hit, HitNormal, End, Start, false) == None)
        return false;

    Offset = C.WorldToScreen(Hit);
    Offset.X -= C.SizeX * 0.5;
    Offset.Y -= C.SizeY * 0.5;
    Offset.Z = 0.0;
    return true;
}

simulated function rotator ShoulderAimFrom(vector Start)
{
    return ShoulderAimAt(Start, ShoulderAimPoint);
}

simulated function rotator ShoulderAimAt(vector Start, vector AimPoint)
{
    return AimAtShoulderPoint(Start, AimPoint, ShoulderViewRotation);
}

simulated function rotator AimAtShoulderPoint(vector Start, vector AimPoint, rotator ViewAim)
{
    if (((AimPoint - Start) dot vector(ViewAim)) <= 1.0)
        return ViewAim;
    return rotator(AimPoint - Start);
}
exec function TPSSetShoulderDistance(float Distance)
{
    if (Distance < 0.0)
    {
        ClientMessage("Enter a non-negative shoulder camera distance.");
        return;
    }
    ManualShoulderDistance = FMin(Distance, 150.0);
    bManualShoulderDistance = true;
    if (bShoulderAim && UsesShoulderView())
        RefreshShoulderAim();
    TPSShoulderCamInfo();
}

exec function TPSSetShoulderSide(float Side)
{
    ManualShoulderSide = FClamp(Side, -50.0, 50.0);
    bManualShoulderSide = true;

    if (bShoulderAim && UsesShoulderView())
        RefreshShoulderAim();
    TPSShoulderCamInfo();
}

exec function TPSShoulderCamInfo()
{
    ClientMessage("Shoulder camera: " $ CurrentShoulderDistance() @ CurrentShoulderSide()
        $ " (distance, side)");
}

exec function GetWeapon(class<Weapon> WeaponClass)
{
    if (WeaponClass == class'RocketLauncher')
        WeaponClass = class'SV_RocketLauncher';
    else if (WeaponClass == class'TransLauncher')
        WeaponClass = class'SV_TransLauncher';
    else if (WeaponClass == class'SniperRifle')
        WeaponClass = class'SV_SniperRifle';
    else if (WeaponClass == class'Minigun')
        WeaponClass = class'SV_Minigun';
    else if (WeaponClass == class'ShockRifle')
        WeaponClass = class'SV_ShockRifle';
    else if (WeaponClass == class'LinkGun')
        WeaponClass = class'SV_LinkGun';
    Super.GetWeapon(WeaponClass);
}

function ClientSetRotation(rotator NewRotation)
{
    Super.ClientSetRotation(NewRotation);
    if (UsesShoulderView())
    {
        ShoulderViewRotation = Rotation;
        RefreshShoulderAim();
    }
}

state Dead
{
    function BeginState()
    {
        RestoreShoulderMeshes();
        if (ShoulderCrosshairPawn != None)
            ShoulderCrosshairPawn.bSpecialCrosshair = false;
        ShoulderCrosshairPawn = None;
        bShoulderDeath = bShoulderView && Viewport(Player) != None && bShoulderWasRendered;
        if (bShoulderDeath)
            SetRotation(ShoulderViewRotation);
        Super.BeginState();
    }

    function FindGoodView()
    {
        if (!bShoulderDeath)
            Super.FindGoodView();
    }

    function EndState()
    {
        Super.EndState();
        bShoulderDeath = false;
        bShoulderAim = false;
        bShoulderWasRendered = false;
        ShoulderBody = None;
    }
}

function ApplyShoulderTorsoPitch()
{
    local int Pitch, PosePitch;
    local float PitchLimit, ExtraPitch, EdgeBlend;

    Pitch = Rotation.Pitch & 65535;
    if (Pitch > 32767)
        Pitch -= 65536;
    PitchLimit = Pawn.PitchUpLimit;
    if (Pitch < 0)
        PitchLimit = 65536 - Pawn.PitchDownLimit;
    if (PitchLimit <= 0.0 || Abs(Pitch) <= ShoulderTorsoExtensionStart * PitchLimit)
        return;

    // Preserve the stock pose near centre and extend only the ends of its range.
    ExtraPitch = FMax(0.0, FMin(32512.0, PitchLimit * ShoulderTorsoPitchRange) - PitchLimit);
    EdgeBlend = FClamp((Abs(Pitch) / PitchLimit - ShoulderTorsoExtensionStart)
        / (1.0 - ShoulderTorsoExtensionStart), 0.0, 1.0);
    PosePitch = int(Abs(Pitch) + ExtraPitch * EdgeBlend * EdgeBlend * (3.0 - 2.0 * EdgeBlend));
    if (Pitch < 0)
        PosePitch = -PosePitch;
    Pawn.SetViewPitch(PosePitch & 65535);
}

state PlayerWalking
{
    function ProcessMove(float DeltaTime, vector NewAccel, eDoubleClickDir DoubleClickMove, rotator DeltaRot)
    {
        Super.ProcessMove(DeltaTime, NewAccel, DoubleClickMove, DeltaRot);
        if (IsShoulderShot())
            ApplyShoulderTorsoPitch();
    }

    function PlayerMove(float DeltaTime)
    {
        local float Forward, Strafe, Angle, C, S;
        if (!bShoulderAim || !UsesShoulderView())
        {
            Super.PlayerMove(DeltaTime);
            return;
        }

        Forward = aForward;
        Strafe = aStrafe;
        Angle = float(ShoulderViewRotation.Yaw - Pawn.Rotation.Yaw) * 0.0000958738;
        C = Cos(Angle);
        S = Sin(Angle);
        aForward = Forward * C - Strafe * S;
        aStrafe = Forward * S + Strafe * C;
        Super.PlayerMove(DeltaTime);
        aForward = Forward;
        aStrafe = Strafe;
    }
}

// Keep the console bindings used by version 1.0.
exec function SVCameraLog(optional float Seconds)
{
    TPSCameraLog(Seconds);
}

exec function SVPoseLog(optional float Seconds)
{
    TPSPoseLog(Seconds);
}

exec function SVSetShoulderObstructionAlpha(int Alpha)
{
    TPSSetShoulderObstructionAlpha(Alpha);
}

exec function SVSetShoulderDistance(float Distance)
{
    TPSSetShoulderDistance(Distance);
}

exec function SVSetShoulderSide(float Side)
{
    TPSSetShoulderSide(Side);
}

exec function SVShoulderCamInfo()
{
    TPSShoulderCamInfo();
}

defaultproperties
{
    bShoulderView=True
    ShoulderDistance=90.0
    ShoulderCrosshairRange=200.0
    ShoulderObstructionAlpha=70
    HRShockFlashDuration=0.4
    HRShockFlashScale=1.75
    HRLinkFlashScale=0.3
    HRMinigunPickupSpinCenter=(Y=60,Z=10)
    ShoulderSide=35.0
    ShieldChargeSize=2.5
    ShieldChargeSpread=3.0
    ShieldChargeDrawScale=1.0
}
