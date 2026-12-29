#include "spring_bone_forces.h"

#include "spring_bone_util.h"

namespace godot {
namespace SpringBoneForces {
JointForces compute_joint_forces(const SpringBoneTypes::Chain &chain,
                                 size_t joint_index,
                                 const SpringBoneTypes::Joint &joint,
                                 const ForceContext &context) {
  JointForces forces;
  forces.stiffness =
      context.stiffness_multiplier * chain.stiffness_scale * context.delta *
      SpringBoneUtil::joint_param(chain.stiffness_force, joint_index);
  forces.drag = context.drag_multiplier * chain.drag_force_scale *
                SpringBoneUtil::joint_param(chain.drag_force, joint_index);

  const float gravity_power =
      SpringBoneUtil::joint_param(chain.gravity_power, joint_index);
  const Vector3 gravity_dir = SpringBoneUtil::joint_param_vec(
      chain.gravity_dir, joint_index, chain.gravity_dir_default);
  forces.radius = context.hit_radius_multiplier * chain.hit_radius_scale *
                  SpringBoneUtil::joint_param(chain.hit_radius, joint_index);

  const float gravity = gravity_power * context.gravity_multiplier *
                        context.delta * chain.gravity_scale;
  forces.external = context.gravity_to_center.xform(gravity_dir * gravity) +
                    (context.add_force * context.delta);

  if (context.wind_axes.active) {
    const Vector3 wind_force = SpringBoneWind::compute_wind_force(
        context.wind, context.wind_axes, joint.current_tail, context.wind_time,
        joint.bone_idx + (int)joint_index * 100);
    forces.external += wind_force * context.delta;
  }

  return forces;
}
} // namespace SpringBoneForces
} // namespace godot
