class SV_AttachmentGrips extends Info;

var transient float NextRefresh;

simulated function Tick(float DeltaTime)
{
    local xWeaponAttachment Attachment;
    local xPawn Holder;
    local PlayerController LocalPC;
    local byte LocalModels, Models;

    if (Level.TimeSeconds < NextRefresh)
        return;
    NextRefresh = Level.TimeSeconds + 0.05;

    LocalPC = Level.GetLocalPlayerController();
    if (LocalPC != None)
        LocalModels = class'SV_ClassicWeaponModels'.static.ReadPreferences();

    foreach DynamicActors(class'xWeaponAttachment', Attachment)
    {
        Holder = xPawn(Attachment.Base);
        if (Holder == None || Attachment.bDeleteMe || Attachment.AttachmentBone == '')
            continue;

        Models = 0;
        if (LocalPC != None && LocalPC.Pawn == Holder)
            Models = LocalModels;

        if (Attachment.AttachmentBone == 'righthand')
        {
            class'SV_ClassicWeaponModels'.static.Apply(Holder, Attachment, Models);
            class'SV_Grip'.static.Apply(Holder, Attachment);
        }
        else if (AssaultAttachment(Attachment) != None)
        {
            class'SV_ClassicWeaponModels'.static.Apply(Holder, Attachment, Models);
            class'SV_Grip'.static.ApplyLeft(AssaultAttachment(Attachment));
        }
    }
}

defaultproperties
{
    bAlwaysRelevant=True
    bGameRelevant=True
    RemoteRole=ROLE_SimulatedProxy
}
