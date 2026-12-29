#include "spring_bone_collision.h"

#include "spring_bone_constants.h"

#include <godot_cpp/core/math.hpp>

#include <limits>

namespace godot {

namespace SpringBoneCollision {

static constexpr float MIN_LENGTH_SQUARED = 1e-10f;

struct ClosestPoints {
  // Share of the bone's length, 0 at its origin and 1 at its tail.
  float bone_share = 0.0f;
  Vector3 bone_point;
  Vector3 collider_point;
};

// Closest points between two segments (Ericson, Real-Time Collision Detection,
// 5.1.9).
static ClosestPoints closest_points(const Vector3 &origin, const Vector3 &tail,
                                    const Vector3 &head,
                                    const Vector3 &capsule_tail) {
  const Vector3 bone = tail - origin;
  const Vector3 capsule = capsule_tail - head;
  const Vector3 between = origin - head;
  const float bone_sq = MAX(bone.length_squared(), MIN_LENGTH_SQUARED);
  const float capsule_sq = capsule.length_squared();
  const float bone_dot = bone.dot(between);

  float bone_share = 0.0f;
  float capsule_share = 0.0f;
  if (capsule_sq <= MIN_LENGTH_SQUARED) {
    bone_share = CLAMP(-bone_dot / bone_sq, 0.0f, 1.0f);
  } else {
    const float capsule_dot = capsule.dot(between);
    const float cross_dot = bone.dot(capsule);
    const float denominator = bone_sq * capsule_sq - cross_dot * cross_dot;
    if (denominator > MIN_LENGTH_SQUARED) {
      bone_share =
          CLAMP((cross_dot * capsule_dot - bone_dot * capsule_sq) / denominator,
                0.0f, 1.0f);
    }
    capsule_share =
        CLAMP((cross_dot * bone_share + capsule_dot) / capsule_sq, 0.0f, 1.0f);
    bone_share =
        CLAMP((cross_dot * capsule_share - bone_dot) / bone_sq, 0.0f, 1.0f);
  }
  return {bone_share, origin + bone * bone_share,
          head + capsule * capsule_share};
}

static Vector3 with_length(const Vector3 &tail, const Vector3 &origin,
                           float length) {
  const Vector3 bone = tail - origin;
  if (bone.length_squared() <= MIN_LENGTH_SQUARED) {
    return origin + Vector3(0, -length, 0);
  }
  return origin + bone.normalized() * length;
}

Vector3 closest_point_on_capsule(const Vector3 &head, const Vector3 &tail,
                                 const Vector3 &point) {
  Vector3 P = tail - head;
  Vector3 Q = point - head;
  float p_len_sq = P.length_squared();
  if (p_len_sq <= 0.00001f) {
    return head;
  }
  float dot = P.dot(Q);
  float t = CLAMP(dot / p_len_sq, 0.0f, 1.0f);
  return head + P * t;
}

Vector3 resolve_sphere_collision(const Vector3 &tail, const Vector3 &origin,
                                 const Vector3 &collider_pos,
                                 float joint_radius, float collider_radius,
                                 float joint_length) {
  Vector3 diff = tail - collider_pos;
  float r = joint_radius + collider_radius;
  if (diff.length_squared() <= r * r) {
    Vector3 normal = diff.normalized();
    if (normal.is_zero_approx()) {
      normal = Vector3(0, 1, 0);
    }
    Vector3 pos_from_collider = collider_pos + normal * r;
    Vector3 new_diff = pos_from_collider - origin;
    if (new_diff.is_zero_approx()) {
      return origin + Vector3(0, -joint_length, 0);
    }
    return origin + new_diff.normalized() * joint_length;
  }
  return tail;
}

Vector3 resolve_capsule_collision(const Vector3 &tail, const Vector3 &origin,
                                  const Vector3 &capsule_head,
                                  const Vector3 &capsule_tail,
                                  float joint_radius, float collider_radius,
                                  float joint_length) {
  Vector3 coll_pos = closest_point_on_capsule(capsule_head, capsule_tail, tail);
  return resolve_sphere_collision(tail, origin, coll_pos, joint_radius,
                                  collider_radius, joint_length);
}

Vector3 resolve_all_colliders(const Vector3 &tail, const Vector3 &origin,
                              float joint_radius, float joint_length,
                              const std::vector<ColliderView> &colliders) {

  Vector3 result = tail;
  for (const auto &cv : colliders) {
    if (cv.is_capsule) {
      if (!broad_phase_capsule_check(origin, joint_length, joint_radius,
                                     cv.position, cv.tail_position,
                                     cv.radius)) {
        continue;
      }
      result = resolve_capsule_collision(result, origin, cv.position,
                                         cv.tail_position, joint_radius,
                                         cv.radius, joint_length);
    } else {
      if (!broad_phase_check(origin, joint_length, joint_radius, cv.position,
                             cv.radius)) {
        continue;
      }
      result = resolve_sphere_collision(result, origin, cv.position,
                                        joint_radius, cv.radius, joint_length);
    }
  }
  return result;
}

WholeBoneResult resolve_whole_bone(const Vector3 &tail, const Vector3 &origin,
                                   float joint_radius, float joint_length,
                                   const std::vector<ColliderView> &colliders) {
  WholeBoneResult result{tail, std::numeric_limits<float>::max()};

  for (int pass = 0; pass < SpringBoneConstants::WHOLE_BONE_PASSES; ++pass) {
    bool has_hit = false;
    result.clearance = std::numeric_limits<float>::max();

    for (const auto &view : colliders) {
      const Vector3 &view_tail =
          view.is_capsule ? view.tail_position : view.position;
      const float reach = joint_radius + view.radius;
      const float origin_distance = origin.distance_to(
          closest_point_on_capsule(view.position, view_tail, origin));
      const float far_clearance = origin_distance - joint_length - reach;
      if (far_clearance > 0.0f) {
        result.clearance = MIN(result.clearance, far_clearance);
        continue;
      }

      const float tail_distance = result.tail.distance_to(
          closest_point_on_capsule(view.position, view_tail, result.tail));
      if (tail_distance < reach - SpringBoneConstants::CONTACT_TOLERANCE) {
        result.tail = resolve_capsule_collision(
            result.tail, origin, view.position, view_tail, joint_radius,
            view.radius, joint_length);
        has_hit = true;
      }

      const ClosestPoints closest =
          closest_points(origin, result.tail, view.position, view_tail);
      const Vector3 away = closest.bone_point - closest.collider_point;
      const float distance = away.length();
      const float depth = MIN(reach, origin_distance) - distance;
      if (depth > SpringBoneConstants::CONTACT_TOLERANCE &&
          distance > SpringBoneConstants::CONTACT_TOLERANCE) {
        const float lever =
            MAX(closest.bone_share, SpringBoneConstants::MIN_CONTACT_LEVER);
        result.tail =
            with_length(result.tail + away * (depth / distance / lever), origin,
                        joint_length);
        has_hit = true;
      }

      const bool starts_inside = origin_distance < reach;
      result.clearance = MIN(
          result.clearance, (starts_inside ? tail_distance : distance) - reach);
    }

    if (!has_hit) {
      break;
    }
  }
  return result;
}

} // namespace SpringBoneCollision

} // namespace godot
