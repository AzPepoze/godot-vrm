# Spring bones

Hair, skirts, ribbons, tails and other hanging parts move by themselves and stay out of the body. This page explains how, and which settings change it. The pictures show hair, but every part works the same way.

## The idea

Every hanging part is made of chains of straight **spring bones**, for example one chain per strand of hair. The body is covered with invisible balls and capsules (pill shapes), called **colliders**. The addon turns each spring bone until all of it is outside the colliders, not only its tip.

![A strand of spring bones lies on the shoulder, outside the colliders around the head, chest and arms](images/spring-bone-idea.svg)

## One update

Spring bones are updated 60 times per second, in four steps. Below 60 fps, they are updated once per frame.

### 1. Move

Gravity, wind and stiffness move each spring bone, from the root to the tip.

![A strand swings from its old place to a new one. Gravity pulls it down, wind blows it to the side, stiffness turns it back to its own shape](images/spring-bone-step-1-move.svg)

### 2. Push out

The addon finds where the bone and a collider are closest, then turns the bone until it is outside. Its length never changes.

![A bone goes through the arm, is turned around its start until it is outside, then the next bone follows](images/spring-bone-step-2-push-out.svg)

A bone that starts inside a collider, like a hair root in the head, may not go deeper than its start.

> [!NOTE]
> Skirts often start inside the leg colliders. Such a bone cannot be pushed fully out, or the skirt would jump outward. So a skirt can still touch the legs more than hair touches the body.

### 3. Blend

Above 60 fps, the frames in between show a mix of the last two updates, so the motion stays smooth.

![The shown strand is between update 1 and update 2. Below the time line, a 144 Hz screen has more frames than there are updates](images/spring-bone-step-3-blend.svg)

### 4. Push out once more

The body also moves in between, so bones near it are checked again for that frame.

![The arm moved into the bone since the last update, so the bone is turned out again](images/spring-bone-step-4-push-again.svg)

## Colliders that fit the body

When a model is imported, its colliders are fitted to its mesh.

![Loose balls in the model file become one capsule as wide as the sleeve](images/spring-bone-fitted-colliders.svg)

- Balls close together on the same bone become one capsule, without gaps.
- A collider that is smaller than the mesh grows, by 4 cm at most. It never shrinks.
- Colliders on the head and neck keep their size.
- A missing shoulder collider is added when a spring bone already collides with both the upper arm and the chest.

The model's own colliders are kept, so you can switch back at any time.

## Settings

| Where | Setting | Default | What it does |
|---|---|---|---|
| **Import** dock | **Fit Colliders** | on | Creates the fitted colliders |
| `VRMSettings` | `use_fitted_colliders` | on | Off: use the model's own colliders |
| `VRMSettings` | `body_collision_radius_multiplier` | 1.0 | Makes all body colliders bigger or smaller |
| `VRMSpringBoneSimulation` | `simulation_rate` | 60 | Updates per second. `0`: once per frame |
| `VRMSpringBoneSimulation` | `whole_bone_collision` | on | Off: only keep the tip out |

- `VRMSettings` is in the `settings` of the model's **VRMInstance** node.
- `VRMSpringBoneSimulation` is a node the addon creates under the skeleton when the scene runs. Change it from a script.

## Good to know

- **Low frame rates:** around 30 fps, fast motion can push a spring bone up to about 1 cm into the body for a moment.
- **Hair floats above the body:** lower `body_collision_radius_multiplier` a little, or turn off `use_fitted_colliders`.
- **Models loaded while the game runs:** `GLTFDocument` does not fit colliders by itself. Before loading, call `set_additional_data(&"vrm/fit_colliders", true)` on the `GLTFState`.
- **A part goes straight through the body:** each spring bone only collides with the body parts the model's author linked to it. A tail without linked colliders is not stopped.
- **World objects:** spring bones resting on them (**Environment Collision**, off by default) can bounce.

## Sources

| Source | What the method takes from it |
|---|---|
| [VRM spring bone specification](https://github.com/vrm-c/vrm-specification/blob/master/specification/VRMC_springBone-1.0/README.md) | The motion, and balls and capsules as colliders |
| Godot Engine (MIT license): [capsule collision](https://github.com/godotengine/godot/blob/master/scene/3d/spring_bone_collision_capsule_3d.cpp), [spring bone simulator](https://github.com/godotengine/godot/blob/master/scene/3d/spring_bone_simulator_3d.cpp) | Testing the whole bone, and restoring its length after a push |
| Christer Ericson, *Real-Time Collision Detection*, section 5.1.9 | Finding the closest points of a bone and a capsule |
| Magica Cloth 2: [collision](https://magicasoft.jp/en/mc2_magicacloth_collidercollision/), [performance](https://magicasoft.jp/en/mc2_performance/) | A fixed number of updates per second with blending |
| Müller, Kim, Chentanez: [Fast Simulation of Inextensible Hair and Fur](https://matthias-research.github.io/pages/publications/FTLHairFur.pdf) | One pass from root to tip that keeps every length |

[Back to the README](../README.md)
