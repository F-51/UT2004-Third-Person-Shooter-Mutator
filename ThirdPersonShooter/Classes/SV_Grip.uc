class SV_Grip extends Object abstract;

static simulated function Apply(xPawn P, xWeaponAttachment A)
{
    local vector Offset;
    local vector Size;
    local rotator Turn;
    local float Scale;

    if (A.AttachmentBone != 'righthand')
        return;
    Scale = 1.0;
    if (A.Mesh == SkeletalMesh'ThirdPersonShooter.ClassicShockRifle_3rd')
    {
        Offset = vect(3,5,12);
        Turn.Pitch = 32768;
        Scale = 0.9;
    }
    else if (A.Mesh == SkeletalMesh'Weapons.LinkGun_3rd')
    {
        Offset = vect(-15,5,10);
        Turn.Pitch = 32768;
        Scale = 0.9;
    }
    else if (A.Mesh == SkeletalMesh'Weapons.AssaultRifle_3rd')
    {
        Offset = vect(22,3,3);
        Turn.Pitch = 32768;
        Scale = 1.4;
    }
    else if (ShockAttachment(A) != None)
        Offset = vect(3,5,7);
    else if (ShieldAttachment(A) != None)
    {
        Offset = vect(2,0,3);
        Scale = 1.0;
    }
    else if (AssaultAttachment(A) != None)
    {
        Offset = vect(0,5,5);
        Scale = 1.1;
    }
    else if (BioAttachment(A) != None)
    {
        Offset = vect(0,-5,0);
        Scale = 1.2;
    }
    else if (LinkAttachment(A) != None)
    {
        Offset = vect(5,5,4);
        Scale = 1.15;
    }
    else if (SV_MinigunAttachment(A) != None)
    {
        Offset = vect(-5,0,20);
        Turn.Yaw = -17294;
        Scale = 1.15;
    }
    else if (FlakAttachment(A) != None)
        Offset = vect(0,0,-2);
    else if (SV_RocketAttachment(A) != None)
    {
        Offset = vect(-20,5,0);
        Turn.Yaw = 15474;
        Scale = 0.85;
    }
    else if (SniperAttachment(A) != None)
    {
        Offset = vect(5,3,3);
        Scale = 1.0;
    }
    else if (ONSMineLayerAttachment(A) != None)
    {
        Offset = vect(0,0,3);
        Scale = 0.8;
    }
    else if (ONSGrenadeAttachment(A) != None)
    {
        Offset = vect(-10,0,-3);
        Scale = 0.85;
    }
    else if (ONSAVRiLAttachment(A) != None)
    {
        Offset = vect(-20,-10,-10);
        Scale = 0.85;
    }
    else if (ClassicSniperAttachment(A) != None)
    {
        Offset = vect(-5,0,-2);
        Scale = 1.1;
    }
    else
        return;

    if (!P.bClearWeaponOffsets)
        Offset += A.default.RelativeLocation;
    Turn += A.default.RelativeRotation;
    Size = A.default.DrawScale3D * Scale;
    if (A.RelativeLocation != Offset)
        A.SetRelativeLocation(Offset);
    if (Normalize(A.RelativeRotation - Turn) != rot(0,0,0))
        A.SetRelativeRotation(Turn);
    if (A.DrawScale3D != Size)
        A.SetDrawScale3D(Size);
}

static simulated function ApplyLeft(AssaultAttachment A)
{
    local vector Offset, Size;
    local rotator Turn;

    // Stock left-hand bases differ between the two meshes.
    if (A.Mesh == SkeletalMesh'Weapons.AssaultRifle_3rd')
    {
        Offset = vect(20,-10,-5) + vect(-5,6,0);
        Turn = rot(0,32768,0);
        Size = A.default.DrawScale3D * 1.4;
    }
    else
    {
        Offset = vect(40,-3,-7) + vect(-25,0,5);
        Turn = rot(0,0,32768);
        Size = A.default.DrawScale3D * 1.2;
    }

    if (A.RelativeLocation != Offset)
        A.SetRelativeLocation(Offset);
    if (Normalize(A.RelativeRotation - Turn) != rot(0,0,0))
        A.SetRelativeRotation(Turn);
    if (A.DrawScale3D != Size)
        A.SetDrawScale3D(Size);
}
