#ifndef SPRING_BONE_CONSTANTS_H
#define SPRING_BONE_CONSTANTS_H

namespace godot {
namespace SpringBoneConstants {

constexpr float DEFAULT_BONE_LENGTH = 0.07f;
constexpr int PUSH_OUT_PASSES = 4;
constexpr int WHOLE_BONE_PASSES = 3;
// A contact closer to the bone's start than this share of its length would need
// a huge turn to clear, so it is treated as if it sat here.
constexpr float MIN_CONTACT_LEVER = 0.2f;
constexpr float CONTACT_TOLERANCE = 0.00001f;
constexpr float NEAR_BODY_MARGIN = 0.02f;
constexpr int ANGULAR_COLLISION_ITERATIONS = 4;
constexpr int MAX_IMPACT_HISTORY = 50;
constexpr float CONTACT_VELOCITY_DAMPING = 0.95f;
constexpr float EXPANSION_DAMPING = 0.5f;
constexpr float IMPACT_FADE_DURATION = 1.0f;
constexpr float ENV_SHAPE_MARGIN_FACTOR = 0.1f;

} // namespace SpringBoneConstants
} // namespace godot

#endif // SPRING_BONE_CONSTANTS_H
