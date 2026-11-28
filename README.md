# Third-Person Shooter for UT2004

Third-Person Shooter is a standalone Unreal Tournament 2004 mutator that adds an over-the-shoulder camera and aligns shots with its crosshair. It works with stock game modes and does not require UTComp. Built with the Windows UT2004 3374 toolchain.

![Over-the-shoulder gameplay in UT2004](Preview/TPS_1.png)

## Install

1. Extract `ThirdPersonShooter-v0.1.0.zip` into your UT2004 installation. The `.u` and `.ucl` files should end up in the game's `System` directory.
2. Start an Instant Action match and add **Third-Person Shooter** to the mutator list.
3. Press **F4** during play to cycle the three camera distances. If F4 has been rebound, use the `ToggleBehindView` console command or bind it to a key.

You can also launch a local match from the `System` directory.

```bat
UT2004.exe "DM-Rankin?game=XGame.xDeathMatch?Mutator=ThirdPersonShooter.SV_Mutator"
```

## Mutator settings

| Setting | Default | Effect |
| --- | --- | --- |
| Allow 1st person view | Off | Includes first-person view in the F4 cycle. |
| Show crosshair obstruction marker | Off | Draws a red no-entry icon over the crosshair when nearby cover obstructs the shot. |

The shoulder camera smooths crouching, stairs and small upward corrections on landing. The local character and Shield Gun dome share the stair offset. Grenades from the Onslaught Grenade Launcher visually attach to the struck character's skeleton.

## Dedicated server

Install the same package in the server's `System` directory. Add `?Mutator=ThirdPersonShooter.SV_Mutator` to the map URL.

```bat
UCC.exe server "DM-Rankin?game=XGame.xDeathMatch?Mutator=ThirdPersonShooter.SV_Mutator"
```

Use the same release on client and server. Server settings are stored in `System/ShoulderView.ini` under `[ThirdPersonShooter.SV_Mutator]`.

## Build from source

Copy the repository's `ShoulderView` folder into a UT2004 installation. With Python 3 and the original **Fixed UT2004 Weapons v1.0** packages available, run this from the game directory with the game and server closed.

```powershell
.\ShoulderView\build.ps1
```

The script uses the installed `System/UCC.exe`. It reads the original Xelus packages from the game directories or the extracted Fixed UT2004 Weapons directory alongside them.

## Credits

- Epic Games and Digital Extremes for Unreal Tournament 2004.
- Xelus327 for the third-person Lightning Gun mesh and pickup from **Fixed UT2004 Weapons v1.0**. The compiled package embeds the selected assets, so a separate installation of Fixed UT2004 Weapons is unnecessary for players.
