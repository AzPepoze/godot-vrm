extends "res://tests/test_base.gd"


func _make_bone(tag: String) -> VRMSpringBone:
    var bone := VRMSpringBone.new()
    bone.comment = tag
    return bone


func _make_vrm(instance_bones: Array[VRMSpringBone]) -> VRMInstance:
    var vrm := VRMInstance.new()
    vrm.name = "VRM"
    vrm.add_child(Skeleton3D.new())
    vrm.spring_bones = instance_bones

    var controller := VRMSpringBoneController.new()
    controller.name = "VRMSpringBoneController"
    controller.spring_bones = [_make_bone("pulled")]
    controller.collider_library = [VRMCollider.new()]
    vrm.add_child(controller)
    return vrm


func _own_tree(node: Node, owner: Node) -> void:
    for child in node.get_children():
        child.owner = owner
        _own_tree(child, owner)


func _pack(parent: Node) -> PackedScene:
    _own_tree(parent, parent)
    var packed := PackedScene.new()
    assert_eq(packed.pack(parent), OK, "Packing the parent should succeed")
    return packed


func _stored_props(state: SceneState, node_name: String) -> Array:
    var names: Array = []
    for i in state.get_node_count():
        if String(state.get_node_name(i)) == node_name:
            for j in state.get_node_property_count(i):
                names.append(String(state.get_node_property_name(i, j)))
    return names


func _usage_of(node: Node, prop_name: String) -> int:
    for prop in node.get_property_list():
        if prop["name"] == prop_name:
            return prop["usage"]
    return 0


func _enter_tree_of(parent: Node) -> void:
    runner.root.add_child(parent)


func _leave_tree_and_free(parent: Node) -> void:
    runner.root.remove_child(parent)
    parent.free()


func test_pulled_arrays_are_live_but_not_stored():
    var parent := Node3D.new()
    parent.name = "Parent"
    var vrm := _make_vrm([])
    parent.add_child(vrm)
    _enter_tree_of(parent)

    assert_eq(vrm.spring_bones.size(), 1, "Pulled spring bones should be live on the instance")
    assert_eq(vrm.collider_library.size(), 1, "Pulled colliders should be live on the instance")
    assert_eq(vrm.spring_bones[0].comment, "pulled", "Live spring bone should be the controller's")

    var stored := _stored_props(_pack(parent).get_state(), "VRM")
    assert_false(stored.has("spring_bones"), "Pulled spring_bones must not be stored")
    assert_false(stored.has("collider_library"), "Pulled collider_library must not be stored")

    var inspector_usage := _usage_of(vrm, "spring_bones")
    assert_true(
        (inspector_usage & PROPERTY_USAGE_EDITOR) != 0, "Pulled spring_bones stays in the Inspector"
    )
    _leave_tree_and_free(parent)
    test_completed = true


func test_user_array_is_stored_and_survives_reinstance():
    var parent := Node3D.new()
    parent.name = "Parent"
    var vrm := _make_vrm([])
    parent.add_child(vrm)
    _enter_tree_of(parent)

    vrm.spring_bones = [_make_bone("user")]
    assert_eq(vrm.spring_bones[0].comment, "user", "User array should be live on the instance")

    var packed := _pack(parent)
    assert_true(
        _stored_props(packed.get_state(), "VRM").has("spring_bones"),
        "User spring_bones must be stored"
    )

    var copy := packed.instantiate()
    var copy_vrm: VRMInstance = copy.get_node("VRM")
    assert_eq(copy_vrm.spring_bones.size(), 1, "User spring_bones should survive re-instancing")
    assert_eq(copy_vrm.spring_bones[0].comment, "user", "Re-instanced array should be the user's")
    copy.free()
    _leave_tree_and_free(parent)
    test_completed = true


func test_array_set_before_controller_arrives_stays_stored():
    var parent := Node3D.new()
    parent.name = "Parent"
    var vrm := _make_vrm([_make_bone("own")])
    parent.add_child(vrm)
    _enter_tree_of(parent)

    assert_eq(vrm.spring_bones[0].comment, "own", "Own array should win over the controller's")
    var stored := _stored_props(_pack(parent).get_state(), "VRM")
    assert_true(
        stored.has("spring_bones"),
        "Array already on the instance before the controller arrives must be stored"
    )
    _leave_tree_and_free(parent)
    test_completed = true
