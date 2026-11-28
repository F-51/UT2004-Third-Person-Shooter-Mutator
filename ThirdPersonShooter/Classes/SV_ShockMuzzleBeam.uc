class SV_ShockMuzzleBeam extends ShockBeamEffect;

// Keep the server-selected visual origin when the beam is drawn on clients.
simulated function SpawnEffects()
{
    local ShockBeamCoil Coil;
    local vector Impact;

    if (Instigator != None)
        Spawn(MuzFlash3Class);

    Impact = mSpawnVecA + HitNormal * 2;
    if (HitNormal != vect(0,0,0) && EffectIsRelevant(Impact, false))
        SpawnImpactEffects(rotator(HitNormal), Impact);

    if (!Level.bDropDetail && Level.DetailMode != DM_Low && VSize(Location - mSpawnVecA) > 40
        && !Level.GetLocalPlayerController().BeyondViewDistance(Location, 0))
    {
        Coil = Spawn(CoilClass,,, Location, Rotation);
        if (Coil != None)
            Coil.mSpawnVecA = mSpawnVecA;
    }
}
