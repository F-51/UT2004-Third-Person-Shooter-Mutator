class SV_ShieldDomeRender extends Interaction;

function PreRender(Canvas C)
{
    local SV_Player PC;

    if (ViewportOwner != None)
        PC = SV_Player(ViewportOwner.Actor);
    if (PC != None)
        PC.ApplyShoulderDomeVisual();
}

function PostRender(Canvas C)
{
    local SV_Player PC;

    if (ViewportOwner != None)
        PC = SV_Player(ViewportOwner.Actor);
    if (PC != None)
        PC.RestoreShoulderDomeVisual();
}

defaultproperties
{
    bVisible=True
}
