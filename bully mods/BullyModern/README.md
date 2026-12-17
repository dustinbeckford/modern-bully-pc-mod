# BullyModern

A modernisation pack for **Bully: Scholarship Edition** (Steam, PC): native PlayStation controller support, PlayStation button icons, an in-game settings menu, first person, cheats, vehicles and more.

## Features

**Controller**
- **DualShock 4 and DualSense work natively**, over USB or Bluetooth, with no DS4Windows or Steam Input needed. All buttons, both sticks, analog triggers and rumble work.
- **Hot-plug:** connect the controller before or during the game.
- **PlayStation button icons:** Cross, Circle, Square and Triangle, L1/R1/L2/R2, SHARE/OPTIONS and a PlayStation-style D-pad, in game and in the Settings menus. You can switch back to Xbox icons in the mod menu.
- **Controller options:**
  - Camera sensitivity, invert Y and stick deadzone.
  - Vibration strength.
  - Light bar colour and brightness.
  - Swap sticks (left-handed).
  - Swap Cross/Circle.
- **Xbox controllers** keep working as before.

**In-game mod menu**
- **Opening it:** in free roam, hold **D-pad Down** or press **F7**. While the game is paused, the same opens the "Modern Settings" panel.
- **In the main menu too:** on the title screen, press **F7** or hold **D-pad Down** to change graphics, controller, gameplay and cheat settings before you load a game.
- **Navigation:** Up/Down to move, **Cross** to select, **Circle** to go back, Left/Right to change values, L1/R1 to jump a page. Long lists scroll.
- **Map and waypoints:**
  - Full map with roads and named landmarks. Put a waypoint anywhere, or choose a landmark, a mission start or one of your pins.
  - The route follows real roads and paths, with turn-by-turn directions and distance.
  - A small street map at the bottom left, drawn from the **real Bullworth map** in dark colours. It comes up when there is somewhere to go (or always, if you like), turns with you and shows your route, with the next turn written under it. The full map page uses the same picture.
  - Each part can be turned off, and distances can be in metres or feet.
- **Objectives explained:** when a mission gives you an objective, the mod explains what to do in plain language and guides you to its marker. Pause and open **Objective** to read it again.
- **Fast Travel:** 46 landmarks grouped by district, your waypoint, and locations you pin yourself.
- **Fighting styles:** Jimmy fights as a Brawler from the start. Also: Boxer, Greaser, Bully, Jock, Dropout, Gary, or his original moves. All are made of the game's own fighters' moves.
  - Bare-handed and close to your target, tap **Square** (X on an Xbox controller) for a combo, or hold it for a heavy move. On someone lying down you get a ground attack (except as the Boxer).
  - Change the style in the menu. At the closet in the dorm, the menu opens right on that page.
  - It works in missions too (can be turned off), but not in lessons that wait for Jimmy's own moves.
  - The optional **Brawling Style** mod uses the same button. Use one or the other.
- **Weapons:** equip any weapon, refill ammo, or get all 14 weapons that can be stored at once.
- **Vehicles:** spawn and drive cars (police SUV, taxi, limo, sedans, trucks, bulldozer, go-kart, mower), drive the nearest vehicle (its driver gets out first), get out, car power (x1 to x3), unstick car. Jimmy brakes and switches the engine off before he gets out.
- **Take any car with Triangle:** press Triangle next to a car, parked or in traffic, and Jimmy takes it.
  - He walks to the door, pulls the driver out, holds them and pushes them away. Most drivers run; some fight back, the police always do. You get some trouble for it.
  - Press Triangle again to get out, beside the door.
  - **It works both ways:** someone who is fighting you can drag Jimmy out of a car that stands still. Drive off to avoid it, or turn off "People can drag you out".
  - It is off during missions, and you can switch it off.
- **Specific unlocks:** hobo fighting moves, gym wrestling moves, rubber band ball, skateboard, costumes and more, one at a time. The moves cannot be locked again.
- **Money:** give yourself money, or multiply what you earn (x2 to x10).
- **Time:** skip time, freeze the clock.
- **Graphics:** FOV, display mode (fullscreen / windowed / borderless), letterbox, HUD clock.
- **First person** (toggle with **V**): adjustable FOV, hide body.
- **Gameplay:** health regen, faster trouble cooldown, no 2 AM pass-out.
- **Unlock everything** (Gameplay, off by default): gives you the weapons, clothes and outfits. Turning it off removes only what it added.
  - Missions, chapters and fighting moves are not changed.
  - The wardrobe has a size limit in the game, so a few clothes may be left out.
  - Complete outfits may stay listed in the wardrobe after you turn it off.
- **Cheats (all off by default):** super jump (adjustable height), 1-hit KO, never wanted, unlimited health, unlimited ammo, infinite sprint.

**Graphics (optional)**
- **Launcher** (`run_launcher.bat`, needs Python 3): resolution, display mode, vsync, FPS limit, AA, shadows and more.
- **Presets:** a DXVK config (16x anisotropic filtering, low latency) and a ReShade preset (SMAA, sharpening, vibrance).

## Requirements

- Bully: Scholarship Edition, the **Steam** version.
- **Ultimate ASI Loader** (`dinput8.dll`): https://github.com/ThirteenAG/Ultimate-ASI-Loader/releases
- **Derpy's Script Loader (DSL) 7 or newer.** This is needed for the in-game menu and everything in it. The controller support and button icons work without it. Get it from the Bully modding community (Bully-Board).
- Optional:
  - **DXVK** (x32 `d3d9.dll`): https://github.com/doitsujin/dxvk/releases
  - **ReShade:** https://reshade.me
  - **Python 3**, for the launcher.

## Install

1. Install the requirements above. If you haven't run Bully since buying it, start it once.
2. Close Bully, then double-click **INSTALL.bat**. It finds your game automatically, or asks for the folder.
3. In Steam, go to **Bully > Properties > Controller** and choose **Disable Steam Input**. The mod handles PlayStation controllers itself.
4. Play.

The installer builds the PlayStation icons the waypoint road map and the map picture from your own game files, and keeps the originals (`*.xbox`). It also switches on Bully's hidden "Enable XInput" controller setting, and backs up that settings file first.

## Optional: HD textures and console audio

`add_downloads.ps1` adds two big mods by other people, if they are in your Downloads folder. Get them from their own mod pages; nothing of them is included here.

- **BullyAudioPatch** (about 4.5 GB installed): console-quality music, speech and sound effects, plus audio bug fixes.
- **BULLY ULTIMATE EDITION PACK**: HD menus, HUD, loading screens, class and poster textures, HD radar, 1080p intro films.

```
powershell -ExecutionPolicy Bypass -File add_downloads.ps1
```

- No game file is overwritten: everything goes into `update\` and `modloader\`. Run it again with `-Remove` to undo it.
- The Ultimate pack contains a whole copy of the game, older fixes included, and its `World.img` has three damaged names. The script takes only the textures and films that are really improved, and leaves the rest.
- The HD world textures also need **Bully Modloader** (`modloader_bully.asi`).
- The **4K Upscaled Cutscenes** films are not supported. In testing, the game stopped on the legal text screen with them.

## Uninstall

Double-click **UNINSTALL.bat**. It restores the original textures and controller settings and removes the mod files.

## Troubleshooting

- **Nothing in free roam on an existing save (no clock, no map).** Update the mod: older versions stopped if a save was still loading, this one waits for it.
- **The picture is dark.** Look at Options > Display > Brightness in the pause menu. It is stored in the save, and a save converted from another version can come with 0.
- **"Load failed! There is insufficient space".** The game shows this now and then although there is room. Choose to retry.
- **The controller does nothing.**
  - Make sure Steam Input is disabled for Bully.
  - Make sure DS4Windows, DSX or HidHide isn't hiding the controller.
  - Then check `xinput_ps.log` in the game folder. It records every step: controller found, game hooked, input read.
- **Something in the mod menu doesn't work.** Check `_derpy_script_loader\logs\main.log`.
- **Button icons didn't change.** Your game's texture files differ from the Steam release. The installer says so and leaves them untouched.

## How the controller fix works

Bully reads controllers through XInput. The included `xinput1_3.dll` reads PlayStation pads directly over HID, and makes the game treat them as XInput controllers. It patches Bully's controller check so this works for the Steam exe. It also bypasses overlay hooks (Steam overlay, capture tools) that would otherwise swallow the input. Source code is in `source\xinput_ps`, and it builds with Visual Studio Build Tools using `build.bat`.

The icon art and tools are in `icons\art` and `source\icon_tools`. No original game files are included in this package.

## Credits

Built with Derpy's Script Loader, Ultimate ASI Loader, DXVK and ReShade. Thanks to their authors.
