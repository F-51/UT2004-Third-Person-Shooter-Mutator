# Third-Person Shooter for UT2004

Third-Person Shooter is an Unreal Tournament 2004 mutator that adds an over-the-shoulder camera, aligns shots with its crosshair, and improves the weapon models and animations you see in your character's hands.

![Over-the-shoulder gameplay in UT2004](Preview/TPS_1.png)

## Features

- **Three camera distances.** Press **F4** with the stock `ToggleBehindView` binding to cycle the 50, 90 and 130 unit presets.
- **Smooth camera height.** The shoulder camera smooths height changes when moving on stairs, crouching, and standing back up.
- **Third-person weapon animations and effects.** The Minigun barrels spin, the Rocket Launcher barrel rotates as it reloads, and the Shield Gun shows its charge particles. Other weapon effects include third-person muzzle flashes and the Link Gun beam.
- **Adjusted weapon grips.** Each weapon has its own positioning in the character's hands.
- **Restored Link Gun color shader.** The weapon changes color when linking in team modes.
- **Classic Model support.** The Shock Rifle, Link Gun and Assault Rifle use the classic model on your own character when enabled in the weapon settings. Other players appear with the standard models on your screen.
- **Fixed Lightning Gun models.** The third-person weapon and pickup models come from **Fixed UT2004 Weapons v1.0** by Xelus327, which fixes the weapon's geometry and the scope texture.

## Install

1. Extract `ThirdPersonShooter-1.1.zip` into your UT2004 installation. The `.u` and `.ucl` files should end up in the game's `System` directory.
2. Start an Instant Action match and add **Third-Person Shooter** to the mutator list.
3. Press **F4** during play to cycle the three camera distances. If F4 has been rebound, use the `ToggleBehindView` console command or bind it to a key.

## Mutator settings

| Setting | Default | Effect |
| --- | --- | --- |
| Allow 1st person view | Off | Includes first-person view in the F4 cycle. |
| Show crosshair obstruction marker | Off | Draws a red no-entry icon over the crosshair when nearby cover obstructs the shot. |

## Dedicated server

Install the same package in the server's `System` directory. Add `?Mutator=ThirdPersonShooter.TPS_Mutator` to the map URL.

```bat
UCC.exe server "DM-Rankin?game=XGame.xDeathMatch?Mutator=ThirdPersonShooter.TPS_Mutator"
```

Use the same release on client and server. Server settings are stored in `System/ThirdPersonShooter.ini` under `[ThirdPersonShooter.TPS_Mutator]`.

If you customized your version 1.0 settings, copy their values from `[ThirdPersonShooter.SV_Mutator]` in `System/ShoulderView.ini` to the new section. Existing map URLs that still use `SV_Mutator` continue to load the legacy entry and its old settings.

## Build from source

Copy the repository's `ShoulderView` folder into a UT2004 installation. With Python 3 and the original **Fixed UT2004 Weapons v1.0** packages available, run this from the game directory with the game and server closed.

```powershell
.\ShoulderView\build.ps1
```

The script uses the installed `System/UCC.exe`. It reads the original Xelus packages from the game directories or the extracted Fixed UT2004 Weapons directory alongside them.

## Credits

- Epic Games and Digital Extremes for Unreal Tournament 2004.
- Xelus327 for the third-person Lightning Gun mesh and pickup from **Fixed UT2004 Weapons v1.0**. The compiled package embeds the selected assets, so a separate installation of Fixed UT2004 Weapons is unnecessary for players.
