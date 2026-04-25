# 3D First-Person Controller Template (Default)

A Godot 4.6 template providing a first-person character controller with mouse-look camera and movement systems.

## Main Scene (main.tscn)

The main scene contains:
- `DirectionalLight3D` - Basic scene lighting
- `Floor` (StaticBody3D) - Simple ground plane with grid shader and collision
- `Player` - Instance of Player.tscn

**This is where you build your game.** Add terrain, environments, enemies, NPCs, and game systems here.

## Player Scene Hierarchy

```
Player (CharacterBody3D) [MovementController]
├── CollisionShape3D (CapsuleShape3D, radius=0.4)
├── Head (Node3D at Y=1.8, eye height) [PlayerCameraController]
│   └── Camera3D (current=true)
└── CrosshairLayer (CanvasLayer)
	└── Crosshair (Control) [Crosshair]
```

First-person camera with mouse look. Head is at eye height (Y=1.8). Yaw and pitch applied directly to Head.

## Input Actions

Defined in `project.godot`:

| Action | Default Key | Description |
|--------|-------------|-------------|
| `move_forward` | W | Move forward |
| `move_back` | S | Move backward |
| `move_left` | A | Strafe left |
| `move_right` | D | Strafe right |
| `jump` | Space | Jump |
| `sprint` | Shift | Sprint (hold) |

Handled by `player_camera_controller.gd`:

| Input | Description |
|-------|-------------|
| Mouse movement | Look around (when captured) |
| Escape | Release mouse cursor |
| Mouse click | Recapture mouse cursor |

## What the Template Handles Automatically

Do NOT manually apply these — they are already baked into the template:

| Fix | Where it's handled |
|-----|-------------------|
| Input actions (move, jump, sprint) | Defined in `project.godot` |
| AbilityHolder node | Already added to `Player.tscn` — no manual wiring needed when using `InstallModule` |
| Ability input actions (interact, primary_action, etc.) | Injected by `InstallModule` into `project.godot`; self-registered at runtime by each ability |
| UI input blocking | Built into ability source scripts (e.g. `inventory_ability.gd`, `crafting_ability.gd`) |
