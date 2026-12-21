# AMIR FANTASY 3D — Magic & 30 Characters

Source project prototype for Godot 4.3, Compatibility renderer (OpenGL).

## Prototype features
- Target cap 60 FPS; actual FPS depends on device.
- 8 spell elements: Fire, Lightning, Ice, Wind, Healing, Darkness, Earth, Demon.
- Touch controls: movement, attack, cast spell, change element, change character.
- Mana cost, cooldown, mana regeneration, spell visual effects, healing.
- 30 selectable character names; currently they share a base model with color variations. Unique models, outfits and animations are future work.
- One slime enemy, basic combat, XP, levels and coins.

## Open and test
1. Open this folder in Godot 4.3 or compatible Godot 4.x.
2. Run `Main.tscn`.
3. Check the Output panel for script or runtime errors.

## Android
This ZIP is a Godot source project, not an APK. Android export still requires an Android export preset, Godot export templates, Android SDK/JDK and a signing setup. Test on a device before release. For a 3 GB RAM phone, start with 960x540 and lower effects if performance is poor.

## Important
The script was repaired for missing mana regeneration state, malformed newline escapes, missing spell/character buttons, and character material assignment. It has not been executed in the Godot editor in this environment, so it still needs an actual Godot run test before APK export.
