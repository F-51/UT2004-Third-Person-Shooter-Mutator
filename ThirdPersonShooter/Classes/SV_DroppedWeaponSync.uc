class SV_DroppedWeaponSync extends Info;

var WeaponPickup Drop;
var Mover Support;
var vector SettledLocation;
var bool bSettled, bOnMover;

replication
{
    reliable if (Role == ROLE_Authority)
        Drop, Support, SettledLocation, bSettled, bOnMover;
}

static function TrackDrops(Actor Context)
{
    local WeaponPickup Pickup;
    local SV_DroppedWeaponSync Sync;

    foreach Context.DynamicActors(class'WeaponPickup', Pickup)
    {
        if (!Pickup.bDropped || Pickup.bDeleteMe)
            continue;

        Sync = None;
        foreach Pickup.ChildActors(class'SV_DroppedWeaponSync', Sync)
            break;
        if (Sync == None)
        {
            Sync = Context.Spawn(class'SV_DroppedWeaponSync', Pickup,, Pickup.Location);
            if (Sync != None)
            {
                Sync.Drop = Pickup;
                Sync.UpdateLanding();
            }
        }
    }
}

function UpdateLanding()
{
    local bool bWasSettled;

    bWasSettled = bSettled;
    bSettled = Drop.Physics != PHYS_Falling;
    if (bWasSettled != bSettled)
        NetUpdateTime = Level.TimeSeconds - 1.0;
    if (!bSettled)
        return;

    Support = Mover(Drop.Base);
    bOnMover = Support != None;
    if (bOnMover)
        SettledLocation = (Drop.Location - Support.Location) << Support.Rotation;
    else
        SettledLocation = Drop.Location;
}

simulated event Tick(float DeltaTime)
{
    local vector Target;
    local bool bCollidedWithWorld;

    if (Role == ROLE_Authority)
    {
        if (Drop == None || Drop.bDeleteMe)
            Destroy();
        else
            UpdateLanding();
        return;
    }

    if (!bSettled || Drop == None || Drop.bDeleteMe || (bOnMover && Support == None))
        return;
    Target = SettledLocation;
    if (Support != None)
        Target = Support.Location + (SettledLocation >> Support.Rotation);

    if (Drop.Physics == PHYS_Falling)
    {
        Drop.SetPhysics(PHYS_None);
        Drop.Velocity = vect(0,0,0);
    }
    if (VSize(Drop.Location - Target) > 0.5)
    {
        // Local geometry must not reject the server's resting position.
        bCollidedWithWorld = Drop.bCollideWorld;
        Drop.bCollideWorld = false;
        Drop.SetLocation(Target);
        Drop.bCollideWorld = bCollidedWithWorld;
    }
}

defaultproperties
{
    bAlwaysRelevant=True
    bGameRelevant=True
    RemoteRole=ROLE_SimulatedProxy
    NetUpdateFrequency=8
}
