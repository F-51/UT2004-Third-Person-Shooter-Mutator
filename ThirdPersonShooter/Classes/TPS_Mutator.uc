class TPS_Mutator extends Mutator
    config(ThirdPersonShooter);

var config bool bEnableBehindView;
var config bool bAllowFirstPersonView;
var config bool bShowObstructionMarker;
var localized string AllowFirstPersonText, AllowFirstPersonDescription;
var localized string ObstructionMarkerText, ObstructionMarkerDescription;
var transient float NextDropScan;

static function FillPlayInfo(PlayInfo PlayInfo)
{
    Super.FillPlayInfo(PlayInfo);
    PlayInfo.AddSetting(default.RulesGroup, "bAllowFirstPersonView", default.AllowFirstPersonText, 0, 1, "Check");
    PlayInfo.AddSetting(default.RulesGroup, "bShowObstructionMarker", default.ObstructionMarkerText, 0, 1, "Check");
}

static event string GetDescriptionText(string PropName)
{
    if (PropName ~= "bAllowFirstPersonView")
        return default.AllowFirstPersonDescription;
    if (PropName ~= "bShowObstructionMarker")
        return default.ObstructionMarkerDescription;
    return Super.GetDescriptionText(PropName);
}

simulated function Tick(float DeltaTime)
{
    Super.Tick(DeltaTime);
    if (Role == ROLE_Authority && Level.NetMode != NM_Standalone && Level.TimeSeconds >= NextDropScan)
    {
        NextDropScan = Level.TimeSeconds + 0.125;
        class'SV_DroppedWeaponSync'.static.TrackDrops(self);
    }
}

function PostBeginPlay()
{
    Super.PostBeginPlay();
    Spawn(class'SV_AttachmentGrips', self);
    if (!(Level.Game.PlayerControllerClassName ~= "XGame.xPlayer"))
        return;
    Level.Game.PlayerControllerClassName = string(class'SV_Player');
    if (Level.Game.DefaultPlayerClassName ~= "XGame.xPawn")
        Level.Game.DefaultPlayerClassName = string(class'SV_Pawn');
    if (bEnableBehindView || !bAllowFirstPersonView)
        Level.Game.bAllowBehindView = true;
}

function ModifyPlayer(Pawn Other)
{
    local SV_Player PC;

    Super.ModifyPlayer(Other);
    PC = SV_Player(Other.Controller);
    if (PC != None)
    {
        PC.bDisableFirstPersonView = !bAllowFirstPersonView;
        PC.bShowShoulderObstruction = bShowObstructionMarker;
    }
}

function string GetInventoryClassOverride(string InventoryClassName)
{
    if (InventoryClassName ~= "XWeapons.RocketLauncher")
        InventoryClassName = string(class'SV_RocketLauncher');
    else if (InventoryClassName ~= "XWeapons.TransLauncher")
        InventoryClassName = string(class'SV_TransLauncher');
    else if (InventoryClassName ~= "XWeapons.SniperRifle")
        InventoryClassName = string(class'SV_SniperRifle');
    else if (InventoryClassName ~= "XWeapons.Minigun")
        InventoryClassName = string(class'SV_Minigun');
    else if (InventoryClassName ~= "XWeapons.ShockRifle")
        InventoryClassName = string(class'SV_ShockRifle');
    else if (InventoryClassName ~= "XWeapons.LinkGun")
        InventoryClassName = string(class'SV_LinkGun');
    else if (InventoryClassName ~= "XWeapons.AssaultRifle")
        InventoryClassName = string(class'SV_AssaultRifle');
    return Super.GetInventoryClassOverride(InventoryClassName);
}

function bool CheckReplacement(Actor Other, out byte bSuperRelevant)
{
    local Weapon W;
    local WeaponLocker Locker;
    local xWeaponBase WeaponBase;
    local int i, Mode;

    WeaponBase = xWeaponBase(Other);
    if (WeaponBase != None && WeaponBase.WeaponType == class'RocketLauncher')
        WeaponBase.WeaponType = class'SV_RocketLauncher';
    else if (WeaponBase != None && WeaponBase.WeaponType == class'SniperRifle')
        WeaponBase.WeaponType = class'SV_SniperRifle';
    else if (WeaponBase != None && WeaponBase.WeaponType == class'AssaultRifle')
        WeaponBase.WeaponType = class'SV_AssaultRifle';

    if (Other.Class == class'AssaultRiflePickup')
        return !ReplaceWith(Other, string(class'SV_AssaultRiflePickup'));

    if (WeaponBase != None && WeaponBase.WeaponType == class'Minigun')
        WeaponBase.WeaponType = class'SV_Minigun';
    if (Other.Class == class'MinigunPickup')
        return !ReplaceWith(Other, string(class'SV_MinigunPickup'));

    if (WeaponBase != None && WeaponBase.WeaponType == class'ShockRifle')
        WeaponBase.WeaponType = class'SV_ShockRifle';
    if (Other.Class == class'ShockRiflePickup')
        return !ReplaceWith(Other, string(class'SV_ShockPickup'));

    if (WeaponBase != None && WeaponBase.WeaponType == class'LinkGun')
        WeaponBase.WeaponType = class'SV_LinkGun';
    if (Other.Class == class'LinkGunPickup')
        return !ReplaceWith(Other, string(class'SV_LinkPickup'));

    if (Other.Class == class'SniperRiflePickup')
        return !ReplaceWith(Other, string(class'SV_SniperPickup'));

    if (Other.Class == class'RocketLauncherPickup')
    {
        ReplaceWith(Other, string(class'SV_RocketPickup'));
        return false;
    }

    Locker = WeaponLocker(Other);
    if (Locker != None)
        for (i = 0; i < Locker.Weapons.Length; i++)
            if (Locker.Weapons[i].WeaponClass == class'RocketLauncher')
                Locker.Weapons[i].WeaponClass = class'SV_RocketLauncher';
            else if (Locker.Weapons[i].WeaponClass == class'Minigun')
                Locker.Weapons[i].WeaponClass = class'SV_Minigun';
            else if (Locker.Weapons[i].WeaponClass == class'ShockRifle')
                Locker.Weapons[i].WeaponClass = class'SV_ShockRifle';
            else if (Locker.Weapons[i].WeaponClass == class'LinkGun')
                Locker.Weapons[i].WeaponClass = class'SV_LinkGun';
            else if (Locker.Weapons[i].WeaponClass == class'SniperRifle')
                Locker.Weapons[i].WeaponClass = class'SV_SniperRifle';
            else if (Locker.Weapons[i].WeaponClass == class'AssaultRifle')
                Locker.Weapons[i].WeaponClass = class'SV_AssaultRifle';

    W = Weapon(Other);
    if (W != None)
    {
        for (Mode = 0; Mode < 2; Mode++)
            W.FireModeClass[Mode] = ShoulderFireMode(W.FireModeClass[Mode]);

        if (W.AttachmentClass == class'MinigunAttachment')
            W.AttachmentClass = class'SV_MinigunAttachment';
        else if (W.AttachmentClass == class'ShieldAttachment')
            W.AttachmentClass = class'SV_ShieldAttachment';
        else if (W.AttachmentClass == class'AssaultAttachment')
            W.AttachmentClass = class'SV_AssaultAttachment';
        else if (SuperShockRifle(W) != None && W.AttachmentClass == class'ShockAttachment')
            W.AttachmentClass = class'SV_SuperShockAttachment';
        else if (W.AttachmentClass == class'ShockAttachment')
            W.AttachmentClass = class'SV_ShockAttachment';
        else if (W.AttachmentClass == class'FlakAttachment')
            W.AttachmentClass = class'SV_FlakAttachment';
        else if (W.AttachmentClass == class'SniperAttachment')
            W.AttachmentClass = class'SV_SniperAttachment';
        else if (W.AttachmentClass == class'UTClassic.ClassicSniperAttachment')
            W.AttachmentClass = class'SV_ClassicSniperAttachment';
    }
    return Super.CheckReplacement(Other, bSuperRelevant);
}

function class<WeaponFire> ShoulderFireMode(class<WeaponFire> Original)
{
    if (Original == class'ShieldAltFire')
        return class'SV_ShieldAltFire';
    if (Original == class'ShieldFire')
        return class'SV_ShieldFire';
    if (Original == class'AssaultFire')
        return class'SV_AssaultFire';
    if (Original == class'MinigunFire')
        return class'SV_MinigunFire';
    if (Original == class'MinigunAltFire')
        return class'SV_MinigunAltFire';
    if (Original == class'ClassicSniperFire')
        return class'SV_ClassicSniperFire';
    if (Original == class'SuperShockBeamFire')
        return class'SV_SuperShockBeamFire';
    if (Original == class'AssaultGrenade')
        return class'SV_AssaultGrenade';
    if (Original == class'BioFire')
        return class'SV_BioFire';
    if (Original == class'BioChargedFire')
        return class'SV_BioChargedFire';
    if (Original == class'FlakFire')
        return class'SV_FlakFire';
    if (Original == class'FlakAltFire')
        return class'SV_FlakAltFire';
    if (Original == class'LinkAltFire')
        return class'SV_LinkAltFire';
    if (Original == class'ShockProjFire')
        return class'SV_ShockProjFire';
    if (Original == class'RocketFire')
        return class'SV_RocketFire';
    if (Original == class'RedeemerFire')
        return class'SV_RedeemerFire';
    if (Original == class'RedeemerGuidedFire')
        return class'SV_RedeemerGuidedFire';
    if (Original == class'ONSAVRiLFire')
        return class'SV_ONSAVRiLFire';
    if (Original == class'ONSMineThrowFire')
        return class'SV_ONSMineThrowFire';
    if (Original == class'ONSGrenadeFire')
        return class'SV_ONSGrenadeFire';
    return Original;
}

defaultproperties
{
    FriendlyName="Third-Person Shooter"
    Description="Adds an over-the-shoulder camera, aligns shots with its crosshair, and improves the weapon models and animations you see in your character's hands."
    GroupName="ThirdPersonShooter"
    AllowFirstPersonText="Allow 1st person view"
    AllowFirstPersonDescription="Allow players to switch to first-person view while controlling their character."
    bAllowFirstPersonView=False
    ObstructionMarkerText="Show crosshair obstruction marker"
    ObstructionMarkerDescription="Show a no-entry icon over the crosshair when an obstruction blocks the shot in shoulder view."
    bShowObstructionMarker=False
    bEnableBehindView=True
    bAddToServerPackages=True
}
