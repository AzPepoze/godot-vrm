extends "res://tests/test_base.gd"

const collider_fitter = preload("res://addons/vrm/importer/common/vrm_collider_fitter.gd")
const collider_group_class = preload("res://addons/vrm/runtime/vrm_collider_group.gd")
const collider_class = preload("res://addons/vrm/runtime/vrm_collider.gd")
const spring_bone_class = preload("res://addons/vrm/runtime/vrm_spring_bone.gd")
const spring_adapter_class = preload("res://addons/vrm/runtime/vrm_spring_bone_adapter.gd")

const TUBE_LENGTH := 0.5
const TUBE_RINGS := 11
const TUBE_SIDES := 16
const AUTHOR_RADIUS := 0.04
const SPHERE_SPACING := 0.065
const SPHERE_COUNT := 8
const TOLERANCE := 0.002
const ARM_OFFSET := Vector3(0.1, 0.0, 0.0)


func test_fit_joins_spheres_into_gap_free_capsules():
    var scene := _build_scene(0.06, 0.0)
    var group := _author_group()
    collider_fitter.fit(_groups(group), [], scene.skeleton, scene.root)
    var fitted: Array = group.fitted_colliders
    assert_eq(fitted.size(), SPHERE_COUNT - 1, "n spheres give n-1 capsules")
    for i in range(fitted.size()):
        assert_true(fitted[i].is_capsule, "joined shape is a capsule")
        assert_true(absf(fitted[i].radius - 0.06) <= TOLERANCE, "radius follows the tube")
        if i > 0:
            assert_true(fitted[i].offset.distance_to(fitted[i - 1].tail) < 0.0001, "no gap")
    _free_scene(scene.root)
    test_completed = true


func test_fitted_radius_is_capped_at_max_growth():
    var scene := _build_scene(0.2, 0.0)
    var group := _author_group()
    collider_fitter.fit(_groups(group), [], scene.skeleton, scene.root)
    for col in group.fitted_colliders:
        assert_true(absf(col.radius - (AUTHOR_RADIUS + 0.04)) < 0.0001, "radius capped at 0.08")
    _free_scene(scene.root)
    test_completed = true


func test_fitted_radius_never_shrinks_below_author():
    var scene := _build_scene(0.02, 0.0)
    var group := _author_group()
    collider_fitter.fit(_groups(group), [], scene.skeleton, scene.root)
    for col in group.fitted_colliders:
        assert_true(absf(col.radius - AUTHOR_RADIUS) < 0.0001, "radius stays at author 0.04")
    _free_scene(scene.root)
    test_completed = true


func test_vertices_weighted_to_hair_joint_do_not_change_result():
    var scene := _build_scene(0.06, 0.3)
    var group := _author_group()
    var hair_spring := spring_bone_class.new()
    hair_spring.joint_nodes = PackedStringArray(["HairJoint"])
    var springs: Array = [hair_spring]
    collider_fitter.fit(_groups(group), springs, scene.skeleton, scene.root)
    assert_eq(group.fitted_colliders.size(), SPHERE_COUNT - 1, "hair does not add shapes")
    for col in group.fitted_colliders:
        assert_true(absf(col.radius - 0.06) <= TOLERANCE, "hair vertices are not counted")
    _free_scene(scene.root)
    test_completed = true


func test_bigger_ball_keeps_its_size_and_does_not_grow_the_others():
    var scene := _build_scene(0.02, 0.0)
    var group := _author_group()
    group.colliders[0].radius = 0.07
    collider_fitter.fit(_groups(group), [], scene.skeleton, scene.root)
    var spheres: Array = group.fitted_colliders.filter(func(col): return not col.is_capsule)
    assert_eq(spheres.size(), 1, "the bigger ball stays a ball")
    assert_true(absf(spheres[0].radius - 0.07) < 0.0001, "with its own radius")
    for col in group.fitted_colliders:
        if col.is_capsule:
            assert_true(absf(col.radius - AUTHOR_RADIUS) < 0.0001, "capsules take the smaller one")
    _free_scene(scene.root)
    test_completed = true


func test_collider_on_a_plain_node_is_kept():
    var scene := _build_scene(0.06, 0.0)
    var group := _author_group()
    var on_node := collider_class.new()
    on_node.node_path = NodePath("../Prop")
    on_node.radius = 0.1
    group.colliders.append(on_node)
    collider_fitter.fit(_groups(group), [], scene.skeleton, scene.root)
    var kept: Array = group.fitted_colliders.filter(func(col): return col.bone.is_empty())
    assert_eq(kept.size(), 1, "the collider without a bone is still there")
    assert_eq(kept[0].node_path, on_node.node_path, "on the same node")
    _free_scene(scene.root)
    test_completed = true


func test_shoulder_is_bridged_when_arm_and_chest_are_used_together():
    var scene := _build_scene(0.06, 0.0)
    var arm_group := _author_group()
    var chest_group := collider_group_class.new()
    var chest := collider_class.new()
    chest.bone = "UpperChest"
    chest.radius = 0.09
    chest_group.colliders.append(chest)
    var hair := spring_bone_class.new()
    hair.joint_nodes = PackedStringArray(["HairJoint"])
    var hair_groups: Array[VRMColliderGroup] = [arm_group, chest_group]
    hair.collider_groups = hair_groups
    collider_fitter.fit(hair_groups, [hair], scene.skeleton, scene.root)
    var bridges: Array = arm_group.fitted_colliders.filter(_is_on_left_shoulder)
    assert_eq(bridges.size(), 1, "one shape on the shoulder")
    assert_true(bridges[0].is_capsule, "it is a capsule")
    assert_true(bridges[0].tail.distance_to(ARM_OFFSET) < 0.0001, "it ends at the upper arm")
    assert_true(chest_group.fitted_colliders.filter(_is_on_left_shoulder).is_empty(), "once")

    var arm_only: Array[VRMColliderGroup] = [arm_group]
    hair.collider_groups = arm_only
    collider_fitter.fit(hair_groups, [hair], scene.skeleton, scene.root)
    assert_true(
        arm_group.fitted_colliders.filter(_is_on_left_shoulder).is_empty(),
        "no bridge when nothing uses both"
    )
    _free_scene(scene.root)
    test_completed = true


func test_author_colliders_are_not_modified():
    var scene := _build_scene(0.06, 0.0)
    var group := _author_group()
    var authors: Array = group.colliders.duplicate()
    collider_fitter.fit(_groups(group), [], scene.skeleton, scene.root)
    assert_eq(group.colliders.size(), SPHERE_COUNT, "author count unchanged")
    for i in range(authors.size()):
        assert_true(group.colliders[i] == authors[i], "same author instance")
        assert_true(absf(group.colliders[i].radius - AUTHOR_RADIUS) < 0.0001, "author radius kept")
    _free_scene(scene.root)
    test_completed = true


func test_no_skeleton_leaves_fitted_colliders_empty():
    var scene := _build_scene(0.06, 0.0)
    var group := _author_group()
    collider_fitter.fit(_groups(group), [], null, scene.root)
    assert_true(group.fitted_colliders.is_empty(), "no skeleton, nothing fitted")
    _free_scene(scene.root)
    test_completed = true


func test_adapter_picks_author_colliders_when_fitting_is_off():
    var group := collider_group_class.new()
    var author := collider_class.new()
    group.colliders.append(author)
    var fitted := collider_class.new()
    group.fitted_colliders.append(fitted)

    var picked_off: Array = spring_adapter_class.pick_colliders(group, false)
    assert_true(picked_off[0] == author, "option off uses author colliders")

    var picked_on: Array = spring_adapter_class.pick_colliders(group, true)
    assert_true(picked_on[0] == fitted, "option on uses fitted colliders")

    group.fitted_colliders.clear()
    var picked_empty: Array = spring_adapter_class.pick_colliders(group, true)
    assert_true(picked_empty[0] == author, "no fitted colliders falls back to author")
    test_completed = true


# ============================
# Helpers
# ============================
func _is_on_left_shoulder(col) -> bool:
    return col.bone == "LeftShoulder"


func _groups(group) -> Array[VRMColliderGroup]:
    var result: Array[VRMColliderGroup] = [group]
    return result


func _author_group() -> VRMColliderGroup:
    var group = collider_group_class.new()
    for i in range(SPHERE_COUNT):
        var col = collider_class.new()
        col.bone = "LeftUpperArm"
        col.resource_name = "LeftUpperArm"
        col.offset = Vector3(0.0, i * SPHERE_SPACING, 0.0)
        col.tail = col.offset
        col.radius = AUTHOR_RADIUS
        group.colliders.append(col)
    return group


# Skeleton with a body tube skinned to LeftUpperArm, optionally with a tube skinned to HairJoint.
func _build_scene(tube_radius: float, hair_radius: float) -> Dictionary:
    var root := Node3D.new()
    var skel := Skeleton3D.new()
    skel.name = "Skeleton3D"
    root.add_child(skel)
    var hips := skel.add_bone("Hips")
    var chest := skel.add_bone("UpperChest")
    skel.set_bone_parent(chest, hips)
    var shoulder := skel.add_bone("LeftShoulder")
    skel.set_bone_parent(shoulder, chest)
    skel.add_bone("LeftUpperArm")
    skel.set_bone_parent(skel.find_bone("LeftUpperArm"), shoulder)
    skel.set_bone_rest(skel.find_bone("LeftUpperArm"), Transform3D(Basis(), ARM_OFFSET))
    skel.add_bone("HairJoint")
    skel.set_bone_parent(skel.find_bone("HairJoint"), hips)

    var skin := Skin.new()
    skin.add_named_bind("LeftUpperArm", Transform3D.IDENTITY)
    skin.add_named_bind("HairJoint", Transform3D.IDENTITY)

    var verts := PackedVector3Array()
    var bones := PackedInt32Array()
    var weights := PackedFloat32Array()
    _add_tube(verts, bones, weights, tube_radius, 0)
    if hair_radius > 0.0:
        _add_tube(verts, bones, weights, hair_radius, 1)

    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_BONES] = bones
    arrays[Mesh.ARRAY_WEIGHTS] = weights
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)

    var body := MeshInstance3D.new()
    body.name = "Body"
    body.mesh = mesh
    body.skin = skin
    body.skeleton = NodePath("../Skeleton3D")
    root.add_child(body)

    runner.root.add_child(root)
    return {"root": root, "skeleton": skel}


func _add_tube(
    verts: PackedVector3Array,
    bones: PackedInt32Array,
    weights: PackedFloat32Array,
    radius: float,
    bind_idx: int
) -> void:
    for ring in range(TUBE_RINGS):
        var y := TUBE_LENGTH * ring / (TUBE_RINGS - 1)
        for side in range(TUBE_SIDES):
            var angle := TAU * side / TUBE_SIDES
            verts.append(Vector3(cos(angle) * radius, y, sin(angle) * radius))
            bones.append_array([bind_idx, 0, 0, 0])
            weights.append_array([1.0, 0.0, 0.0, 0.0])


func _free_scene(root: Node) -> void:
    runner.root.remove_child(root)
    root.free()
