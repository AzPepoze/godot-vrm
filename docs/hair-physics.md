# Hair physics

Hair, skirts and other hanging parts move by themselves and stay out of the body. This page explains how, and which settings change it.

## The idea

A hair strand is a chain of straight **hair bones**. The body is covered with invisible balls and capsules (pill shapes), called **colliders**. The addon turns each hair bone until all of it is outside the colliders, not only its tip.

```text
    o-------------------o tip     hair bone
           ( arm )                collider
```

## One update

```mermaid
flowchart TB
    A["Move each hair bone: gravity, wind, stiffness"] --> B["Push the whole bone out of the colliders"]
    B --> C["Blend between the last two updates"]
    C --> D["Near the body? Push out once more"]
    D --> E["Show the hair"]
```

1. **Move:** hair is updated 60 times per second, from the root to the tip. Below 60 fps, it is updated once per frame.
2. **Push out:** the addon finds where the bone and a collider are closest, then turns the bone until it is outside. Its length never changes.
   - A bone that starts inside a collider, like a hair root in the head, may not go deeper than its start.
3. **Blend:** above 60 fps, the frames in between show a mix of the last two updates, so the motion stays smooth.
4. **Push out once more:** the body also moves in between, so bones near it are checked again for that frame.

## Colliders that fit the body

When a model is imported, its colliders are fitted to its mesh:

- Balls close together on the same bone become one capsule, without gaps.
- A collider that is smaller than the mesh grows, by 4 cm at most. It never shrinks.
- Colliders on the head and neck keep their size.
- A missing shoulder collider is added when hair already collides with both the upper arm and the chest.

The model's own colliders are kept, so you can switch back at any time.

> [!IMPORTANT]
> A model imported before 2.7.0 has no fitted colliders yet. Select its `.vrm` file, open the **Import** dock and click **Reimport**.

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

## See the colliders

In `VRMSettings`, turn on `gizmo_spring_bone` and `gizmo_show_body_collisions`. `gizmo_display_mode` picks the drawing style:

|                    Capsule                    |                      Line Circle                      |
| :-------------------------------------------: | :---------------------------------------------------: |
| ![Capsule](gizmo_springbone_capsule.png) | ![Line Circle](gizmo_springbone_line_circle.png) |

## Good to know

- **Low frame rates:** around 30 fps, fast motion can push hair up to about 1 cm into the body for a moment.
- **Hair floats above the body:** lower `body_collision_radius_multiplier` a little, or turn off `use_fitted_colliders`.
- **Models loaded while the game runs:** `GLTFDocument` does not fit colliders by itself. Before loading, call `set_additional_data(&"vrm/fit_colliders", true)` on the `GLTFState`.
- **World objects:** hair resting on them (**Environment Collision**, off by default) can bounce.

## Sources

| Source | What the method takes from it |
|---|---|
| [VRM spring bone specification](https://github.com/vrm-c/vrm-specification/blob/master/specification/VRMC_springBone-1.0/README.md) | The motion, and balls and capsules as colliders |
| Godot Engine (MIT license): [capsule collision](https://github.com/godotengine/godot/blob/master/scene/3d/spring_bone_collision_capsule_3d.cpp), [spring bone simulator](https://github.com/godotengine/godot/blob/master/scene/3d/spring_bone_simulator_3d.cpp) | Testing the whole bone, and restoring its length after a push |
| Christer Ericson, *Real-Time Collision Detection*, section 5.1.9 | Finding the closest points of a bone and a capsule |
| Magica Cloth 2: [collision](https://magicasoft.jp/en/mc2_magicacloth_collidercollision/), [performance](https://magicasoft.jp/en/mc2_performance/) | A fixed number of updates per second with blending |
| Müller, Kim, Chentanez: [Fast Simulation of Inextensible Hair and Fur](https://matthias-research.github.io/pages/publications/FTLHairFur.pdf) | One pass from root to tip that keeps every length |

[Back to the README](../README.md)
