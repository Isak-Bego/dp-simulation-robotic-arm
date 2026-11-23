# Robot Arm Simulation

A 3D robotic-arm simulator built in the **Godot Engine 4.7** (GDScript). The arm
is a chain of revolute joints with a two-finger parallel gripper at the tip. You
can drive it from the keyboard or from an on-screen control panel, and an event
log reports what happens.

The project is a Design Patterns course project. Its defining property is that
**all of the interesting logic lives in a scene-free "domain" layer that can be
run and unit-tested without ever loading a 3D scene.**

---

## Architecture at a glance

The code is split into three layers. Dependencies only ever point **downward**;
the domain layer never references the scene and talks back upward only by
emitting signals.

```
┌─────────────────────────────────────────────────────────────┐
│ PRESENTATION  (Godot scenes & nodes — views only)            │
│   RobotJoint · ParallelGripper · JointAnglePanel · EventLog  │
│   RobotScene (composition helper)                            │
└───────────────┬─────────────────────────────────────────────┘
				│ builds / submits commands / observes signals
┌───────────────▼─────────────────────────────────────────────┐
│ CONTROL  (turns intent into commands, runs them)            │
│   RobotController · CommandQueue                             │
└───────────────┬─────────────────────────────────────────────┘
				│ mutates / advances
┌───────────────▼─────────────────────────────────────────────┐
│ DOMAIN  (scene-free, authoritative state + rules)           │
│   ArmModel · RevoluteJoint · ParallelGripperModel           │
│   ForwardKinematics (Strategy) · Commands · Sensors         │
└─────────────────────────────────────────────────────────────┘
```

### The single source of truth

The **`ArmModel`** (domain) owns the authoritative state of the arm: its ordered
joints and the effector. The presentation nodes own **no state** — at startup
`RobotScene.build_arm_model()` reads each view's editor configuration, creates the
domain models, hands them to the `ArmModel`, and then **binds** each view to its
model. From then on a view is a pure renderer that reacts to its model's
`changed` signal. The scene is a *blueprint*; the domain is the truth.

This is what makes the whole arm testable with no scene at all
(see `tests/arm/test_arm_integration.gd`).

The domain models the arm as **one serial chain** whose links are pure offsets.
`RobotScene` therefore checks, while building, that every joint node is a direct
child of the previous one and is not rotated at rest, and reports an error if
not — otherwise the kinematics would silently disagree with what is drawn.
`tests/scene/test_robot_scene.gd` verifies that the computed tip position equals
the gripper node's actual position, before and after a move.

---

## How a frame runs

`RobotController._process(delta)` does exactly three things, in order:

1. **`_handle_input(delta)`** — live keyboard "jogging" sets joint *targets*
   directly; the gripper toggle is turned into a command and submitted.
2. **`_queue.update()`** — the sequenced command queue finishes the current
   command once it has reached its goal, then starts the next one.
3. **`_arm.advance(delta)`** — a single domain step eases every moving joint and
   the effector toward their targets.

Any change a joint/effector model makes emits `changed`, and the bound views
re-render. Nothing polls anything every frame.

### Jogging versus queued commands

Jogging and commands both work by setting a joint's target, so one rule decides
who wins: **the running command owns the models it drives.** Each command
answers `drives(model)`, the queue exposes `is_driving(model)`, and the
controller skips jogging a joint while the running command is driving it. The
command therefore always reaches the angle it was asked for; jogging that joint
resumes the moment the command finishes, and other joints can be jogged
throughout.

---

## Design decisions & patterns

### Command (control layer) — `CommandQueue`, `Command` and subclasses
Every discrete action is a `Command` object (`RotateJointCommand`,
`SetGripperCommand`). Commands are **target-based**: `execute()` only sets a goal
and returns; the motion plays out over subsequent frames. A command reports
`is_done()` once **its own** goal is reached — the joint sitting at the angle
this command asked for — not merely once the joint has stopped.

`CommandQueue` is therefore **properly sequenced**: it runs one command at a
time and only starts the next once the current one has reached its goal. The UI,
the keyboard and tests are all just command producers.

A slider drag produces **one** command, when the handle is released; while
dragging, the row shows the angle being chosen and the arm does not move.

### Configuration is validated
A queue that waits for a goal must be able to rely on the goal being reachable.
`RevoluteJoint.configure()` and `ParallelGripperModel.configure()` therefore
reject values that would break that — a zero rotation axis, a minimum above the
maximum, a speed of zero or less — by reporting an error and using a safe value
instead, so a mis-set Inspector field is loud but cannot stall the queue.

### Observer (push-based signals everywhere)
State objects emit signals instead of being polled:
- `RevoluteJoint` / `ParallelGripperModel` emit `changed` → the views re-render.
- `JointLimitSensor` subscribes to a joint's `changed` signal and re-emits
  higher-level `limit_reached` / `limit_left` events.
- `EventLog` and `JointAnglePanel` subscribe to those signals (and the queue's
  `command_started` / `command_finished`). There is **no per-frame polling**.
- The gripper button observes the gripper model too, so it follows a toggle
  made with the Space key.

Observers subscribe to the individual joint and effector models. `ArmModel` has
no aggregate signal of its own: relaying its parts' signals would make the arm
and its joints reference each other, and they would never be freed.

The UI panels find their controller through their scene `owner` (the root of
`base.tscn`), not through the tree's current scene, so they keep working when
the robot is instanced inside a larger scene. If the owner is not a controller
they report an error instead of quietly bypassing the queue.

### Strategy (domain layer) — `Kinematics`
`Kinematics` is an abstract strategy for computing the arm's geometry;
`ForwardKinematics` is the concrete implementation. `ArmModel` delegates
`end_effector_transform()` to whichever strategy is installed, so a different
solver could be swapped in without touching the arm or the views.

### A note on joints and extensibility
`RevoluteJoint` is deliberately concrete (not a misleadingly general "Joint").
Kinematics never reads its axis/angle directly — it asks for
`local_transform()`. That one method is the seam: a future prismatic/linear
joint only has to provide its own `local_transform()` and forward kinematics
keeps working unchanged.

---

## Controls

| Input | Action |
| --- | --- |
| **←/→ arrows** | Jog the yaw (base) joint |
| **↑/↓ arrows** | Jog the pitch joint |
| **Space** | Toggle the gripper open/closed |
| **Joint Angles panel** (top-left) | Drag a slider and release to send a joint to an absolute angle |
| **Gripper button** (in the panel) | Toggle the gripper; also reflects a toggle made with Space |
| **Event Log** (top-right) | Live feed of commands and sensor events, naming the joint involved |

The panel's controls are mouse-only on purpose: the arrow keys and Space already
drive the arm, and a focused slider or button would react to the same key press
a second time.

---

## Extending the simulation

The layering is designed so new types need minimal, localized changes:

- **New joint kinematics** — add a joint type that implements
  `local_transform()`; `ForwardKinematics` needs no change.
- **New effector/tool** — subclass `EffectorModel` (scene-free behaviour) and
  `EndEffector` (the view). Implement `create_model()` / `bind()` and, if it has
  controls, override `build_controls()` — the UI panel picks them up
  automatically, no edits required.
- **New sensor** — subclass `Sensor` and connect to the model signal you care
  about in the constructor; add a listener (e.g. in `EventLog`).
- **New command** — subclass `Command`. If it takes time, override `is_done()`
  to compare the model with the goal the command set, and override `drives()`
  to name the model it moves so jogging cannot interfere with it.

---

## Testing

The project is tested with **GdUnit4** (bundled in `addons/gdUnit4/`), and
everything runs **headlessly**. The domain suites load no scene at all. One
further suite loads the real `base.tscn` and drives it like a user would
(simulated mouse on the sliders and button, simulated key actions) to test the
wiring between the layers.

```bash
# From the project root; GODOT_BIN must point at a Godot 4.7 executable:
GODOT_BIN=/path/to/Godot addons/gdUnit4/runtest.sh -a tests
```

You can also run the suites from the Godot editor via the GdUnit4 panel.

Test suites:

| Suite | What it covers |
| --- | --- |
| `tests/joints/test_revolute_joint.gd` | Limits, clamping, target-based motion, signals, configuration validation |
| `tests/kinematics/test_forward_kinematics.gd` | Forward-kinematics composition |
| `tests/arm/test_arm_model.gd` | The `ArmModel` aggregate, `advance()`, and that the arm is freed when released |
| `tests/commands/test_command_queue.gd` | Commands done only at their own goal, `drives()`, sequenced queue ordering |
| `tests/sensors/test_joint_limit_sensor.gd` | Event-driven limit detection |
| `tests/effectors/test_parallel_gripper_model.gd` | Gripper closure behaviour, speed validation |
| `tests/arm/test_arm_integration.gd` | **Full arm + queue end-to-end, no scene** |
| `tests/scene/test_robot_scene.gd` | **The real scene**: view binding, kinematics vs. drawn pose, slider drag → one command, command priority over jogging, gripper button, event log, nested placement, layout checks |

The validation and layout tests deliberately trigger the errors they check for,
so `ERROR:` lines for those messages in the test output are expected.

---

## Project layout

```
domain/            # scene-free, authoritative state + rules (the core)
  arm/             ArmModel.gd
  joints/          RevoluteJoint.gd
  kinematics/      Kinematics.gd, ForwardKinematics.gd      (Strategy)
  commands/        Command.gd, RotateJointCommand.gd, SetGripperCommand.gd
  sensors/         Sensor.gd, JointLimitSensor.gd           (Observer)
  effectors/       EffectorModel.gd, ParallelGripperModel.gd
control/           # intent -> commands -> execution
  RobotController.gd, CommandQueue.gd
presentation/      # Godot views; own no state, just render
  RobotScene.gd
  joints/          RobotJoint.gd + joint scenes
  effectors/       EndEffector.gd, ParallelGripper.gd + scene
  ui/              JointAnglePanel.gd, EventLog.gd, GuiGripper.gd
tests/             # GdUnit4 suites (headless); tests/scene/ loads base.tscn
base.tscn          # main scene (the arm, camera, light, UI)
main.tscn          # ground plane (not used by base.tscn yet)
```

---

## Credits

Course project for **Design Patterns UE (448.059 / INP.307UF)**, TU Graz, WS26 —
Isak Bego & Patrik Landeka. See `LICENSE`.

AI tools were used to assist with the implementation and are documented as
required by the course.
