# Offroad Jungle — Android 3D Game starter

A playable Godot 4 project foundation: orange off-road SUV, third-person follow camera, procedural forest, muddy track, puddles, fog, rain particles and on-screen driving controls.

## Open and test
1. Install Godot 4.3 or newer on a computer, or use a compatible cloud build environment.
2. Import `project.godot`.
3. Press Play (F6/F5) to run the game.
4. Desktop controls: Arrow keys / WASD. Mobile controls are shown on screen.

## Android APK
This repository is the game source. An APK is not included yet because Android export requires Godot export templates, Android SDK, and signing configuration. Configure those in a cloud build runner before distributing an APK.

## Current prototype limitations
- The world is a procedural starter scene, not a finished commercial open world.
- Vehicle handling is an arcade prototype, not a full suspension/tyre simulation.
- The forest uses generated primitive meshes; custom high-detail vehicle and vegetation assets can be added in the next iteration.
- Terrain collision is basic and the road is not yet a fully sculpted terrain system.
