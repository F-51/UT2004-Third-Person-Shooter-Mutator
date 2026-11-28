class SV_ShieldAttachment extends ShieldAttachment;

var ShieldCharge ThirdPersonCharge;
var float RemoteChargeStart;
var bool bRemoteCharging;
var bool bShieldRaised;
var transient name ShieldAnim;

replication
{
    reliable if (Role == ROLE_Authority && !bNetOwner)
        bShieldRaised;
}

simulated function float ChargeTime()
{
    local ShieldFire Fire;

    if (Instigator.IsLocallyControlled() && Instigator.Weapon != None)
    {
        Fire = ShieldFire(Instigator.Weapon.GetFireMode(0));
        if (Fire == None || !Fire.bIsFiring || Fire.bNowWaiting)
            return 0.0;
        return FMin(Fire.HoldTime, Fire.FullyChargedTime);
    }

    // The stock primary charge already broadcasts its loop on the pawn.
    if (Instigator.AmbientSound != class'ShieldFire'.default.ChargingSound)
    {
        bRemoteCharging = false;
        return 0.0;
    }
    if (!bRemoteCharging)
    {
        bRemoteCharging = true;
        RemoteChargeStart = Level.TimeSeconds;
    }
    return FClamp(Level.TimeSeconds - RemoteChargeStart, 0.01, class'ShieldFire'.default.FullyChargedTime);
}

simulated function bool IsShieldRaised()
{
    local WeaponFire AltFire;

    if (Instigator != None && Instigator.IsLocallyControlled() && ShieldGun(Instigator.Weapon) != None)
    {
        AltFire = Instigator.Weapon.GetFireMode(1);
        return AltFire != None && AltFire.bIsFiring && Instigator.Weapon.AmmoAmount(1) > 0;
    }
    return bShieldRaised;
}

simulated function UpdateShieldAnimation(float Charge)
{
    local ShieldFire PrimaryFire;
    local float FullChargeTime;
    local name NextAnim;
    local bool bShieldUp;

    bShieldUp = IsShieldRaised();
    if (!bShieldUp && ShieldAnim == 'Fire' && IsAnimating())
        return;

    if (Instigator.IsLocallyControlled() && ShieldGun(Instigator.Weapon) != None)
        PrimaryFire = ShieldFire(Instigator.Weapon.GetFireMode(0));

    FullChargeTime = class'ShieldFire'.default.FullyChargedTime;
    if (PrimaryFire != None)
        FullChargeTime = PrimaryFire.FullyChargedTime;

    if (bShieldUp)
        NextAnim = 'Shield';
    else if (Charge >= FullChargeTime)
        NextAnim = 'Charged';
    else if (Charge > 0.0)
        NextAnim = 'Charge';
    else if (ShieldAnim == 'Select' && IsAnimating())
        return;
    else if (ShieldAnim == '')
        NextAnim = 'Select';
    else
        NextAnim = 'Idle';

    if (NextAnim == ShieldAnim)
        return;
    ShieldAnim = NextAnim;
    if (NextAnim == 'Charge')
        PlayAnim(NextAnim, 1.0 / FullChargeTime, 0.1);
    else if (NextAnim == 'Select')
        PlayAnim(NextAnim, 1.0, 0.05);
    else
        LoopAnim(NextAnim, 1.0, 0.05);
}

simulated event ThirdPersonEffects()
{
    // Raising the dome is an alt-fire event, but should not kick the pawn's arms.
    if (FiringMode == 1 && FlashCount > 0)
        return;

    if (Level.NetMode != NM_DedicatedServer && FlashCount > 0 && !IsShieldRaised())
    {
        ShieldAnim = 'Fire';
        PlayAnim(ShieldAnim);
    }
    Super.ThirdPersonEffects();
}

simulated event Tick(float DeltaTime)
{
    local SV_Player PC;
    local vector Muzzle;
    local float Charge, Rate, ParticleLife, SizeScale, SpreadScale, ChargeDrawScale;
    local bool bHasMuzzle, bFirstPerson;

    Super.Tick(DeltaTime);
    if (Level.NetMode == NM_DedicatedServer || Instigator == None)
        return;

    bFirstPerson = Instigator.IsFirstPerson();
    if (!bFirstPerson && Instigator.Health > 0 && !Instigator.bTearOff)
    {
        if (Instigator.bHidden || bHidden)
        {
            PC = SV_Player(Instigator.Controller);
            if (PC != None)
                bHasMuzzle = PC.HiddenShoulderMuzzle(Instigator, Muzzle);
        }
        else
        {
            Muzzle = GetTipLocation();
            bHasMuzzle = true;
        }
        Charge = ChargeTime();
        UpdateShieldAnimation(Charge);
    }

    if (ThirdPersonCharge == None)
    {
        if (Charge <= 0.0)
            return;
        ThirdPersonCharge = Spawn(class'ShieldCharge', self,, Muzzle);
        if (ThirdPersonCharge == None)
            return;
        ThirdPersonCharge.bOnlyOwnerSee = false;
    }

    ThirdPersonCharge.bHidden = !bHasMuzzle;
    ThirdPersonCharge.mRegenPause = Charge <= 0.0;
    if (!bHasMuzzle)
        return;

    ThirdPersonCharge.SetLocation(Muzzle);
    ChargeDrawScale = class'SV_Player'.default.ShieldChargeDrawScale;
    if (ThirdPersonCharge.DrawScale != ChargeDrawScale)
        ThirdPersonCharge.SetDrawScale(ChargeDrawScale);
    if (Charge > 0.0)
    {
        SizeScale = class'SV_Player'.default.ShieldChargeSize;
        SpreadScale = class'SV_Player'.default.ShieldChargeSpread;
        ThirdPersonCharge.mSizeRange[0] = class'ShieldCharge'.default.mSizeRange[0] * SizeScale;
        ThirdPersonCharge.mSizeRange[1] = class'ShieldCharge'.default.mSizeRange[1] * SizeScale;
        ThirdPersonCharge.mPosDev = class'ShieldCharge'.default.mPosDev * SpreadScale;
        Rate = Charge * 10.0 + 20.0;
        ParticleLife = FMax(Charge / 30.0, 0.20);
        ThirdPersonCharge.mRegenRange[0] = Rate;
        ThirdPersonCharge.mRegenRange[1] = Rate;
        ThirdPersonCharge.mSpeedRange[0] = -15.0 * Charge;
        ThirdPersonCharge.mSpeedRange[1] = -15.0 * Charge;
        ThirdPersonCharge.mLifeRange[0] = ParticleLife;
        ThirdPersonCharge.mLifeRange[1] = ParticleLife;
    }
}

simulated function Destroyed()
{
    if (ThirdPersonCharge != None)
        ThirdPersonCharge.Destroy();
    Super.Destroyed();
}

defaultproperties
{
    Mesh=SkeletalMesh'ThirdPersonShooter.AnimatedShieldGun_3rd'
    bFastAttachmentReplication=False
    bClientAnim=True
}
