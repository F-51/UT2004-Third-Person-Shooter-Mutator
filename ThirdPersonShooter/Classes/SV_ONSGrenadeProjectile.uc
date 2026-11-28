class SV_ONSGrenadeProjectile extends ONSGrenadeProjectile;

var transient Pawn VisualTarget;
var transient Mesh VisualTargetMesh;
var transient SV_ONSGrenadeAttachment AttachedVisual;

simulated function Tick(float DeltaTime)
{
    local Pawn Target;

    Super.Tick(DeltaTime);
    if (Level.NetMode == NM_DedicatedServer)
        return;

    Target = Pawn(Base);
    if (Target != None && (Vehicle(Target) != None || Target.Mesh == None || Target.bDeleteMe))
        Target = None;
    if (Target != VisualTarget || (Target != None && Target.Mesh != VisualTargetMesh))
    {
        ClearAttachedVisual();
        VisualTarget = Target;
        if (Target != None)
        {
            VisualTargetMesh = Target.Mesh;
            AttachedVisual = Spawn(class'SV_ONSGrenadeAttachment', self,, Location, Rotation);
            if (AttachedVisual != None && !AttachedVisual.Mount(Target, Location))
                ClearAttachedVisual();
        }
    }

    if (AttachedVisual == None)
        return;
    if (!AttachedVisual.UpdatePose(Target))
    {
        ClearAttachedVisual();
        return;
    }

    if (!bHidden)
        bHidden = true;
    AttachedVisual.bHidden = Target.bHidden;
    if (Beacon != None)
    {
        if (Beacon.Base != None)
            Beacon.SetBase(None);
        Beacon.SetLocation(AttachedVisual.Location);
        Beacon.SetRotation(AttachedVisual.Rotation);
        Beacon.bHidden = Target.bHidden;
    }
}

simulated function ClearAttachedVisual()
{
    if (AttachedVisual == None)
        return;

    AttachedVisual.Destroy();
    AttachedVisual = None;
    bHidden = false;
    if (Beacon != None)
    {
        Beacon.bHidden = false;
        Beacon.SetLocation(Location);
        Beacon.SetBase(self);
    }
}

simulated function Destroyed()
{
    ClearAttachedVisual();
    Super.Destroyed();
}
