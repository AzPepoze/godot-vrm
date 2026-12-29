extends "res://tests/test_base.gd"

const VRM_SPRING_BONE = preload("res://addons/vrm/runtime/vrm_spring_bone.gd")
const VRM_COLLIDER_GROUP = preload("res://addons/vrm/runtime/vrm_collider_group.gd")
const VRM_COLLIDER = preload("res://addons/vrm/runtime/vrm_collider.gd")
const BALL_RADIUS := 0.05


func _run_collision_case(skeleton_origin: Vector3) -> float:
    if not ClassDB.class_exists("VRMSpringBoneSimulation"):
        print("[SKIP] VRMSpringBoneSimulation not found")
        return 0.0

    var skel = Skeleton3D.new()
    skel.name = "Skeleton"
    skel.position = skeleton_origin
    skel.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
    skel.add_bone("Root")
    skel.add_bone("Joint")
    skel.set_bone_parent(1, 0)
    skel.set_bone_rest(1, Transform3D(Basis.IDENTITY, Vector3(0, -0.1, 0)))
    skel.reset_bone_poses()

    runner.root.add_child(skel)

    var simulation = ClassDB.instantiate("VRMSpringBoneSimulation")
    simulation.name = "VRMSpringBoneSimulation"
    skel.add_child(simulation)

    var collider = VRM_COLLIDER.new()
    collider.bone = "Root"
    collider.offset = Vector3(0.1, -0.15, 0)
    collider.radius = 0.2

    var group = VRM_COLLIDER_GROUP.new()
    group.colliders.append(collider)

    var sb = VRM_SPRING_BONE.new()
    sb.joint_nodes = ["Joint", ""]
    sb.collider_groups.append(group)
    sb.stiffness_scale = 1.0
    sb.hit_radius_scale = 1.0

    simulation.setup([sb], [group])
    simulation.active = true

    for i in range(10):
        simulation.step_simulation()
        await runner.process_frame

    var joint_rot = skel.get_bone_global_pose(1).basis.get_rotation_quaternion()
    var angle = joint_rot.get_angle()
    skel.queue_free()
    return angle


func test_vrm_spring_collision_interaction():
    var angle := await _run_collision_case(Vector3.ZERO)
    print("[COLLISION TEST] origin angle: ", angle)
    assert_gt(angle, 0.1, "Bone should rotate significantly due to collision")
    test_completed = true


func test_vrm_spring_collision_with_translated_skeleton():
    var angle := await _run_collision_case(Vector3(3.0, 1.0, -2.0))
    print("[COLLISION TEST] translated skeleton angle: ", angle)
    assert_gt(
        angle,
        0.1,
        "Bone collider collision should work when the skeleton is not at the world origin"
    )
    test_completed = true


# A bone along +X rests across a ball that sits between its two ends.
func _distance_from_ball(whole_bone_collision: bool) -> float:
    const BALL_CENTER := Vector3(0.15, -0.03, 0.0)
    var skel := Skeleton3D.new()
    skel.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
    for bone_name in ["Root", "Joint", "Tip"]:
        skel.add_bone(bone_name)
    skel.set_bone_parent(1, 0)
    skel.set_bone_parent(2, 1)
    skel.set_bone_rest(2, Transform3D(Basis.IDENTITY, Vector3(0.3, 0.0, 0.0)))
    skel.reset_bone_poses()
    runner.root.add_child(skel)

    var simulation = ClassDB.instantiate("VRMSpringBoneSimulation")
    skel.add_child(simulation)
    simulation.whole_bone_collision = whole_bone_collision

    var collider := VRM_COLLIDER.new()
    collider.bone = "Root"
    collider.offset = BALL_CENTER
    collider.radius = BALL_RADIUS
    var group := VRM_COLLIDER_GROUP.new()
    group.colliders.append(collider)
    var spring_bone := VRM_SPRING_BONE.new()
    spring_bone.joint_nodes = ["Joint", "Tip"]
    spring_bone.collider_groups.append(group)
    spring_bone.hit_radius_scale = 0.0
    spring_bone.gravity_scale = 0.0

    simulation.setup([spring_bone], [group])
    simulation.active = true
    for i in range(30):
        simulation.step_simulation()
        await runner.process_frame

    var start := skel.get_bone_global_pose(1).origin
    var end := skel.get_bone_global_pose(2).origin
    var distance := Geometry3D.get_closest_point_to_segment(BALL_CENTER, start, end).distance_to(
        BALL_CENTER
    )
    skel.queue_free()
    return distance


func test_whole_bone_stays_out_of_a_collider():
    if not ClassDB.class_exists("VRMSpringBoneSimulation"):
        print("[SKIP] VRMSpringBoneSimulation not found")
        test_completed = true
        return
    var with_check := await _distance_from_ball(true)
    var without_check := await _distance_from_ball(false)
    assert_gt(with_check, BALL_RADIUS - 0.001, "No part of the bone is inside the ball")
    assert_lt(without_check, BALL_RADIUS - 0.005, "The tail check alone misses the middle")
    test_completed = true
