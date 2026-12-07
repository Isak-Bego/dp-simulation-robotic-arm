# Robot Arm Simulation

A 3D robotic-arm simulator for Godot 4.7.

## Requirements

Install [Godot 4.7](https://godotengine.org/download/). The project feature flag is `4.7`. The report's test run used Godot 4.7.2 stable.

## Run from the editor

1. Open Godot and choose **Import**.
2. Select `project.godot` in this folder and import it.
3. Press **Play** (F5).

The main scene is `main.tscn`. The window opens maximized.

## Run from the command line

From this folder, with the Godot executable on your `PATH`:

```bash
godot --path .
```

On macOS the executable inside the app bundle is `Godot.app/Contents/MacOS/Godot`.

## Controls

**Joint Angles** (top-left): drag a slider and release to move that joint, or type an angle and press Enter. **Tip position** shows where the tool tip is.

**Gripper:** the button toggles open and close. The slider under it sets closure from 0 (open) to 1 (closed). Release the slider to apply it.

**Camera:** right-drag orbits, middle-drag pans, and the scroll wheel zooms.

## Demonstration

Short demonstration shows robot picking up one ball and moving it to the other box.

https://github.com/user-attachments/assets/8d55fc08-65d8-4f23-81b1-983084c8dfa4



