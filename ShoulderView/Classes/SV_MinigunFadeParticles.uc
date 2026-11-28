class SV_MinigunFadeParticles extends WeaponFadeEffect;

simulated function PreBeginPlay()
{
    Super.PreBeginPlay();

    // The skeletal fade actor supplies the model. Keep the stock sprites.
    Emitters[0].Disabled = true;
    Emitters[1].Disabled = true;
}
