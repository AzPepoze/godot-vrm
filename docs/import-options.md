# Import options

Available in the Import dock when selecting a `.vrm` file:

| Option | Description | Values |
|---|---|---|
| **Head Hiding Method** | Controls first/third-person head visibility | `ThirdPersonOnly`, `FirstPersonOnly`, `FirstWithShadow`, `Layers`, `LayersWithShadow`, `IgnoreHeadHiding` |
| **First/Third Person Layers** | Render layer masks for `Layers` mode | Layer bitmask (default: first=2, third=4) |
| **Bone Rename** | How skeleton bones are renamed on import | See [Bone Rename Modes](#bone-rename-modes) |
| **Skeleton Name** | Skeleton node name after import | `Skeleton3D` (default, for Blender) or `GeneralSkeleton` (for BoneMap profiles) |
| **Remove End Bones** | Strips empty end-bone nodes from the skeleton | `true` / `false` |
| **Fit Colliders** | Fits the body colliders to the mesh, see [Hair physics](hair-physics.md) | `true` (default) / `false` |

## Global Defaults

> [!NOTE]
> Import options are shown under the **Advanced** mode.

Set defaults once in **Project Settings → General → VRM → Import** instead of configuring per-file:

| Setting | Purpose |
|---|---|
| `vrm/import/head_hiding_method` | Default head hiding mode |
| `vrm/import/bone_rename` | Default bone rename mode |
| `vrm/import/skeleton_name` | Default skeleton node name |
| `vrm/import/remove_end_bones` | Default remove end bones |
| `vrm/import/fit_colliders` | Default fit colliders |
| `vrm/import/v1_rotate_180` | Rotate VRM 1.0 models 180° on Y axis |

In the import dialog, **Use Custom Import Settings** (disabled by default) lets you use settings from a specific file instead of the project defaults.

## Bone Rename Modes

| Mode | Description |
|---|---|
| **None** | Keep original VRM bone names as-is |
| **Humanoid** | Convert to standard Godot humanoid names (`Hips`, `Spine`, etc.) |
| **Symmetrize VRoid** | Mirror VRoid bone names on the X axis |

[Back to the README](../README.md)
