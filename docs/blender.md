# Work with Blender

For a smooth Blender ↔ Godot animation workflow:

1. Install the [VRM Add-on for Blender](https://vrm-addon-for-blender.info/en/)
2. Import your `.vrm` into Blender with the addon
3. Animate your model in Blender
4. Import your `.blend` file into Godot
5. In the Import dock for the `.blend` file:
     - Locate the VRM skeleton (may be called **Skeleton3D**)
     - Go to **Skeleton → Retarget → Bone Map**
     - Click **Add Bone Map** (create a new one)
     - Set its profile to **SkeletonProfileHumanoid**
     - Verify each bone is mapped correctly

**Recommended import settings for Blender:**

| Setting | Recommended Value | Why |
|---|---|---|
| **Bone Rename** | `Humanoid` | Works with the skeleton setup above; other modes (`None`, `Symmetrize VRoid`) are optional if you know what you're doing |
| **Skeleton Name** | `Skeleton3D` | Matches skeleton names inside `.blend` imports |

[Back to the README](../README.md)
