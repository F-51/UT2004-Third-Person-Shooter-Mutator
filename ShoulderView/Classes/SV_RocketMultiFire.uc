class SV_RocketMultiFire extends RocketMultiFire;

simulated function ServerPlayLoading()
{
    Super.ServerPlayLoading();
    if (Weapon.Role == ROLE_Authority && SV_RocketAttachment(Weapon.ThirdPersonActor) != None)
        SV_RocketAttachment(Weapon.ThirdPersonActor).StartReload();
}

function DoFireEffect()
{
    local Vector StartProj, StartTrace, X,Y,Z;
    local Rotator Aim;
    local Vector HitLocation, HitNormal, FireLocation, Center, Offsets[4];
    local SV_Player PC;
    local Actor Other;
    local int p,q, SpawnCount, i;
	local RocketProj FiredRockets[4];
	local bool bCurl;
	
	PC = SV_Player(Instigator.Controller);
    if (PC == None || !PC.IsShoulderShot() || SpreadStyle == SS_Line || Load < 2)
	{
		Super.DoFireEffect();
		return;
	}
	
    Instigator.MakeNoise(1.0);
    Weapon.GetViewAxes(X,Y,Z);

    StartTrace = Instigator.Location + Instigator.EyePosition();
    StartProj = StartTrace + X*ProjSpawnOffset.X + Z*ProjSpawnOffset.Z;
    if ( !Weapon.WeaponCentered() )
	    StartProj = StartProj + Weapon.Hand * Y*ProjSpawnOffset.Y;

    // check if projectile would spawn through a wall and adjust start location accordingly
    Other = Weapon.Trace(HitLocation, HitNormal, StartProj, StartTrace, false);
    if (Other != None)
    {
        StartProj = HitLocation;
    }
    
    Aim = AdjustAim(StartProj, AimError);

    SpawnCount = Clamp(int(Load), 2, 3);
    GetAxes(Aim, X, Y, Z);
    for (p = 0; p < SpawnCount; p++)
    {
        Offsets[p] = 16.0 * (-Sin(p * 2 * PI / MaxLoad) * Y + Cos(p * 2 * PI / MaxLoad) * Z);
        Center += Offsets[p];
    }
    Center /= SpawnCount;

    for ( p=0; p<SpawnCount; p++ )
    {
 		FireLocation = StartProj + Offsets[p] - Center - X * 4.0;
        FiredRockets[p] = RocketProj(SpawnProjectile(FireLocation, Aim));
    }
    
    if ( SpawnCount < 2 )
		return;
	
	FlockIndex++;
	if ( FlockIndex == 0 )
		FlockIndex = 1;
		
    // To get crazy flying, we tell each projectile in the flock about the others.
    for ( p = 0; p < SpawnCount; p++ )
    {
		if ( FiredRockets[p] != None )
		{
			FiredRockets[p].bCurl = bCurl;
			FiredRockets[p].FlockIndex = FlockIndex;
			i = 0;
			for ( q=0; q<SpawnCount; q++ )
				if ( (p != q) && (FiredRockets[q] != None) )
				{
					FiredRockets[p].Flock[i] = FiredRockets[q];
					i++;
				}	
			bCurl = !bCurl;
			FiredRockets[p].SetTimer(0.1, true);
		}
	}
}


function projectile SpawnProjectile(vector Start, rotator Direction)
{
    local vector Muzzle;
    local Projectile Shot;
    local bool bBlend;

    bBlend = class'SV_ProjectileLaunch'.static.Prepare(self, Start, Direction, Muzzle);
    Shot = Super.SpawnProjectile(Start, Direction);
    if (bBlend)
        class'SV_ProjectileLaunch'.static.Show(self, Shot, Muzzle);
    return Shot;
}
