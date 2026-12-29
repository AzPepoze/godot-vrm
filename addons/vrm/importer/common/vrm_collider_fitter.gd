@tool
extends RefCounted

const vrm_collider = preload("../../runtime/vrm_collider.gd")

const RADIUS_PERCENTILE := 0.9
# A body part is rarely round. The radius is the middle one of these directions around the bone, so
# a wide chest doesn't push hair away from a flat back.
const DIRECTION_COUNT := 8
const MAX_GROWTH := 0.04
const MIN_BONE_VERTICES := 12
const JOIN_DISTANCE_RATIO := 2.0
const MIN_AXIS_LENGTH := 0.001
const HEAD_BONE_NAMES := ["Head", "Neck", "LeftEye", "RightEye"]
const CHEST_BONE_NAMES := ["UpperChest", "Chest"]
const SIDES := ["Left", "Right"]
# A shoulder is thinner than the sleeve, so its shape stays between these shares of the arm's radius.
const BRIDGE_MIN_ARM_RATIO := 0.5
const BRIDGE_MAX_ARM_RATIO := 1.0


# Shapes are dictionaries: start, end (equal for a sphere), radius, is_capsule and
# template (the author's VRMCollider).
static func fit(
    collider_groups: Array[VRMColliderGroup], spring_bones: Array, skeleton: Skeleton3D, root: Node
) -> void:
    for cg in collider_groups:
        if cg != null:
            cg.fitted_colliders = []
    if skeleton == null:
        return

    var vertices_by_bone := _collect_vertices_by_bone(root, skeleton)
    if vertices_by_bone.is_empty():
        return
    _remove_spring_bone_vertices(vertices_by_bone, spring_bones, skeleton)

    var bone_map := _find_bone_map(skeleton)
    for cg in collider_groups:
        if cg != null:
            cg.fitted_colliders = _fit_group(cg, skeleton, vertices_by_bone, bone_map)
    for side in SIDES:
        _bridge_shoulder(side, collider_groups, spring_bones, skeleton, vertices_by_bone, bone_map)


# ============================
# Vertices
# ============================
static func _collect_vertices_by_bone(root: Node, skeleton: Skeleton3D) -> Dictionary:
    var vertices_by_bone := {}
    var mesh_nodes: Array[Node] = []
    mesh_nodes.append_array(root.find_children("*", "ImporterMeshInstance3D", true, false))
    mesh_nodes.append_array(root.find_children("*", "MeshInstance3D", true, false))
    for mesh_node in mesh_nodes:
        var skin_info := _skin_info(mesh_node, skeleton)
        var mesh: Resource = mesh_node.mesh
        if skin_info.is_empty() or mesh == null:
            continue
        for surface_idx in range(mesh.get_surface_count()):
            _add_surface_vertices(vertices_by_bone, _surface_arrays(mesh, surface_idx), skin_info)
    return vertices_by_bone


# Empty when the mesh is not skinned to the skeleton.
static func _skin_info(mesh_node: Node, skeleton: Skeleton3D) -> Dictionary:
    var skin: Skin = mesh_node.get("skin") as Skin
    if skin == null:
        return {}
    var skeleton_path: NodePath = _skeleton_path(mesh_node)
    if mesh_node.get_node_or_null(skeleton_path) != skeleton:
        return {}
    var bind_bones: Array[int] = []
    for bind_idx in range(skin.get_bind_count()):
        bind_bones.append(_bind_skeleton_bone(skin, bind_idx, skeleton))
    return {"skin": skin, "bind_bones": bind_bones}


static func _skeleton_path(mesh_node: Node) -> NodePath:
    if mesh_node is ImporterMeshInstance3D:
        return mesh_node.skeleton_path
    return mesh_node.skeleton


static func _bind_skeleton_bone(skin: Skin, bind_idx: int, skeleton: Skeleton3D) -> int:
    var bind_name := skin.get_bind_name(bind_idx)
    if bind_name.is_empty():
        return skin.get_bind_bone(bind_idx)
    return skeleton.find_bone(bind_name)


static func _surface_arrays(mesh: Resource, surface_idx: int) -> Array:
    if mesh is ImporterMesh:
        return mesh.get_surface_arrays(surface_idx)
    return mesh.surface_get_arrays(surface_idx)


static func _add_surface_vertices(
    vertices_by_bone: Dictionary, arrays: Array, skin_info: Dictionary
) -> void:
    if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null or arrays[Mesh.ARRAY_BONES] == null:
        return
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
    var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
    if vertices.is_empty() or weights.size() != bones.size():
        return
    var per_vertex := int(float(bones.size()) / vertices.size())
    var skin: Skin = skin_info["skin"]
    var bind_bones: Array[int] = skin_info["bind_bones"]
    for vertex_idx in range(vertices.size()):
        var bind_idx := _strongest_bind(bones, weights, vertex_idx * per_vertex, per_vertex)
        if bind_idx == -1:
            continue
        var bone_idx: int = bind_bones[bind_idx]
        if bone_idx < 0:
            continue
        var local_vertex := skin.get_bind_pose(bind_idx) * vertices[vertex_idx]
        var bone_vertices: PackedVector3Array = vertices_by_bone.get(bone_idx, PackedVector3Array())
        bone_vertices.append(local_vertex)
        vertices_by_bone[bone_idx] = bone_vertices


static func _strongest_bind(
    bones: PackedInt32Array, weights: PackedFloat32Array, start: int, count: int
) -> int:
    var best_bind := -1
    var best_weight := 0.0
    for k in range(start, start + count):
        if weights[k] > best_weight:
            best_weight = weights[k]
            best_bind = bones[k]
    return best_bind


static func _remove_spring_bone_vertices(
    vertices_by_bone: Dictionary, spring_bones: Array, skeleton: Skeleton3D
) -> void:
    for sb in spring_bones:
        if sb == null:
            continue
        for joint_name in sb.joint_nodes:
            var joint_idx := skeleton.find_bone(joint_name)
            if joint_idx != -1:
                _erase_bone_and_descendants(vertices_by_bone, skeleton, joint_idx)


static func _erase_bone_and_descendants(
    vertices_by_bone: Dictionary, skeleton: Skeleton3D, bone_idx: int
) -> void:
    vertices_by_bone.erase(bone_idx)
    for child_idx in skeleton.get_bone_children(bone_idx):
        _erase_bone_and_descendants(vertices_by_bone, skeleton, child_idx)


# ============================
# Bone map and names
# ============================
static func _find_bone_map(skeleton: Skeleton3D) -> BoneMap:
    if skeleton.has_meta("vrm_humanoid_bone_mapping"):
        return skeleton.get_meta("vrm_humanoid_bone_mapping")
    var node := skeleton.get_parent()
    while node != null:
        var vrm_meta = node.get("vrm_meta")
        if vrm_meta != null and vrm_meta.get("humanoid_bone_mapping") is BoneMap:
            return vrm_meta.humanoid_bone_mapping
        node = node.get_parent()
    return null


static func _humanoid_name(bone_name: String, bone_map: BoneMap) -> String:
    if bone_map == null:
        return bone_name
    var profile_name := bone_map.find_profile_bone_name(StringName(bone_name))
    if profile_name == &"":
        return bone_name
    return String(profile_name)


static func _skeleton_bone(humanoid_name: String, skeleton: Skeleton3D, bone_map: BoneMap) -> int:
    var bone := skeleton.find_bone(humanoid_name)
    if bone != -1 or bone_map == null:
        return bone
    return skeleton.find_bone(bone_map.get_skeleton_bone_name(StringName(humanoid_name)))


# ============================
# Group fitting
# ============================
static func _fit_group(
    group: VRMColliderGroup, skeleton: Skeleton3D, vertices_by_bone: Dictionary, bone_map: BoneMap
) -> Array[VRMCollider]:
    var result: Array[VRMCollider] = []
    for bone_name in _bone_names(group):
        var bone_idx := skeleton.find_bone(bone_name)
        var author := _colliders_of_bone(group, bone_name)
        # A shape on a plain node has no mesh to fit, so it is only copied.
        if bone_idx == -1:
            for col in author:
                result.append(_make_collider(_shape_from_author(col), col))
            continue
        var vertices: PackedVector3Array = vertices_by_bone.get(bone_idx, PackedVector3Array())
        var no_growth := HEAD_BONE_NAMES.has(_humanoid_name(bone_name, bone_map))
        for shape in _fit_bone_shapes(author, vertices, no_growth):
            result.append(_make_collider(shape, shape["template"]))
    return result


static func _bone_names(group: VRMColliderGroup) -> Array[String]:
    var names: Array[String] = []
    for col in group.colliders:
        if col != null and not names.has(col.bone):
            names.append(col.bone)
    return names


static func _colliders_of_bone(group: VRMColliderGroup, bone_name: String) -> Array:
    var result: Array = []
    for col in group.colliders:
        if col != null and col.bone == bone_name:
            result.append(col)
    return result


static func _fit_bone_shapes(author: Array, vertices: PackedVector3Array, no_growth: bool) -> Array:
    var shapes := _join_shapes(author)
    var samples := _radius_samples(shapes, vertices)
    for i in range(shapes.size()):
        var shape: Dictionary = shapes[i]
        shape["radius"] = _fitted_radius(shape, samples[i], no_growth)
    return shapes.filter(func(shape): return not _is_inside_capsule(shape, shapes))


static func _is_inside_capsule(shape: Dictionary, shapes: Array) -> bool:
    if shape["is_capsule"]:
        return false
    return shapes.any(
        func(other):
            return (
                other["is_capsule"]
                and _axis_distance(other, shape["start"]) + shape["radius"] <= other["radius"]
            )
    )


# ============================
# Joining
# ============================
static func _join_shapes(author: Array) -> Array:
    var shapes: Array = []
    var spheres: Array = []
    for col in author:
        if col.is_capsule:
            shapes.append(_shape_from_author(col))
        else:
            spheres.append(_shape_from_author(col))
    if spheres.is_empty():
        return shapes

    var axis := _main_axis(spheres)
    spheres.sort_custom(func(a, b): return axis.dot(a["start"]) < axis.dot(b["start"]))
    var run: Array = [spheres[0]]
    for i in range(1, spheres.size()):
        if _is_joined(run[-1], spheres[i]):
            run.append(spheres[i])
        else:
            shapes.append_array(_shapes_of_run(run))
            run = [spheres[i]]
    shapes.append_array(_shapes_of_run(run))
    return shapes


# A capsule has one radius, so it takes the smaller ball's and a bigger ball stays as it is.
static func _shapes_of_run(run: Array) -> Array:
    if run.size() == 1:
        return [run[0]]
    var shapes: Array = []
    for i in range(run.size() - 1):
        shapes.append(_capsule(run[i], run[i + 1]))
    for i in range(run.size()):
        var before: float = shapes[i - 1]["radius"] if i > 0 else 0.0
        var after: float = shapes[i]["radius"] if i < run.size() - 1 else 0.0
        if run[i]["radius"] > maxf(before, after):
            shapes.append(run[i])
    return shapes


static func _capsule(first: Dictionary, second: Dictionary) -> Dictionary:
    return {
        "start": first["start"],
        "end": second["start"],
        "radius": minf(first["radius"], second["radius"]),
        "is_capsule": true,
        "template": first["template"],
    }


static func _is_joined(first: Dictionary, second: Dictionary) -> bool:
    var radius_sum: float = first["radius"] + second["radius"]
    var threshold := JOIN_DISTANCE_RATIO * radius_sum / 2.0 + radius_sum / 2.0
    return first["start"].distance_to(second["start"]) <= threshold


static func _main_axis(spheres: Array) -> Vector3:
    var low := Vector3(INF, INF, INF)
    var high := Vector3(-INF, -INF, -INF)
    for sphere in spheres:
        low = low.min(sphere["start"])
        high = high.max(sphere["start"])
    var extent := high - low
    if extent.x >= extent.y and extent.x >= extent.z:
        return Vector3.RIGHT
    if extent.y >= extent.z:
        return Vector3.UP
    return Vector3.BACK


# ============================
# Shoulder
# ============================
# Models rarely have a shape on the shoulder, so hair falls between the chest and the upper arm.
static func _bridge_shoulder(
    side: String,
    collider_groups: Array[VRMColliderGroup],
    spring_bones: Array,
    skeleton: Skeleton3D,
    vertices_by_bone: Dictionary,
    bone_map: BoneMap
) -> void:
    var shoulder := _skeleton_bone(side + "Shoulder", skeleton, bone_map)
    var arm := _skeleton_bone(side + "UpperArm", skeleton, bone_map)
    if shoulder == -1 or arm == -1:
        return
    var arm_name := skeleton.get_bone_name(arm)
    var shoulder_name := skeleton.get_bone_name(shoulder)
    if _has_shape_on(collider_groups, [shoulder_name]):
        return
    if not _is_arm_used_with_chest(arm_name, spring_bones, skeleton, bone_map):
        return

    var shoulder_rest := skeleton.get_bone_global_rest(shoulder)
    var end := shoulder_rest.affine_inverse() * skeleton.get_bone_global_rest(arm).origin
    for group in collider_groups:
        if group == null or not _has_shape_on([group], [arm_name]):
            continue
        var template: VRMCollider = _colliders_of_bone(group, arm_name)[0]
        var shape := {
            "start": Vector3.ZERO,
            "end": end,
            "radius": template.radius * BRIDGE_MIN_ARM_RATIO,
            "is_capsule": true,
        }
        var vertices: PackedVector3Array = vertices_by_bone.get(shoulder, PackedVector3Array())
        var samples: PackedVector3Array = _radius_samples([shape], vertices)[0]
        if samples.size() >= MIN_BONE_VERTICES:
            shape["radius"] = clampf(
                _mesh_radius(shape, samples),
                shape["radius"],
                _largest_radius(group.fitted_colliders, arm_name) * BRIDGE_MAX_ARM_RATIO
            )
        var bridge := _make_collider(shape, template)
        bridge.bone = shoulder_name
        bridge.resource_name = shoulder_name
        group.fitted_colliders.append(bridge)


static func _is_arm_used_with_chest(
    arm_name: String, spring_bones: Array, skeleton: Skeleton3D, bone_map: BoneMap
) -> bool:
    var chest_names: Array = []
    for chest_name in CHEST_BONE_NAMES:
        var chest := _skeleton_bone(chest_name, skeleton, bone_map)
        if chest != -1:
            chest_names.append(skeleton.get_bone_name(chest))
    for sb in spring_bones:
        if sb == null:
            continue
        var groups: Array = sb.collider_groups
        if _has_shape_on(groups, [arm_name]) and _has_shape_on(groups, chest_names):
            return true
    return false


static func _has_shape_on(groups: Array, bone_names: Array) -> bool:
    for group in groups:
        if group == null:
            continue
        for col in group.colliders:
            if col != null and bone_names.has(col.bone):
                return true
    return false


static func _largest_radius(colliders: Array[VRMCollider], bone_name: String) -> float:
    var largest := 0.0
    for col in colliders:
        if col.bone == bone_name:
            largest = maxf(largest, col.radius)
    return largest


# ============================
# Radius
# ============================
# Per shape: offsets from its axis to the vertices it owns. A capsule owns those beside its segment, a sphere
# those for which it is the nearest shape of the bone.
static func _radius_samples(shapes: Array, vertices: PackedVector3Array) -> Array:
    var samples: Array = []
    for shape in shapes:
        samples.append(PackedVector3Array())
    for vertex in vertices:
        var nearest_idx := -1
        var nearest_dist := INF
        for i in range(shapes.size()):
            var dist := _axis_distance(shapes[i], vertex)
            if dist < nearest_dist:
                nearest_dist = dist
                nearest_idx = i
        for i in range(shapes.size()):
            if shapes[i]["is_capsule"] and _foot_on_segment(shapes[i], vertex):
                _append_sample(samples, i, _axis_offset(shapes[i], vertex))
        if nearest_idx != -1 and not shapes[nearest_idx]["is_capsule"]:
            _append_sample(samples, nearest_idx, _axis_offset(shapes[nearest_idx], vertex))
    return samples


static func _append_sample(samples: Array, shape_idx: int, offset: Vector3) -> void:
    var shape_samples: PackedVector3Array = samples[shape_idx]
    shape_samples.append(offset)
    samples[shape_idx] = shape_samples


static func _axis_distance(shape: Dictionary, point: Vector3) -> float:
    return _axis_offset(shape, point).length()


static func _axis_offset(shape: Dictionary, point: Vector3) -> Vector3:
    var segment: Vector3 = shape["end"] - shape["start"]
    var t := _segment_t(shape, point)
    return point - (shape["start"] + segment * clampf(t, 0.0, 1.0))


static func _foot_on_segment(shape: Dictionary, point: Vector3) -> bool:
    var t := _segment_t(shape, point)
    return t >= 0.0 and t <= 1.0


static func _segment_t(shape: Dictionary, point: Vector3) -> float:
    var segment: Vector3 = shape["end"] - shape["start"]
    var length_sq := segment.length_squared()
    if length_sq < MIN_AXIS_LENGTH * MIN_AXIS_LENGTH:
        return 0.0
    return (point - shape["start"]).dot(segment) / length_sq


static func _fitted_radius(
    shape: Dictionary, samples: PackedVector3Array, no_growth: bool
) -> float:
    var author_radius: float = shape["radius"]
    if no_growth or samples.size() < MIN_BONE_VERTICES:
        return author_radius
    var fitted := _mesh_radius(shape, samples)
    return clampf(fitted, author_radius, author_radius + MAX_GROWTH)


static func _mesh_radius(shape: Dictionary, samples: PackedVector3Array) -> float:
    var axis: Vector3 = shape["end"] - shape["start"]
    axis = Vector3.UP if axis.length() < MIN_AXIS_LENGTH else axis.normalized()
    var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.BACK).normalized()
    var other_side := axis.cross(side)

    var distances: Array[PackedFloat32Array] = []
    for i in range(DIRECTION_COUNT):
        distances.append(PackedFloat32Array())
    for offset in samples:
        var angle := atan2(offset.dot(other_side), offset.dot(side))
        var direction := posmod(roundi(angle / TAU * DIRECTION_COUNT), DIRECTION_COUNT)
        distances[direction].append(offset.length())

    var radii := PackedFloat32Array()
    for in_direction in distances:
        if not in_direction.is_empty():
            radii.append(_percentile(in_direction, RADIUS_PERCENTILE))
    return _percentile(radii, 0.5)


static func _percentile(samples: PackedFloat32Array, percentile: float) -> float:
    var sorted := samples.duplicate()
    sorted.sort()
    var index := int(floor(percentile * (sorted.size() - 1)))
    return sorted[index]


# ============================
# Output
# ============================
static func _shape_from_author(col: VRMCollider) -> Dictionary:
    var start := col.offset
    var end := col.tail if col.is_capsule else col.offset
    return {
        "start": start,
        "end": end,
        "radius": col.radius,
        "is_capsule": col.is_capsule,
        "template": col
    }


static func _make_collider(shape: Dictionary, template: VRMCollider) -> VRMCollider:
    var col: VRMCollider = vrm_collider.new()
    col.node_path = template.node_path
    col.bone = template.bone
    col.resource_name = template.resource_name
    col.gizmo_color = template.gizmo_color
    col.is_capsule = shape["is_capsule"]
    col.offset = shape["start"]
    col.tail = shape["end"] if shape["is_capsule"] else shape["start"]
    col.radius = shape["radius"]
    return col
