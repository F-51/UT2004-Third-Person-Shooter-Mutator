# Third-Person Shooter for UT2004

Third-Person Shooter is an Unreal Tournament 2004 mutator that adds an over-the-shoulder camera, aligns shots with its crosshair, and improves the weapon models and animations you see in your character's hands.

<table>
  <tr>
    <td width="50%"><img src="Preview/TPS_1.png" alt="Third-Person Shooter gameplay, screenshot 1"></td>
    <td width="50%"><img src="Preview/TPS_2.png" alt="Third-Person Shooter gameplay, screenshot 2"></td>
  </tr>
  <tr>
    <td width="50%"><img src="Preview/TPS_3.png" alt="Third-Person Shooter gameplay, screenshot 3"></td>
    <td width="50%"><img src="Preview/TPS_4.png" alt="Third-Person Shooter gameplay, screenshot 4"></td>
  </tr>
</table>

## Features

- **Three camera distances.** Press **F4** with the stock `ToggleBehindView` binding to cycle the 50, 90 and 130 unit presets.
- **Smooth camera height.** The shoulder camera smooths height changes when moving on stairs, crouching, and standing back up.
- **Third-person weapon animations and effects.** These include spinning Minigun barrels, Rocket Launcher barrel rotation during reloads, Shield Gun charge particles, and more.
- **Adjusted weapon grips.** Each weapon has its own positioning in the character's hands.
- **Restored Link Gun color shader.** The weapon changes color when linking in team modes.
- **Classic Model support.** The Shock Rifle, Link Gun and Assault Rifle use the classic model on your own character when enabled in the weapon settings. Other players appear with the standard models on your screen.
- **Fixed Lightning Gun models.** The third-person weapon and pickup models come from **Fixed UT2004 Weapons v1.0** by Xelus327, which fixes the weapon's geometry and the scope texture.

## Install

1. Extract `ThirdPersonShooter-1.0.zip` into your UT2004 installation. The `.u` and `.ucl` files should end up in the game's `System` directory.
2. Start an Instant Action match and add **Third-Person Shooter** to the mutator list.
3. Press **F4** during play to cycle the three camera distances. If F4 has been rebound, use the `ToggleBehindView` console command or bind it to a key.

## Mutator settings

| Setting | Default | Effect |
| --- | --- | --- |
| Allow 1st person view | Off | Includes first-person view in the F4 cycle. |
| Show crosshair obstruction marker | Off | Draws a red no-entry icon over the crosshair when nearby cover obstructs the shot. |

## Camera console commands

- `TPSSetShoulderDistance 100` sets the camera distance in game units. Range 0–150.
- `TPSSetShoulderSide 25` sets the horizontal offset in game units. Range −50 to 50. Negative values move the camera left, positive values move it right, and zero centers it.
- `TPSShoulderCamInfo` shows the current distance and horizontal offset.

These adjustments are temporary. Changing the camera preset with **F4** restores the preset distance and the normal shoulder offset.

## Dedicated server

Install the same package in the server's `System` directory. Add `?Mutator=ThirdPersonShooter.TPS_Mutator` to the map URL.

```bat
UCC.exe server "DM-Rankin?game=XGame.xDeathMatch?Mutator=ThirdPersonShooter.TPS_Mutator"
```

Use the same release on client and server. Server settings are stored in `System/ThirdPersonShooter.ini` under `[ThirdPersonShooter.TPS_Mutator]`.

If you used a development build, you can copy its settings from `[ThirdPersonShooter.SV_Mutator]` in `System/ShoulderView.ini` to the new section. Map URLs that use `SV_Mutator` still load the legacy entry.

## Build from source

Copy the repository's `ThirdPersonShooter` folder into a UT2004 installation. With Python 3 and the original **Fixed UT2004 Weapons v1.0** packages available, run this from the game directory with the game and server closed.

```powershell
.\ThirdPersonShooter\build.ps1
```

The script uses the installed `System/UCC.exe`. It reads the original Xelus packages from the game directories or the extracted Fixed UT2004 Weapons directory alongside them.

## Credits

- Epic Games and Digital Extremes for Unreal Tournament 2004.
- Xelus327 for the third-person Lightning Gun mesh and pickup. The compiled package embeds these assets. [Fixed Vanilla Weapons v1.0 on Nexus Mods](https://www.nexusmods.com/unrealtournament2004/mods/2453)
