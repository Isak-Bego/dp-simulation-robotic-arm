# Robot Arm Simulation

A 3D robotic-arm simulator built in the **Godot Engine 4.7** (GDScript). The arm
is a chain of revolute joints with a two-finger parallel gripper at the tip. You
can drive it from an on-screen control panel, and an event log reports what
happens.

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
│   RobotSceneView (scene root: builds the arm, ticks the frame)   │
│   RobotJointView · RevoluteJointView · EndEffectorView               │
│   ParallelGripperView · JointAnglePanelView · EventLogView               │
└───────────────┬─────────────────────────────────────────────┘
				│ builds / submits commands / observes signals
┌───────────────▼─────────────────────────────────────────────┐
│ CONTROL  (scene-free: turns intent into commands, runs them) │
│   RobotController · CommandQueue                             │
└───────────────┬─────────────────────────────────────────────┘
				│ mutates / advances
┌───────────────▼─────────────────────────────────────────────┐
│ DOMAIN  (scene-free, authoritative state + rules)           │
│   ArmModel · JointModel / RevoluteJointModel · EffectorModel           │
│   ParallelGripperModel · ForwardKinematicsModel · Commands        │
│   Sensors                                                    │
└─────────────────────────────────────────────────────────────┘
```

### Naming convention

- **Domain** types end in `Model` (scene-free state and rules).
- **Presentation** types end in `View` (Godot nodes that render or host UI).
- **Control** keeps its own names (`RobotController`, `CommandQueue`).

| Role | Domain | Presentation |
| --- | --- | --- |
| Scene root | — | `RobotSceneView` |
| Abstract joint | `JointModel` | `RobotJointView` |
| Revolute joint | `RevoluteJointModel` | `RevoluteJointView` |
| Abstract tool | `EffectorModel` | `EndEffectorView` |
| Parallel gripper | `ParallelGripperModel` | `ParallelGripperView` |
| Kinematics | `KinematicsModel` / `ForwardKinematicsModel` | — |
| Commands | `CommandModel` / `RotateJointCommandModel` / `SetGripperCommandModel` | — |
| Sensors | `SensorModel` / `JointLimitSensorModel` | — |
| UI | — | `JointAnglePanelView` / `EventLogView` |
| Aggregate | `ArmModel` | — |

Concrete joint/effector views live under `presentation/joints/revolute/` and
`presentation/effectors/parallel_gripper/`, next to their scenes.

### The single source of truth

The **`ArmModel`** (domain) owns the authoritative state of the arm: its ordered
joints, the effector, and one limit sensor per revolute joint. The presentation
nodes own **no state** — at startup `RobotSceneView` (the script on the scene's root
node) asks each view for `create_model()`, hands those models to the `ArmModel`,
**binds** each view, and gives the finished arm to a `RobotController`. From then
on a view is a pure renderer that reacts to its model's `changed` signal. The
scene is a *blueprint*; the domain is the truth.

Neither the domain nor the controller knows about nodes, so the whole arm *and*
its controller are testable with no scene at all (see
`tests/arm/test_arm_integration.gd` and `tests/control/test_robot_controller.gd`).

The domain models the arm as **one serial chain** whose links are pure offsets.
`RobotSceneView` therefore checks, while building, that every joint node is a direct
child of the previous one and is not rotated at rest, and reports an error if
not — otherwise the kinematics would silently disagree with what is drawn.
`tests/presentation/test_robot_scene.gd` verifies that the computed tip position
equals the gripper node's actual position, before and after a move.

---

## How a frame runs

`RobotSceneView._process(delta)` calls `controller.update(delta)`, which does two
things:

1. **`queue.update()`** — the sequenced command queue finishes the current
   command once it has reached its goal, then starts the next one.
2. **`arm.advance(delta)`** — a single domain step eases every moving joint and
   the effector toward their targets. This is the only place anything moves.

Any change a joint/effector model makes emits `changed`, and the bound views
re-render. Nothing polls anything every frame.

Discrete actions from the UI (slider release, gripper button) become `CommandModel`s
and go through `controller.submit()`. The controller also exposes `jog()` for
scripted / future live input; while a queued command is driving a joint,
`jog()` on that joint is ignored so the command always reaches its angle.

---

## Design decisions & patterns

### CommandModel (control layer) — `CommandQueue`, `CommandModel` and subclasses
Every discrete action is a `CommandModel` object (`RotateJointCommandModel`,
`SetGripperCommandModel`). Commands are **target-based**: `start()` only sets a goal
and returns; the motion plays out over subsequent frames, in `arm.advance()`. A
command reports `is_done()` once **its own** goal is reached — the joint sitting
at the angle this command asked for (`RevoluteJointModel.is_at`) — not merely once the
joint has stopped.

`CommandQueue` is therefore **properly sequenced**: it runs one command at a
time and only starts the next once the current one has reached its goal. The UI
and tests are just command producers.

A slider drag produces **one** command, when the handle is released; while
dragging, the row shows the angle being chosen and the arm does not move.

### Configuration is validated
A queue that waits for a goal must be able to rely on the goal being reachable.
`RevoluteJointModel.configure()` and `ParallelGripperModel.configure()` therefore
reject values that would break that — a zero rotation axis, a minimum above the
maximum, a speed of zero or less — by reporting an error and using a safe value
instead, so a mis-set Inspector field is loud but cannot stall the queue.

### Observer (push-based signals everywhere)
State objects emit signals instead of being polled:
- `RevoluteJointModel` / `ParallelGripperModel` emit `changed` whenever their value
  or their target changes → the views re-render.
- Every `SensorModel` reports through one signal, `triggered(message)`.
  Sensors are attached by the part they watch (`RevoluteJointModel` adds its
  own limit sensor), not by the arm; that part calls `evaluate()` on state
  change so the sensor never connects back (avoids a RefCounted cycle).
- `EventLogView` walks each joint's and effector's `sensors` (and the queue's
  `command_started` / `command_finished`), so a new kind of sensor shows up in
  the log with no change to it.
- `JointAnglePanelView` subscribes to the joints' `changed`. There is **no per-frame
  polling**.
- The gripper button observes the gripper model too, so it follows a toggle
  submitted from anywhere.

Observers subscribe to the individual joint and effector models. `ArmModel` has
no aggregate signal of its own: relaying its parts' signals would make the arm
and its joints reference each other, and they would never be freed.

The UI panels find their controller through their scene `owner` (the
`RobotSceneView` at the root of `robot.tscn`), not through the tree's current scene,
so they keep working when the robot is instanced inside a larger scene. If the
owner is not a `RobotSceneView` they report an error instead of quietly bypassing
the queue.

### Strategy (domain layer) — `KinematicsModel`
`KinematicsModel` is an abstract strategy for computing the arm's geometry;
`ForwardKinematicsModel` is the concrete implementation. `ArmModel` delegates
`end_effector_transform()` to whichever strategy is installed, so a different
solver could be swapped in without touching the arm or the views. The **Tip
position** line in the Joint Angles panel is that result, refreshed whenever a
joint changes.

### A note on joints and extensibility
`JointModel` (domain) and `RobotJointView` (presentation) are the abstract templates;
`RevoluteJointModel` / `RevoluteJointView` are the concrete pair, just as
`EffectorModel` / `EndEffectorView` pair with `ParallelGripperModel` /
`ParallelGripperView`. KinematicsModel never reads a revolute axis/angle directly — it
asks for `local_transform()`. That one method is the seam: a future
prismatic/linear joint only has to provide its own `local_transform()` (and a
matching view with `create_model` / `bind`) and the rest keeps working.

---

## Controls

| Input | Action |
| --- | --- |
| **Joint Angles panel** (top-left) | Drag a slider and release to send a joint to an absolute angle |
| **Tip position** (in the panel) | Where the tool tip is, in the robot's own space, from the kinematics |
| **Gripper button** (in the panel) | Toggle the gripper; also reflects toggles submitted elsewhere |
| **Event Log** (top-right) | Live feed of commands and sensor events, naming the joint involved |

---

## Extending the simulation

The layering is designed so new types need minimal, localized changes:

- **New joint** — subclass domain `JointModel` and presentation `RobotJointView`.
  Implement `local_transform()` / `create_model()` / `bind()`; put the view and
  its scene under `presentation/joints/<kind>/`. `ForwardKinematicsModel` and
  `RobotSceneView` need no change.
- **New effector/tool** — subclass `EffectorModel` and `EndEffectorView`. Implement
  `create_model()` / `bind()` and, if it has controls, override
  `build_controls()` — the UI panel picks them up automatically. Put the view
  under `presentation/effectors/<kind>/`.
- **New sensor** — subclass `SensorModel`, implement `evaluate()`, emit
  `triggered(message)` when the condition edges. Attach it on the joint or
  effector via `add_sensor()` (or in that part's `_init`); the event log picks
  it up with no edits.
- **New command** — subclass `CommandModel` and implement `start()`. If it takes
  time, override `is_done()` to compare the model with the goal the command
  set, and override `drives()` to name the model it moves so jogging cannot
  interfere with it.

---

## Testing

The project is tested with **GdUnit4** (bundled in `addons/gdUnit4/`), and
everything runs **headlessly**. The domain suites load no scene at all. One
further suite loads the real `robot.tscn` and drives it like a user would
(simulated mouse on the sliders and button) to test the wiring between the
layers.

```bash
# From the project root; GODOT_BIN must point at a Godot 4.7 executable:
GODOT_BIN=/path/to/godot addons/gdUnit4/runtest.sh -a tests
```

You can also run the suites from the Godot editor via the GdUnit4 panel.

Test suites:

| Suite | What it covers |
| --- | --- |
| `tests/joints/test_revolute_joint.gd` | Limits, clamping, target-based motion, jogging, signals, configuration validation |
| `tests/kinematics/test_forward_kinematics.gd` | Forward-kinematics composition |
| `tests/arm/test_arm_model.gd` | The `ArmModel` aggregate, per-joint sensors, `advance()`, and that the arm is freed when released |
| `tests/commands/test_command_queue.gd` | Commands done only at their own goal, `drives()`, sequenced queue ordering |
| `tests/sensors/test_joint_limit_sensor.gd` | Event-driven limit detection, reported through `SensorModel.triggered` |
| `tests/control/test_robot_controller.gd` | **The controller, no scene**: submit, jogging, command priority over jogging, gripper toggle |
| `tests/effectors/test_parallel_gripper_model.gd` | Gripper closure behaviour, speed validation |
| `tests/arm/test_arm_integration.gd` | **Full arm + controller end-to-end, no scene** |
| `tests/presentation/test_robot_scene.gd` | **The real scene**: view binding, kinematics vs. drawn pose, tip readout, slider drag → one command, gripper button, event log, nested placement, layout checks |

The validation and layout tests deliberately trigger the errors they check for,
so `ERROR:` lines for those messages in the test output are expected.

---

## Project layout

```
domain/                 # *Model — scene-free state + rules
  arm/                  ArmModel.gd
  joints/               JointModel.gd, RevoluteJointModel.gd
  effectors/            EffectorModel.gd, ParallelGripperModel.gd
  kinematics/           KinematicsModel.gd, ForwardKinematicsModel.gd
  commands/             CommandModel.gd, RotateJointCommandModel.gd,
						SetGripperCommandModel.gd
  sensors/              SensorModel.gd, JointLimitSensorModel.gd
control/                # orchestration (no Model/View suffix)
  RobotController.gd, CommandQueue.gd
presentation/           # *View — Godot nodes; own no state
  RobotSceneView.gd     # script on the root of robot.tscn
  joints/
	RobotJointView.gd
	revolute/           RevoluteJointView.gd + joint scenes
  effectors/
	EndEffectorView.gd
	parallel_gripper/   ParallelGripperView.gd + scene
  ui/                   JointAnglePanelView.gd, EventLogView.gd
tests/                  # mirrors domain / control / presentation
robot.tscn              # main scene
main.tscn               # ground plane (unused for now)
```

---

## Credits

Course project for **Design Patterns UE (448.059 / INP.307UF)**, TU Graz, WS26 —
Isak Bego & Patrik Landeka. See `LICENSE`.

AI tools were used to assist with the implementation and are documented as
required by the course.
