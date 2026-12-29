<h1 align="center">
  <img src="docs/images/logo.png" alt="Logo" width="128" height="128" style="border-radius: 20px;"/><br>
  ✦ GODOT VRM ✦
</h1>

<p align="center">
  <strong>◈ VRM importer, exporter, and runtime spring bone physics for Godot Engine 4.3+ ◈</strong>
  <br>
  <strong>◈ Includes a standalone MToon shader ◈</strong>
</p>

<p align="center">
  <a href="https://github.com/AzPepoze/godot-vrm/releases/latest">
    <img src="https://img.shields.io/github/v/release/AzPepoze/godot-vrm?style=for-the-badge&label=%E2%97%88%20RELEASE%20%E2%97%88&labelColor=%23181818&color=%23458dc0" alt="Latest Release">
  </a>
  <a href="https://github.com/AzPepoze/godot-vrm/stargazers">
    <img src="https://img.shields.io/github/stars/AzPepoze/godot-vrm?style=for-the-badge&label=%E2%97%88%20STARS%20%E2%97%88&labelColor=%23181818&color=%23458dc0" alt="Stars">
  </a>
  <a href="https://godotengine.org/asset-library/asset/5222">
    <img src="https://img.shields.io/badge/%E2%97%88%20ASSET%20LIBRARY%20%E2%97%88-DOWNLOAD-458dc0?style=for-the-badge&labelColor=%23181818" alt="Godot Asset Library">
  </a>
</p>

> [!IMPORTANT]
> An active fork and continuation of the excellent [V-Sekai/godot-vrm](https://github.com/V-Sekai/godot-vrm), providing ongoing maintenance and major performance upgrades. Maintained by **[AzPepoze](https://github.com/AzPepoze)**.

![VRM characters in Godot](docs/images/overview.png)

## What it does

**[VRM](https://vrm.dev/en/)** is a file format for 3D avatars. **[VRoid Studio](https://vroid.com/en/studio)** is a free tool to make your own. This addon brings them into Godot:

| Feature | What you get |
|---|---|
| **Import** | VRM 0.0 and VRM 1.0 files as ready-to-use scenes |
| **Hair and cloth motion** | Spring bones in C++ (GDExtension) that [stay out of the body](docs/spring-bones.md) |
| **Wind** | Directional and turbulent wind for spring bones |
| **Environment collision** | Spring bones can collide with Godot's physics bodies |
| **Editor gizmos** | See spring bones and colliders in the 3D viewport |
| **Group multipliers** | Change the hit radius per group (e.g. Hair, Skirt) on each character |
| **Shared settings** | One `VRMSettings` resource for many avatars, or one per character |
| **MToon** | The anime-style VRM shader, also usable on its own |

|     VRM 0.0 Import      |     VRM 1.0 Import      |
| :---------------------: | :---------------------: |
| ![VRM 0.0](docs/images/import-vrm0.png) | ![VRM 1.0](docs/images/import-vrm1.png) |

## Install

Pick one way. You need Godot 4.3 or newer.

### Godot Asset Library (easiest)

1. Open the **AssetLib** tab in Godot
2. Search for [this asset](https://godotengine.org/asset-library/asset/5222)
3. Download and install it
4. Open **Project Settings → Plugins**
5. Enable both plugins

### Manual install

1. Download the latest `.zip` from the [Releases page](https://github.com/AzPepoze/godot-vrm/releases/latest)
2. Unpack it
3. Copy `addons/vrm` and `addons/mtoon` into your project's `addons` folder — **do not rename them**
4. Open **Project Settings → Plugins**
5. Enable both plugins

### Git submodules

1. Add both addons to your project:

   ```bash
   git submodule add -b vrm https://github.com/AzPepoze/godot-vrm addons/vrm
   git submodule add -b mtoon https://github.com/AzPepoze/godot-vrm addons/mtoon
   ```

2. Open **Project Settings → Plugins**
3. Enable both plugins

The `vrm` and `mtoon` branches are updated automatically from `main`. They are locked: a push from anyone else is refused, so make changes on `dev`.

## Update

Use the same way you installed it.

### Godot Asset Library

1. Open the **AssetLib** tab in Godot
2. Search for [this asset](https://godotengine.org/asset-library/asset/5222)
3. Download and install it again

### Manual install

1. Download the latest `.zip` from the [Releases page](https://github.com/AzPepoze/godot-vrm/releases/latest)
2. Unpack it
3. Delete `addons/vrm` and `addons/mtoon` in your project
4. Copy the new `addons/vrm` and `addons/mtoon` into your project's `addons` folder

### Git submodules

```bash
git submodule update --remote addons/vrm
git submodule update --remote addons/mtoon
```

### Coming from a version before 2.7.0

Import your models again, so their colliders fit the body and hair stays on top of the clothes. For each model:

1. Select the `.vrm` file in the **FileSystem** dock
2. Open the **Import** dock
3. Click **Reimport**

## See the colliders

Colliders are the invisible shapes that keep hair, skirts and other spring bones out of the body. To see them in the 3D viewport:

1. Select the model's **VRMInstance** node
2. Open its `settings`
3. Turn on `gizmo_spring_bone` to see the spring bones
4. Turn on `gizmo_show_body_collisions` to see the body colliders
5. Pick the drawing style with `gizmo_display_mode`:

|                    Capsule                    |                      Line Circle                      |
| :-------------------------------------------: | :---------------------------------------------------: |
| ![Capsule](docs/images/gizmo-capsule.png) | ![Line Circle](docs/images/gizmo-line-circle.png) |

## Environment collision

|                      VRM 0.0                       |                      VRM 1.0                       |
| :------------------------------------------------: | :------------------------------------------------: |
| ![VRM 0.0 Collision](docs/images/environment-collision-vrm0.png) | ![VRM 1.0 Collision](docs/images/environment-collision-vrm1.png) |

Spring bones can also collide with Godot's own physics bodies. It is off by default: turn on `environment_collision_enabled` in `VRMSettings`. In these debug images:

- **White wireframe**: Spring bone collision radius
- **Purple wireframe**: VRM character body colliders
- **Yellow line**: Orthogonal surface normal at the hit point
- **Red X**: The exact point of collision with the environment

> [!WARNING]
> **Known Issue:** Spring bones may occasionally pass through these physics bodies (clipping) or bounce on them. I honestly suck at collision algorithms, so if you are a math wizard, PRs to help improve collision stability are very much needed and welcome!

## Nodes

| Icon | Node |
| :---: | --- |
| <img src="addons/vrm/icons/vrm_instance.svg" width="32" height="32"> | **VRM Instance** |
| <img src="addons/vrm/icons/vrm_constraint.svg" width="32" height="32"> | **VRM Constraint** |
| <img src="addons/vrm/icons/vrm_constraint_applier.svg" width="32" height="32"> | **VRM Constraint Applier** |

## Learn more

| Page | What is in it |
|---|---|
| [Spring bones](docs/spring-bones.md) | How hair, skirts and tails move and stay out of the body, and the settings |
| [Import options](docs/import-options.md) | Every option in the Import dock, project defaults and bone names |
| [Work with Blender](docs/blender.md) | Animate a VRM in Blender and use it in Godot |
| [Features](docs/features.md) | What works, what is partly done |

Found a bug or have a question? [Open an issue](https://github.com/AzPepoze/godot-vrm/issues).

## Credits

Originally created by [V-Sekai](https://v-sekai.org/about). This fork and continuation is maintained by [AzPepoze](https://github.com/AzPepoze).

**Original Contributors:**

- [aaronfranke](https://github.com/aaronfranke) and [The Mirror team](https://www.themirror.space/)
- [fire](https://github.com/fire)
- [TokageItLab](https://github.com/TokageItLab)
- [lyuma](https://github.com/lyuma)
- [SaracenOne](https://github.com/SaracenOne)
