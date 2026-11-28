# Fixed UT2004 Weapons v1.0

Source assets by Xelus327, extracted from the user-supplied package with UE Viewer.

- UTCompv51 embeds the native LightningRifle_1st mesh for its optional first-person fix.
- LightningRifle_3rd.psk and the associated PSA are the third-person skeletal asset.
  The exported skeleton includes Bone_weapon, Bone_Flash, Cell and tip.
- LightningRiflePickup.pskx is the static pickup. Its property dump records the
  material slots and collision flags.
- The textures and property dumps describe the shaders, screen combiner and
  texture panner used by those models. DomCoreTexEnv is a stock CubeMaps material.

The build helper stages the original UE2 objects and their native material
graph. UCC saves the selected objects in ThirdPersonShooter.u or UTCompv51.u and
the helper verifies that the result has no imports from the XELUS packages.
The exports in this directory are for inspection.
