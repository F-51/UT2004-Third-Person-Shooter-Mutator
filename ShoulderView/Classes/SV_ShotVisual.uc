class SV_ShotVisual extends Info;

const BlendTime = 0.09;
var Projectile Shot;
var Weapon Launcher;
var vector StockStart, FlightStart;
var transient vector Offset, OriginalPivot;
var transient EDrawType OriginalDrawType;
var transient float BlendStart;
var transient bool bBlending, bBlendFinished, bProxy;
var transient class<xEmitter> DelayedSmokeClass;
var transient ParticleEmitter PausedSmokeLayer;
var transient Actor Effect;
var transient vector EffectOffset;
var transient EPhysics EffectPhysics;
var transient bool bEffectBased;

replication
{
    reliable if (Role == ROLE_Authority && bNetOwner)
        Shot, Launcher, StockStart, FlightStart;
}

function Setup(Projectile P, Weapon W, vector Muzzle)
{
    Shot = P;
    Launcher = W;
    StockStart = Muzzle;
    FlightStart = P.Location;
    if (Level.NetMode == NM_Standalone || (W.Instigator != None && W.Instigator.IsLocallyControlled()))
        BeginBlend();
}

simulated function BeginBlend()
{
    local xWeaponAttachment A;
    local Pawn Shooter;
    local vector Muzzle, Tip;
    local Emitter TrailEmitter;

    if (Shot == None || Launcher == None || Shot.bDeleteMe || Shot.bHidden)
        return;
    Shooter = Launcher.Instigator;
    if (Shooter == None || Shooter.bHidden)
        return;

    Muzzle = StockStart;
    Muzzle.Z = FMin(Muzzle.Z, Shooter.Location.Z + Shooter.EyeHeight - 6.0);
    A = xWeaponAttachment(Launcher.ThirdPersonActor);
    if (A == None && xPawn(Shooter) != None)
        A = xPawn(Shooter).WeaponAttachment;
    if (A != None && !A.bHidden && A.Base == Shooter && A.Mesh != None)
    {
        A.BoneRefresh();
        Tip = A.GetTipLocation();
        if (Tip.Z >= StockStart.Z - 12.0 && VSize(Tip - Muzzle) <= 80.0 && VSize(Tip - A.Location) > 1.0
            && Shot.FastTrace(Tip, StockStart)
            && Shot.FastTrace(Shot.Location + Tip - FlightStart, Shot.Location))
            Muzzle = Tip;
    }
    Offset = Muzzle - FlightStart;
    if (VSize(Offset) < 1.0 || VSize(Offset) > 100.0
        || !Shot.FastTrace(Shot.Location + Offset, Shot.Location))
    {
        FinishBlend();
        Destroy();
        return;
    }

    OriginalPivot = Shot.PrePivot;
    OriginalDrawType = Shot.DrawType;
    bProxy = Level.NetMode != NM_ListenServer
        && (OriginalDrawType == DT_StaticMesh || OriginalDrawType == DT_Mesh
            || OriginalDrawType == DT_Sprite);
    if (bProxy)
    {
        if (OriginalDrawType == DT_StaticMesh)
            SetStaticMesh(Shot.StaticMesh);
        else if (OriginalDrawType == DT_Mesh)
            LinkMesh(Shot.Mesh);
        SetDrawScale(Shot.DrawScale);
        SetDrawScale3D(Shot.DrawScale3D);
        Texture = Shot.Texture;
        Skins = Shot.Skins;
        Style = Shot.Style;
        AmbientGlow = Shot.AmbientGlow;
        ScaleGlow = Shot.ScaleGlow;
        bUnlit = Shot.bUnlit;
        bAlwaysFaceCamera = Shot.bAlwaysFaceCamera;
        PrePivot = OriginalPivot;
        SetDrawType(OriginalDrawType);
        SetLocation(Shot.Location + Offset);
        SetRotation(Shot.Rotation);
        bHidden = false;
        Shot.SetDrawType(DT_None);
    }

    if (RocketProj(Shot) != None)
        DelayedSmokeClass = RemoveSmoke(RocketProj(Shot).SmokeTrail);
    else if (ONSAVRiLRocket(Shot) != None)
        TrailEmitter = ONSAVRiLRocket(Shot).SmokeTrail;
    else if (RedeemerProjectile(Shot) != None)
        TrailEmitter = RedeemerProjectile(Shot).SmokeTrail;
    else if (ONSGrenadeProjectile(Shot) != None)
        DelayedSmokeClass = RemoveSmoke(ONSGrenadeProjectile(Shot).Trail);
    else if (Grenade(Shot) != None)
        DelayedSmokeClass = RemoveSmoke(Grenade(Shot).Trail);
    else if (ShockProjectile(Shot) != None)
        Effect = ShockProjectile(Shot).ShockBallEffect;
    else if (LinkProjectile(Shot) != None)
        Effect = LinkProjectile(Shot).Trail;
    else if (FlakShell(Shot) != None)
    {
        DelayedSmokeClass = RemoveSmoke(FlakShell(Shot).Trail);
        Effect = FlakShell(Shot).Glow;
    }
    else if (BioGlob(Shot) != None)
        Effect = BioGlob(Shot).Trail;

    // AVRiL and Redeemer have separate exhaust and smoke layers in one emitter.
    if (TrailEmitter != None && TrailEmitter.Emitters.Length > 1
        && TrailEmitter.Emitters[1] != None && !TrailEmitter.Emitters[1].Disabled)
    {
        PausedSmokeLayer = TrailEmitter.Emitters[1];
        PausedSmokeLayer.Reset();
        PausedSmokeLayer.Disabled = true;
    }
    if (Effect != None)
    {
        bEffectBased = Effect.Base == Shot;
        EffectPhysics = Effect.Physics;
        if (bEffectBased)
            EffectOffset = Effect.RelativeLocation;
        else
        {
            EffectOffset = Effect.Location - Shot.Location;
            Effect.SetPhysics(PHYS_None);
        }
    }
    BlendStart = Level.TimeSeconds;
    bBlending = true;
    ApplyOffset(Offset, Shot.Velocity);
}

simulated function class<xEmitter> RemoveSmoke(out xEmitter Smoke)
{
    local class<xEmitter> SmokeClass;

    if (Smoke != None)
    {
        if (Smoke.mRegen)
            SmokeClass = Smoke.Class;
        Smoke.Destroy();
        Smoke = None;
    }
    return SmokeClass;
}

simulated function ResumeSmoke()
{
    local xEmitter Smoke;

    if (Shot.bHidden || Shot.Physics == PHYS_None)
        return;
    if (PausedSmokeLayer != None)
        PausedSmokeLayer.Disabled = false;
    if (DelayedSmokeClass == None)
        return;

    Smoke = Shot.Spawn(DelayedSmokeClass, Shot,, Shot.Location, Shot.Rotation);
    if (RocketProj(Shot) != None)
        RocketProj(Shot).SmokeTrail = Smoke;
    else if (ONSGrenadeProjectile(Shot) != None)
        ONSGrenadeProjectile(Shot).Trail = Smoke;
    else if (Grenade(Shot) != None)
        Grenade(Shot).Trail = Smoke;
    else if (FlakShell(Shot) != None)
        FlakShell(Shot).Trail = Smoke;
}

simulated function ApplyOffset(vector Delta, vector Direction)
{
    if (bProxy)
    {
        SetLocation(Shot.Location + Delta);
        if (VSize(Direction) > 1.0)
            SetRotation(rotator(Direction));
        else
            SetRotation(Shot.Rotation);
    }
    else
        Shot.PrePivot = OriginalPivot + Delta;

    if (Effect != None && !Effect.bDeleteMe)
    {
        if (bEffectBased && Effect.Base == Shot)
            Effect.SetRelativeLocation(EffectOffset + (Delta << Shot.Rotation));
        else if (!bEffectBased)
            Effect.SetLocation(Shot.Location + EffectOffset + Delta);
    }
}

simulated function Tick(float DT)
{
    local float T, Weight, Rate;
    local vector Delta;

    if (bBlendFinished)
        return;
    if (!bBlending)
    {
        if (Level.NetMode == NM_Client && Shot != None && Launcher != None)
            BeginBlend();
        return;
    }
    if (Shot == None || Shot.bDeleteMe || Shot.bHidden)
    {
        FinishBlend();
        Destroy();
        return;
    }

    T = FClamp((Level.TimeSeconds - BlendStart) / BlendTime, 0.0, 1.0);
    Weight = 1.0 - T * T * T * (10.0 + T * (-15.0 + 6.0 * T));
    Delta = Offset * Weight;
    if (T >= 1.0 || !Shot.FastTrace(Shot.Location + Delta, Shot.Location))
    {
        FinishBlend();
        Destroy();
        return;
    }

    Rate = 30.0 * T * T * (1.0 - T) * (1.0 - T) / BlendTime;
    ApplyOffset(Delta, Shot.Velocity - Offset * Rate);
}

simulated function FinishBlend()
{
    if (bBlendFinished)
        return;

    // Hide the proxy locally even if its replicated actor outlives the blend.
    bBlendFinished = true;
    bHidden = true;
    SetDrawType(DT_None);

    if (bBlending && Shot != None && !Shot.bDeleteMe)
    {
        if (bProxy && Shot.DrawType == DT_None)
            Shot.SetDrawType(OriginalDrawType);
        ApplyOffset(vect(0,0,0), Shot.Velocity);
        ResumeSmoke();
        if (Effect != None && !Effect.bDeleteMe && !bEffectBased)
            Effect.SetPhysics(EffectPhysics);
    }
    bBlending = false;
}

simulated event Destroyed()
{
    FinishBlend();
    Super.Destroyed();
}

defaultproperties
{
    bOnlyRelevantToOwner=True
    bNetTemporary=False
    bHidden=True
    bCollideActors=False
    bCollideWorld=False
    RemoteRole=ROLE_SimulatedProxy
    LifeSpan=0.5
}
