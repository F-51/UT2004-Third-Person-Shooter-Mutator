class SV_ONSAVRiLRocket extends ONSAVRiLRocket;

var transient vector CameraPush;

simulated function PostBeginPlay()
{
    local SV_Player PC;

    if (Role == ROLE_Authority && Instigator != None)
    {
        PC = SV_Player(Instigator.Controller);
        if (PC != None)
            CameraPush = PC.ShoulderSelfPush();
    }
    Super.PostBeginPlay();
}

simulated function HurtRadius(float Amount, float Radius, class<DamageType> DamageType,
    float Momentum, vector HitLocation)
{
    local SV_Pawn Shooter;
    local vector FromBlast, PreviousPush;

    Shooter = SV_Pawn(Instigator);
    if (Role != ROLE_Authority || Shooter == None || bHurtEntry)
    {
        Super.HurtRadius(Amount, Radius, DamageType, Momentum, HitLocation);
        return;
    }

    PreviousPush = Shooter.AVRiLSelfPushDirection;
    Shooter.AVRiLSelfPushDirection = vect(0,0,0);
    FromBlast = Shooter.Location - HitLocation;
    if (VSize(FromBlast) <= 120.0 && FromBlast.Z >= 8.0 && CameraPush.Z >= 0.5
        && (CameraPush.Z >= 0.9 || (CameraPush dot Normal(FromBlast)) >= 0.65))
        Shooter.AVRiLSelfPushDirection = CameraPush;
    Super.HurtRadius(Amount, Radius, DamageType, Momentum, HitLocation);
    Shooter.AVRiLSelfPushDirection = PreviousPush;
}
