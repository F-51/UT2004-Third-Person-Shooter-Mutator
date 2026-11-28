class SV_ONSGrenadeAttachment extends Actor;

var name MountedBone;
var vector BoneOffset, AxisX, AxisY, AxisZ;

simulated function bool UpdatePose(Pawn Target)
{
    local vector Origin;
    local rotator BoneRotation;

    if (Target == None || Target.Mesh == None)
        return false;
    Origin = Target.GetBoneCoords(MountedBone).Origin;
    BoneRotation = Target.GetBoneRotation(MountedBone);
    SetRotation(OrthoRotation(AxisX >> BoneRotation, AxisY >> BoneRotation, AxisZ >> BoneRotation));
    return SetLocation(Origin + (BoneOffset >> BoneRotation));
}

simulated function bool Mount(Pawn Target, vector Contact)
{
    local vector Outward, Surface, SurfaceNormal, BonePos;
    local rotator BoneRotation, SurfaceRotation;
    local name Bone;
    local float Distance, MaxSurfaceOffset, OutwardOffset;
    local bool bCylinder, bSurfaceHit;

    if (Target == None || Target.Mesh == None)
        return false;

    Outward = Contact - Target.Location;
    Outward.Z = 0;
    if (VSize(Outward) < 1.0)
        Outward = vector(Target.Rotation);
    Outward = Normal(Outward);

    // Query just this pawn, without forcing its movement cylinder.
    // Restore the flag immediately, before doing any attachment work.
    bCylinder = Target.bUseCylinderCollision;
    Target.bUseCylinderCollision = false;
    bSurfaceHit = !Target.TraceThisActor(Surface, SurfaceNormal,
        Contact - Outward * (Target.CollisionRadius + 12.0), Contact + Outward * 16.0);
    Target.bUseCylinderCollision = bCylinder;

    if (!bSurfaceHit)
    {
        Surface = Contact;
        SurfaceNormal = Outward;
    }
    // Use distance to the contact point. An inward ray can pick a bone
    // farther back along that ray, in a different limb.
    Bone = Target.GetClosestBone(Surface, vect(0,0,0), Distance);
    if (Bone == '')
        return false;

    BonePos = Target.GetBoneCoords(Bone).Origin;
    BoneRotation = Target.GetBoneRotation(Bone);
    if (!bSurfaceHit)
        Surface = BonePos + (Contact - BonePos) * 0.55;
    // The pawn trace can return its broad collision surface. Limit the
    // outward gap from the bone while preserving height and lateral contact.
    MaxSurfaceOffset = 8.0;
    if (Bone == 'spine' || Bone == 'spine2' || Bone == 'pelvis')
        MaxSurfaceOffset = 12.0;
    OutwardOffset = (Surface - BonePos) dot Outward;
    Surface -= Outward * FMax(0.0, OutwardOffset - MaxSurfaceOffset);
    SurfaceRotation = rotator(SurfaceNormal);
    MountedBone = Bone;
    BoneOffset = (Surface - BonePos) << BoneRotation;
    AxisX = vector(SurfaceRotation) << BoneRotation;
    AxisY = (vect(0,1,0) >> SurfaceRotation) << BoneRotation;
    AxisZ = (vect(0,0,1) >> SurfaceRotation) << BoneRotation;
    return UpdatePose(Target);
}

defaultproperties
{
    RemoteRole=ROLE_None
    DrawType=DT_StaticMesh
    StaticMesh=StaticMesh'VMWeaponsSM.PlayerWeaponsGroup.VMGrenade'
    DrawScale=0.075
    CullDistance=5000.0
    AmbientGlow=100
    bCollideActors=False
    bCollideWorld=False
}
