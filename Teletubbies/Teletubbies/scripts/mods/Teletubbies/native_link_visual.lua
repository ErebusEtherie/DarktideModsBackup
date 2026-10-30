local M = {}

-- TF2ExampleMod-inspired native-carrier visual path.
--
-- Native carrier nodes still link with LINK_MODE_NODE_NAME, but the visible
-- Teletubby tb_* bones keep the original Source parent/child hierarchy and
-- authored local translations. The first pure-link 0.3.0 candidate directly
-- parented each mapped tb_* bone to the equivalent native carrier; real game
-- animation detached hands and separated weapons from the visible grip.
--
-- This revision keeps LINK_MODE_NODE_NAME for authoritative carrier/ragdoll
-- motion and applies only Source-joint rotations after the native animation.
-- It never rewrites tb_* local translations, grounds the live root, or corrects
-- a corpse root. The second in-game test proved that forcing short Teletubby
-- arms to chase native hand pivots deforms the limbs, so endpoint-chasing
-- two-bone reach is deliberately retired. Weapon presentation is handled by
-- the separate cosmetic weapon proxy layer while native weapons remain
-- authoritative for gameplay.
local SPECS = {
    poxwalker = {
        po = { id = "PoNativePoxwalker", resource = "content/mods/teletubbies_native/po_poxwalker" },
        dipsy = { id = "DipsyNativePoxwalker", resource = "content/mods/teletubbies_native/dipsy_poxwalker" },
        laalaa = { id = "LaaLaaNativePoxwalker", resource = "content/mods/teletubbies_native/laalaa_poxwalker" },
        tinkywinky = { id = "TinkyWinkyNativePoxwalker", resource = "content/mods/teletubbies_native/tinkywinky_poxwalker" },
    },
    guard = {
        po = { id = "PoNativeGuard", resource = "content/mods/teletubbies_native/po_guard" },
        dipsy = { id = "DipsyNativeGuard", resource = "content/mods/teletubbies_native/dipsy_guard" },
        laalaa = { id = "LaaLaaNativeGuard", resource = "content/mods/teletubbies_native/laalaa_guard" },
        tinkywinky = { id = "TinkyWinkyNativeGuard", resource = "content/mods/teletubbies_native/tinkywinky_guard" },
    },
}

-- Runtime gate for the rebuilt assets. These Source relationships must remain
-- intact; otherwise this is the retired direct-parent build that produced
-- detached mittens in the user's first 0.3.0 in-game test.
local CRITICAL_SOURCE_CHAINS = {
    { "tb_leftarm", "tb_leftshoulder" },
    { "tb_leftforearm", "tb_leftarm" },
    { "tb_lefthand", "tb_leftforearm" },
    { "tb_rightarm", "tb_rightshoulder" },
    { "tb_rightforearm", "tb_rightarm" },
    { "tb_righthand", "tb_rightforearm" },
    { "tb_leftleg", "tb_leftupleg" },
    { "tb_leftfoot", "tb_leftleg" },
    { "tb_lefttoebase", "tb_leftfoot" },
    { "tb_rightleg", "tb_rightupleg" },
    { "tb_rightfoot", "tb_rightleg" },
    { "tb_righttoebase", "tb_rightfoot" },
}

-- Morphology-aware rotation retargeting for the live arm chain.
--
-- A single scalar lerp toward the authored Source rest pose (arm 0.90 /
-- forearm 0.55 / hand 0.05) still let visible human forearm pronation and
-- wrist torsion through, because it scales EVERY axis of the rotation equally.
-- The Teletubby needs the opposite split: keep the shoulder/elbow SWING that
-- carries gesture, pointing and attack direction, but strongly damp the axial
-- TWIST (pronation/supination) about the bone's own authored rest axis, which
-- is what reads as "twisted mitten" on a short round arm.
--
-- This is still morphology-aware rotation retargeting, never endpoint IK:
--   * no joint position is targeted;
--   * no Source local translation is written;
--   * no bone length changes;
--   * every mapped joint still receives exactly one local rotation write.
-- Swing/twist is computed with plain numeric quaternion math (see the helpers
-- below), so no frame-temporary Stingray Quaternion/Vector3 userdata is ever
-- retained across frames. Corpses/ragdolls bypass the whole soften step.
local LIVE_ARM_SWING_TRANSFER = {
    j_leftarm = 0.95,
    j_rightarm = 0.95,
    j_leftforearm = 0.88,
    j_rightforearm = 0.88,
    -- Preserve small authored wrist gestures, but large mitten hinge motion is
    -- bounded separately below so a pointing pose cannot fold the hand away
    -- from the forearm like a human wrist.
    j_lefthand = 0.55,
    j_righthand = 0.55,
}

-- A Teletubby mitten has no visually articulated human wrist. The relative
-- hand joint may retain a little swing for small gestures, but after the
-- 2026-10-05 pointing-video re-review any large independent wrist swing is a
-- visible failure mode. Cap only the HAND'S local swing; the hand still
-- inherits all parent forearm motion through the Source hierarchy.
local LIVE_ARM_SWING_MAX_RAD = {
    j_lefthand = math.rad(10),
    j_righthand = math.rad(10),
}

local LIVE_ARM_TWIST_TRANSFER = {
    j_leftarm = 0.55,
    j_rightarm = 0.55,
    -- Human forearm pronation is the dominant visible artefact.
    j_leftforearm = 0.16,
    j_rightforearm = 0.16,
    j_lefthand = 0.05,
    j_righthand = 0.05,
}

-- Hard ceiling on any residual axial twist, applied after the transfer scale.
local LIVE_ARM_TWIST_MAX_RAD = math.rad(20)

-- Authored Source bone axis for each softened joint.
--
-- Upper-arm/forearm axes come directly from their Source child rest offset,
-- which is already expressed in the current bone's local frame.
-- Hands have no mapped child. For them we use the incoming forearm->hand
-- segment, then rotate that vector from the forearm-parent frame into the
-- hand's own authored rest-local frame. Reusing the forearm offset without
-- that basis conversion was wrong: it decomposed hand twist around an axis
-- expressed in a different joint frame.
local LIVE_ARM_AXIS_CHILD = {
    j_leftarm = "tb_leftforearm",
    j_rightarm = "tb_rightforearm",
    j_leftforearm = "tb_lefthand",
    j_rightforearm = "tb_righthand",
}

-- Numeric scratch is private to a single synchronous bridge update. Public
-- math calls outside that scope still return independently owned tables.
local scratch_active, scratch_used = false, 0
local scratch = {}
local function elements(x, y, z, w)
    if not scratch_active then return {x, y, z, w} end
    scratch_used = scratch_used + 1
    local out = scratch[scratch_used]
    if not out then out = {}; scratch[scratch_used] = out end
    out[1], out[2], out[3], out[4] = x, y, z, w
    return out
end

-- Pure numeric quaternion helpers. Everything here operates on {x,y,z,w}
-- tables so a rotation can be persisted, decomposed and rebuilt across frames
-- without ever keeping engine userdata alive.
local function q_norm(q)
    local x, y, z, w = q[1], q[2], q[3], q[4]
    local n = math.sqrt(x * x + y * y + z * z + w * w)
    if n < 1.0e-12 then return elements(0, 0, 0, 1 ) end
    return elements(x / n, y / n, z / n, w / n )
end

local function q_mul(a, b)
    local ax, ay, az, aw = a[1], a[2], a[3], a[4]
    local bx, by, bz, bw = b[1], b[2], b[3], b[4]
    return elements(aw * bx + ax * bw + ay * bz - az * by,
        aw * by - ax * bz + ay * bw + az * bx,
        aw * bz + ax * by - ay * bx + az * bw,
        aw * bw - ax * bx - ay * by - az * bz
    )
end

local function q_conj(q)
    return elements(-q[1], -q[2], -q[3], q[4] )
end

-- Shortest-arc guard: identical rotations expressed with opposite signs must
-- interpolate the short way or the arm flips through 360 degrees.
local function q_align(a, b)
    local dot = a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4]
    if dot < 0 then return elements(-a[1], -a[2], -a[3], -a[4] ) end
    return a
end

-- Scale a unit quaternion's rotation angle by k (k=0 -> identity, k=1 -> same).
local function q_scale_angle(q, k)
    if k == 0 then return elements(0, 0, 0, 1) end
    local w = q[4]
    if w > 1 then w = 1 elseif w < -1 then w = -1 end
    -- Unit-angle transfer needs only normalization; keep endpoint guards below.
    if k == 1 and w > -1 and w < 1 then return q_norm(q) end
    local half = math.acos(w)
    local sin_half = math.sin(half)
    if sin_half < 1.0e-9 then return elements(0, 0, 0, 1 ) end
    local half_scaled = half * k
    local s = math.sin(half_scaled) / sin_half
    return q_norm(elements(q[1] * s, q[2] * s, q[3] * s, math.cos(half_scaled) ))
end

-- Split a rotation into the axial twist about `axis` and the remaining swing:
--   q = swing * twist
-- `axis` must be a normalised {x,y,z} in the same frame as q.
local function q_swing_twist(q, axis)
    local vx, vy, vz = q[1], q[2], q[3]
    local projection = vx * axis[1] + vy * axis[2] + vz * axis[3]

    local twist = elements(axis[1] * projection, axis[2] * projection, axis[3] * projection, q[4] )
    local twist_len = math.sqrt(
        twist[1] * twist[1] + twist[2] * twist[2] + twist[3] * twist[3] + twist[4] * twist[4]
    )
    if twist_len < 1.0e-9 then
        -- Degenerate: nothing to twist, the whole rotation is swing.
        return q, elements(0, 0, 0, 1 )
    end
    twist = elements(twist[1] / twist_len, twist[2] / twist_len, twist[3] / twist_len, twist[4] / twist_len )

    local swing = q_mul(q, q_conj(twist))
    return q_norm(swing), q_norm(twist)
end

-- Diagnostics contract for /teletubbies_status and the offline guards: exposes
-- the live arm policy without leaking any engine handle.
M.ARM_ROTATION_POLICY = {
    mode = "relative_mapped_parent_delta_swing_twist",
    unarmed_anatomical_direction = true,
    unarmed_segment_swing_transfer = 1,
    swing_transfer = LIVE_ARM_SWING_TRANSFER,
    swing_max_rad = LIVE_ARM_SWING_MAX_RAD,
    twist_transfer = LIVE_ARM_TWIST_TRANSFER,
    twist_max_rad = LIVE_ARM_TWIST_MAX_RAD,
    relative_mapped_parent_delta = true,
    endpoint_arm_ik = false,
    writes_mapped_local_translation = false,
    stretches_bone_lengths = false,
}

-- Single shared implementation of the morphology retarget, used by the live
-- bridge and directly assertable from the offline runtime test. Takes and
-- returns plain numeric quaternion elements; touches no engine state.
function M.soften_arm_rotation(rest_elements, desired_elements, arm_policy, axis_override, twist_override, prepared_rest)
    if not rest_elements or not desired_elements or not arm_policy then
        return desired_elements
    end

    local rest = prepared_rest or q_norm(rest_elements)
    local delta = q_align(
        q_mul(q_conj(rest), q_norm(desired_elements)), elements(0, 0, 0, 1 )
    )
    local axis = axis_override or arm_policy.axis or elements(0, 1, 0 )
    local swing, twist = q_swing_twist(delta, axis)

    local swing_scaled = q_scale_angle(swing, arm_policy.swing or 1)
    local swing_max = arm_policy.swing_max_rad
    if swing_max then
        local swing_w = swing_scaled[4]
        if swing_w > 1 then swing_w = 1 elseif swing_w < -1 then swing_w = -1 end
        local swing_angle = 2 * math.acos(swing_w)
        if swing_angle > swing_max then
            swing_scaled = q_scale_angle(swing_scaled, swing_max / swing_angle)
        end
    end

    local twist_scaled = q_scale_angle(twist, twist_override or arm_policy.twist or 1)
    local twist_w = twist_scaled[4]
    if twist_w > 1 then twist_w = 1 elseif twist_w < -1 then twist_w = -1 end
    local twist_angle = 2 * math.acos(twist_w)
    if twist_angle > LIVE_ARM_TWIST_MAX_RAD then
        twist_scaled = q_scale_angle(twist_scaled, LIVE_ARM_TWIST_MAX_RAD / twist_angle)
    end

    local rebuilt = q_mul(swing_scaled, twist_scaled)
    return q_mul(rest, rebuilt)
end

-- Reconstruct the native mapped-parent->child rest rotation from the preserved
-- Source local rest rotation and the two static world-basis corrections.
--
-- Build-time profiles guarantee:
--   source_world_rest = native_world_rest * correction
-- Therefore for a mapped parent p and child c:
--   native_rel_rest = correction_p * source_rel_rest * inverse(correction_c)
--
-- This lets the live arm bridge work from animation DELTAS between mapped
-- parent/child frames instead of making every child independently chase a
-- native world-space orientation.
function M.native_rest_relative_from_source(source_rest, parent_correction, child_correction)
    if not source_rest or not parent_correction or not child_correction then return nil end
    local parent_c = q_norm(parent_correction)
    local child_c = q_norm(child_correction)
    return q_norm(q_mul(q_mul(parent_c, q_norm(source_rest)), q_conj(child_c)))
end

-- Map one native mapped-parent->child animation delta into the Source child's
-- authored local frame. The child correction conjugates the native delta into
-- Source coordinates:
--   delta_source = inverse(C_child) * delta_native * C_child
--
-- Critically, this is parent-independent at runtime. If an upper arm's motion
-- is morphology-softened, a forearm no longer counter-rotates just to recover
-- the native forearm WORLD orientation. That parent-compensation leak was the
-- structural failure mode most visible in large pointing/extension poses.
function M.retarget_relative_arm_rotation(
        source_rest, child_correction, native_rest_relative, native_current_relative, arm_policy, prepared)
    if not source_rest or not child_correction
            or not native_rest_relative or not native_current_relative or arm_policy == nil then
        return source_rest
    end

    local native_rest = prepared and prepared.native_rest or q_norm(native_rest_relative)
    local native_current = q_align(q_norm(native_current_relative), native_rest)
    local delta_native = q_align(
        q_mul(prepared and prepared.native_rest_inverse or q_conj(native_rest), native_current), elements(0, 0, 0, 1 )
    )
    local child_c = prepared and prepared.child or q_norm(child_correction)
    local delta_source = q_mul(q_mul(prepared and prepared.child_inverse or q_conj(child_c), delta_native), child_c)
    local desired_source_local = q_mul(prepared and prepared.rest or q_norm(source_rest), q_norm(delta_source))
    -- Ranged holding/reload animations need their complete relative joint
    -- rotation, especially wrists. A false policy means lossless transfer;
    -- it never changes Source positions/lengths or chases a native endpoint.
    if arm_policy == false then return desired_source_local end
    return M.soften_arm_rotation(source_rest, desired_source_local, arm_policy, nil, nil, prepared and prepared.rest)
end

local function v_normalize(v)
    local n = math.sqrt(v[1]*v[1] + v[2]*v[2] + v[3]*v[3])
    if n < 1.0e-8 then error("arm anatomical axis has zero length") end
    return elements(v[1]/n, v[2]/n, v[3]/n )
end

local function q_rotate_vector(q, v)
    local p = q_mul(q_mul(q_norm(q), elements(v[1], v[2], v[3], 0)), q_conj(q_norm(q)))
    return elements(p[1], p[2], p[3])
end

local function q_between_axes(a, b)
    a, b = v_normalize(a), v_normalize(b)
    local dot = a[1]*b[1] + a[2]*b[2] + a[3]*b[3]
    if dot < -1 + 1.0e-8 then
        -- Stable shortest half-turn, including a fully reversed direction.
        local i = 1
        if math.abs(a[2]) < math.abs(a[i]) then i = 2 end
        if math.abs(a[3]) < math.abs(a[i]) then i = 3 end
        local basis = elements(0, 0, 0); basis[i] = 1
        return q_norm(elements(a[2]*basis[3]-a[3]*basis[2],
            a[3]*basis[1]-a[1]*basis[3], a[1]*basis[2]-a[2]*basis[1], 0))
    end
    return q_norm(elements(a[2]*b[3]-a[3]*b[2], a[3]*b[1]-a[1]*b[3],
        a[1]*b[2]-a[2]*b[1], 1+dot))
end

-- Rest coordinate-frame equality does not align the limb segment: native
-- forearms bend ~60 degrees forward while the Source forearms are straight.
-- Calibrate anatomical outgoing axes, using shipped native rest geometry.
function M.calibrate_arm_axis_correction(correction, source_axis, native_axis)
    return q_norm(q_mul(q_between_axes(q_rotate_vector(correction, source_axis), native_axis),
        q_norm(correction)))
end

-- Live free/ranged upper-arm/forearm. Preserve the complete segment direction
-- in the actual Source parent's current frame; attenuate only axial roll.
-- A twist about this axis cannot change its endpoint direction. Each child
-- receives its own native segment direction after its parent's softened roll,
-- so elbow bending-plane errors cannot accumulate down the chain.
-- This forward pose transfer never targets an endpoint or changes bone length.
local DIRECTION_POLICY = {swing = 1}

function M.retarget_arm_direction(source_rest, source_parent_world, native_world,
        axis_correction, source_axis, twist_transfer, lossless, prepared)
    local desired_local = q_mul(q_conj(q_norm(source_parent_world)),
        q_mul(q_norm(native_world), prepared and prepared.axis_correction or q_norm(axis_correction)))
    if lossless then return desired_local end
    return M.soften_arm_rotation(source_rest, desired_local, DIRECTION_POLICY, source_axis, twist_transfer, prepared and prepared.rest)
end

-- Authored calibration is immutable for this bridge lifetime. Only plain
-- numbers are prepared; live native/parent rotations are still read each frame.
function M.prepare_arm_rotation(source_rest, child_correction, native_rest, axis_correction)
    local rest, child, native = q_norm(source_rest), q_norm(child_correction), q_norm(native_rest)
    return {rest = rest, child = child, child_inverse = q_conj(child),
        native_rest = native, native_rest_inverse = q_conj(native),
        axis_correction = axis_correction and q_norm(axis_correction)}
end

-- Native and Teletubby foot pivots are deliberately not positional targets:
-- their morphology differs. Grounding therefore compares each SIDE against its
-- own calibrated native-vs-visual vertical offset instead of pairing the
-- globally-lowest native foot with whichever visual foot happens to be lowest.
-- The latter can mismatch left/right during gait and miss a sinking foot.
--
-- A small sole clearance also accounts for the fact that the visible mitten-like
-- foot mesh extends below the mapped tb_foot/tb_toebase pivots.
-- Grounding is a bind/rest baseline plus a contact-foot runtime correction.
--
-- The baseline is deliberately NOT sampled from the first live frame any more.
-- A spawn that happened mid-step, mid-stagger or mid-attack used to freeze that
-- animation phase as if it were a morphology constant, which both masked real
-- sinking and produced needless root lift.
--
-- LIVE_GROUND_SOLE_OFFSET_M comes from docs/FOOT_GROUNDING_PROFILE.json, which
-- work/derive_foot_grounding_profile.py derives from the visible 'plantar'
-- surface of the Source blends.
-- scripts/check_native_link_presentation_policy.py cross-checks these numbers
-- against that JSON so they cannot silently drift.
local LIVE_GROUND_SOLE_OFFSET_M = { left = 0.012767, right = 0.012671 }

-- Bind/rest baseline per family. This is not a runtime guess: the native
-- builder normalises every compiled asset so that its visible plantar minimum Z
-- equals the native root ground plane in bind pose, and it refuses to export
-- otherwise ("Visible plantar minimum Z == native root ground plane in bind
-- pose", hard-anchor invariant). docs/NATIVE_LINK_BUILD_AUDIT.json records the
-- resulting sole_error_m (1.87e-8 poxwalker / 6.97e-8 guard). The baseline is
-- therefore zero by construction, which is what removes the old first-live-frame
-- calibration and its animation-phase error.
local LIVE_GROUND_BIND_BASELINE_M = { poxwalker = 0.0, guard = 0.0 }

local LIVE_GROUND_TOLERANCE_M = 0.006
local LIVE_GROUND_MAX_ROOT_LIFT_M = 0.10
-- Contact selection: the lower native foot drives grounding. Inside this band
-- both sides count as a shared contact; a clearly raised swing foot never does.
local LIVE_GROUND_CONTACT_BAND_M = 0.015
-- Asymmetric damping keeps a gait cycle from bobbing the whole root: react
-- quickly to new penetration, release slowly and only past a hysteresis band.
local LIVE_GROUND_ATTACK = 0.65
local LIVE_GROUND_RELEASE = 0.08
local LIVE_GROUND_RELEASE_HYSTERESIS_M = 0.004

local function alive(unit)
    return unit ~= nil and Unit.alive(unit)
end

local function mapped_side_lowest_foot_z(record, visual, side)
    local unit = visual and record.visual or record.unit
    if not alive(unit) then return nil end

    -- Cache only stable numeric node bindings, never live positions/poses.
    -- A respawn/rebuilt bridge supplies a new pose map and invalidates this index.
    if record.ground_feet_map ~= record.pose_nodes or not record.ground_feet then
        local feet = {left = {}, right = {}}
        for _, joint in ipairs(record.pose_nodes or {}) do
            local target = joint[5]
            local nodes = (target == "j_leftfoot" or target == "j_lefttoebase") and feet.left
                or (target == "j_rightfoot" or target == "j_righttoebase") and feet.right
            if nodes then nodes[#nodes + 1] = joint end
        end
        record.ground_feet, record.ground_feet_map = feet, record.pose_nodes
    end
    local lowest
    for _, joint in ipairs(record.ground_feet[side]) do
        local node = visual and joint[2] or joint[1]
        local z = Unit.world_position(unit, node).z
        if lowest == nil or z < lowest then lowest = z end
    end
    return lowest
end

local function set_live_root_lift(record, lift_m)
    local base = record.native_link_root_base
    if not base then return end

    local parent_rotation = Unit.world_rotation(record.unit, 1)
    local local_delta = Quaternion.rotate(
        Quaternion.inverse(parent_rotation), Vector3(0, 0, lift_m)
    )
    Unit.set_local_position(record.visual, 1,
        Vector3(base[1], base[2], base[3]) + local_delta)
    record.live_root_lift_m = lift_m
    record.live_root_max_lift_m = math.max(record.live_root_max_lift_m or 0, lift_m)
end

-- Authoritative ground plane: the native root. The builder guarantee above
-- means the visible sole rests exactly on this plane in bind pose.
local function native_ground_z(record)
    if not alive(record.unit) then return nil end
    local ok, position = pcall(Unit.world_position, record.unit, 1)
    if not ok or position == nil then return nil end
    return position.z
end

local GROUND_CONTACTS = {["po_poxwalker"]={["left"]={{{"tb_leftfoot",1,-0.0201238242209,-0.112315424614,0.142304733037}},{{"tb_leftfoot",1,0.00351746208503,-0.142513696391,0.126951900464}},{{"tb_leftfoot",1,-0.0301313163282,-0.0699822735725,0.148738257056}},{{"tb_leftfoot",1,-0.00542514003871,0.062116771915,0.130933486639}},{{"tb_lefttoebase",1,0.0156709594055,-0.143525936754,0.0115119065474}},{{"tb_lefttoebase",1,0.0515111576107,-0.130030323033,0.0117183327912}},{{"tb_lefttoebase",1,0.0407607193166,0.074551822138,0.0119690950017}},{{"tb_lefttoebase",1,0.0692334754742,0.0444799305484,0.0119059163018}},{{"tb_lefttoebase",1,0.0766769491385,-0.0971703871527,0.0117871317792}},{{"tb_lefttoebase",1,0.0841807047879,-0.0538700075916,0.0116996201949}},{{"tb_leftfoot",1,-0.0263155737623,0.0293682364445,0.145061535144}},{{"tb_lefttoebase",1,0.00370823505451,0.0841257587414,0.0119893270454}}},["right"]={{{"tb_rightfoot",1,-0.0198880031193,0.109991555613,0.140422776861}},{{"tb_rightfoot",1,-0.0322450984758,0.0151329405813,0.149447729191}},{{"tb_rightfoot",1,0.00374028643374,0.13843597786,0.124538184572}},{{"tb_rightfoot",1,-0.00484551460194,-0.0579214176473,0.131979243056}},{{"tb_righttoebase",1,0.0156595970575,0.135415097026,0.0225498783051}},{{"tb_righttoebase",1,0.051649116152,0.122443651078,0.0215508297362}},{{"tb_righttoebase",1,0.041348490918,-0.0735140304732,0.0064569025061}},{{"tb_righttoebase",1,0.0696121556412,-0.0451006676794,0.00864555347135}},{{"tb_righttoebase",1,0.0767678078428,0.0910274782891,0.0191310231551}},{{"tb_righttoebase",1,0.0816489710153,-0.00447434562375,0.0117748813203}},{{"tb_righttoebase",1,0.00418899074383,-0.0828001395293,0.00574147054299}},{{"tb_rightfoot",1,-0.0258561006584,-0.026498922567,0.145595149555}}}},["dipsy_poxwalker"]={["left"]={{{"tb_leftfoot",1,-0.0201238577486,-0.112315439515,0.142304755389}},{{"tb_leftfoot",1,0.00351742855742,-0.142513711292,0.126951922816}},{{"tb_leftfoot",1,-0.0301313498558,-0.0699822884736,0.148738279408}},{{"tb_leftfoot",1,-0.00542517356632,0.0621167570139,0.130933508991}},{{"tb_lefttoebase",1,0.0156709298448,-0.143525943652,0.0115119213082}},{{"tb_lefttoebase",1,0.0515111278906,-0.130030329803,0.0117183791335}},{{"tb_lefttoebase",1,0.040760689756,0.0745518153757,0.0119691412008}},{{"tb_lefttoebase",1,0.0692334459136,0.0444799238861,0.0119059857661}},{{"tb_lefttoebase",1,0.0766769194184,-0.0971703938232,0.0117872013426}},{{"tb_lefttoebase",1,0.0841806752273,-0.0538700142175,0.0116996981804}},{{"tb_leftfoot",1,-0.0263156072899,0.0293682215433,0.145061557496}},{{"tb_lefttoebase",1,0.00370820549389,0.0841257518431,0.011989341647}}},["right"]={{{"tb_rightfoot",1,-0.0198880366469,0.109991563064,0.140422799213}},{{"tb_rightfoot",1,-0.0322451320034,0.0151329480319,0.149447751543}},{{"tb_rightfoot",1,0.00374025290613,0.138435985311,0.124538206923}},{{"tb_rightfoot",1,-0.00484554812955,-0.0579214101967,0.131979265408}},{{"tb_righttoebase",1,0.0156595564831,0.135415102853,0.0225498849101}},{{"tb_righttoebase",1,0.0516490760742,0.122443656496,0.0215508670025}},{{"tb_righttoebase",1,0.0413484596382,-0.0735140250554,0.00645693977242}},{{"tb_righttoebase",1,0.069612123023,-0.0451006625603,0.00864561312045}},{{"tb_righttoebase",1,0.0767677691128,0.0910274834082,0.0191310828042}},{{"tb_righttoebase",1,0.08164893655,-0.00447434061516,0.011774949248}},{{"tb_righttoebase",1,0.0041889599668,-0.0828001337021,0.00574147714797}},{{"tb_rightfoot",1,-0.025856134186,-0.0264989151164,0.145595171907}}}},["laalaa_poxwalker"]={["left"]={{{"tb_leftfoot",1,-0.0201238577486,-0.112315439515,0.142304755389}},{{"tb_leftfoot",1,0.00351742855742,-0.142513711292,0.126951922816}},{{"tb_leftfoot",1,-0.0301313498558,-0.0699822884736,0.148738279408}},{{"tb_leftfoot",1,-0.00542517356632,0.0621167570139,0.130933508991}},{{"tb_lefttoebase",1,0.0156709298448,-0.143525943652,0.0115119213082}},{{"tb_lefttoebase",1,0.0515111278906,-0.130030329803,0.0117183791335}},{{"tb_lefttoebase",1,0.040760689756,0.0745518153757,0.0119691412008}},{{"tb_lefttoebase",1,0.0692334459136,0.0444799238861,0.0119059857661}},{{"tb_lefttoebase",1,0.0766769194184,-0.0971703938232,0.0117872013426}},{{"tb_lefttoebase",1,0.0841806752273,-0.0538700142175,0.0116996981804}},{{"tb_leftfoot",1,-0.0263156072899,0.0293682215433,0.145061557496}},{{"tb_lefttoebase",1,0.00370820549389,0.0841257518431,0.011989341647}}},["right"]={{{"tb_rightfoot",1,-0.0198880366469,0.109991563064,0.140422799213}},{{"tb_rightfoot",1,-0.0322451320034,0.0151329480319,0.149447751543}},{{"tb_rightfoot",1,0.00374025290613,0.138435985311,0.124538206923}},{{"tb_rightfoot",1,-0.00484554812955,-0.0579214101967,0.131979265408}},{{"tb_righttoebase",1,0.0156595564831,0.135415102853,0.0225498849101}},{{"tb_righttoebase",1,0.0516490760742,0.122443656496,0.0215508670025}},{{"tb_righttoebase",1,0.0413484596382,-0.0735140250554,0.00645693977242}},{{"tb_righttoebase",1,0.069612123023,-0.0451006625603,0.00864561312045}},{{"tb_righttoebase",1,0.0767677691128,0.0910274834082,0.0191310828042}},{{"tb_righttoebase",1,0.08164893655,-0.00447434061516,0.011774949248}},{{"tb_righttoebase",1,0.0041889599668,-0.0828001337021,0.00574147714797}},{{"tb_rightfoot",1,-0.025856134186,-0.0264989151164,0.145595171907}}}},["tinkywinky_poxwalker"]={["left"]={{{"tb_leftfoot",1,-0.0201238577486,-0.112315439515,0.142304755389}},{{"tb_leftfoot",1,0.00351742855742,-0.142513711292,0.126951922816}},{{"tb_leftfoot",1,-0.0301313498558,-0.0699822884736,0.148738279408}},{{"tb_leftfoot",1,-0.00542517356632,0.0621167570139,0.130933508991}},{{"tb_lefttoebase",1,0.0156709298448,-0.143525943652,0.0115119213082}},{{"tb_lefttoebase",1,0.0515111278906,-0.130030329803,0.0117183791335}},{{"tb_lefttoebase",1,0.040760689756,0.0745518153757,0.0119691412008}},{{"tb_lefttoebase",1,0.0692334459136,0.0444799238861,0.0119059857661}},{{"tb_lefttoebase",1,0.0766769194184,-0.0971703938232,0.0117872013426}},{{"tb_lefttoebase",1,0.0841806752273,-0.0538700142175,0.0116996981804}},{{"tb_leftfoot",1,-0.0263156072899,0.0293682215433,0.145061557496}},{{"tb_lefttoebase",1,0.00370820549389,0.0841257518431,0.011989341647}}},["right"]={{{"tb_rightfoot",1,-0.0198880366469,0.109991563064,0.140422799213}},{{"tb_rightfoot",1,-0.0322451320034,0.0151329480319,0.149447751543}},{{"tb_rightfoot",1,0.00374025290613,0.138435985311,0.124538206923}},{{"tb_rightfoot",1,-0.00484554812955,-0.0579214101967,0.131979265408}},{{"tb_righttoebase",1,0.0156595564831,0.135415102853,0.0225498849101}},{{"tb_righttoebase",1,0.0516490760742,0.122443656496,0.0215508670025}},{{"tb_righttoebase",1,0.0413484596382,-0.0735140250554,0.00645693977242}},{{"tb_righttoebase",1,0.069612123023,-0.0451006625603,0.00864561312045}},{{"tb_righttoebase",1,0.0767677691128,0.0910274834082,0.0191310828042}},{{"tb_righttoebase",1,0.08164893655,-0.00447434061516,0.011774949248}},{{"tb_righttoebase",1,0.0041889599668,-0.0828001337021,0.00574147714797}},{{"tb_rightfoot",1,-0.025856134186,-0.0264989151164,0.145595171907}}}},["po_guard"]={["left"]={{{"tb_leftfoot",1,-0.0200931109168,-0.11200791333,0.141947370113}},{{"tb_leftfoot",1,0.0035481823986,-0.142206196241,0.126594536866}},{{"tb_leftfoot",1,-0.0299939344074,-0.0697909259461,0.148310711441}},{{"tb_leftfoot",1,-0.00537312007897,0.0619366460736,0.130566606541}},{{"tb_lefttoebase",1,0.0155836942859,-0.143006335684,0.0114823048232}},{{"tb_lefttoebase",1,0.0514367124921,-0.129754521611,0.0116876749292}},{{"tb_lefttoebase",1,0.0407119369692,0.074340088065,0.0119380442665}},{{"tb_lefttoebase",1,0.0689954328446,0.0443804776056,0.0118751326922}},{{"tb_lefttoebase",1,0.0764196616643,-0.0969041839526,0.0117564957641}},{{"tb_lefttoebase",1,0.0839907843752,-0.0537224896281,0.0116693513345}},{{"tb_leftfoot",1,-0.0262688848882,0.0293100226066,0.144697036384}},{{"tb_lefttoebase",1,0.00366024912422,0.0838987922705,0.0119581969399}}},["right"]={{{"tb_rightfoot",1,-0.0198562516219,0.109708468818,0.140069281322}},{{"tb_rightfoot",1,-0.0321518475292,0.0150900977925,0.149051407696}},{{"tb_rightfoot",1,0.00371586079216,0.138034515181,0.124222898187}},{{"tb_rightfoot",1,-0.00484595908819,-0.0577744693927,0.131643185047}},{{"tb_righttoebase",1,0.0156414349188,0.135048754072,0.0224900921884}},{{"tb_righttoebase",1,0.051509043417,0.122083673407,0.0214915852992}},{{"tb_righttoebase",1,0.0412371890427,-0.0733270763991,0.00643974624565}},{{"tb_righttoebase",1,0.0694366982763,-0.0449712979634,0.00862396338112}},{{"tb_righttoebase",1,0.0765731693297,0.09079222717,0.0190813754307}},{{"tb_righttoebase",1,0.0813452149968,-0.00446014621675,0.0117444265994}},{{"tb_righttoebase",1,0.00420119903697,-0.0825891708983,0.005726167881}},{{"tb_rightfoot",1,-0.0258083616616,-0.0264164017397,0.145227806557}}}},["dipsy_guard"]={["left"]={{{"tb_leftfoot",1,-0.0200931407192,-0.11200791333,0.141947396191}},{{"tb_leftfoot",1,0.00354815259628,-0.142206196241,0.126594562943}},{{"tb_leftfoot",1,-0.0299939642097,-0.0697909259461,0.148310737518}},{{"tb_leftfoot",1,-0.00537314988129,0.0619366460736,0.130566632618}},{{"tb_lefttoebase",1,0.0155836495824,-0.143006335684,0.0114823048232}},{{"tb_lefttoebase",1,0.0514366677886,-0.129754521611,0.0116876749292}},{{"tb_lefttoebase",1,0.0407118922657,0.074340088065,0.0119380442665}},{{"tb_lefttoebase",1,0.0689953881411,0.0443804776056,0.0118751326922}},{{"tb_lefttoebase",1,0.0764196169608,-0.0969041839526,0.0117564957641}},{{"tb_lefttoebase",1,0.0839907396717,-0.0537224896281,0.0116693513345}},{{"tb_leftfoot",1,-0.0262689146905,0.0293100226066,0.144697062461}},{{"tb_lefttoebase",1,0.00366020442074,0.0838987922705,0.0119581969399}}},["right"]={{{"tb_rightfoot",1,-0.0198562814242,0.109708468818,0.140069303674}},{{"tb_rightfoot",1,-0.0321518773315,0.0150900977925,0.149051430048}},{{"tb_rightfoot",1,0.00371583098984,0.138034515181,0.124222920539}},{{"tb_rightfoot",1,-0.00484598889052,-0.0577744693927,0.131643207399}},{{"tb_righttoebase",1,0.0156413902153,0.135048754072,0.0224900924212}},{{"tb_righttoebase",1,0.0515089987136,0.122083673407,0.021491585532}},{{"tb_righttoebase",1,0.0412371443393,-0.0733270763991,0.00643974647848}},{{"tb_righttoebase",1,0.0694366535728,-0.0449712979634,0.00862396361395}},{{"tb_righttoebase",1,0.0765731246262,0.09079222717,0.0190813756636}},{{"tb_righttoebase",1,0.0813451702933,-0.00446014621675,0.0117444268322}},{{"tb_righttoebase",1,0.00420115433349,-0.0825891708983,0.00572616811383}},{{"tb_rightfoot",1,-0.025808391464,-0.0264164017397,0.145227828909}}}},["laalaa_guard"]={["left"]={{{"tb_leftfoot",1,-0.0200931407192,-0.11200791333,0.141947396191}},{{"tb_leftfoot",1,0.00354815259628,-0.142206196241,0.126594562943}},{{"tb_leftfoot",1,-0.0299939642097,-0.0697909259461,0.148310737518}},{{"tb_leftfoot",1,-0.00537314988129,0.0619366460736,0.130566632618}},{{"tb_lefttoebase",1,0.0155836495824,-0.143006335684,0.0114823048232}},{{"tb_lefttoebase",1,0.0514366677886,-0.129754521611,0.0116876749292}},{{"tb_lefttoebase",1,0.0407118922657,0.074340088065,0.0119380442665}},{{"tb_lefttoebase",1,0.0689953881411,0.0443804776056,0.0118751326922}},{{"tb_lefttoebase",1,0.0764196169608,-0.0969041839526,0.0117564957641}},{{"tb_lefttoebase",1,0.0839907396717,-0.0537224896281,0.0116693513345}},{{"tb_leftfoot",1,-0.0262689146905,0.0293100226066,0.144697062461}},{{"tb_lefttoebase",1,0.00366020442074,0.0838987922705,0.0119581969399}}},["right"]={{{"tb_rightfoot",1,-0.0198562814242,0.109708468818,0.140069303674}},{{"tb_rightfoot",1,-0.0321518773315,0.0150900977925,0.149051430048}},{{"tb_rightfoot",1,0.00371583098984,0.138034515181,0.124222920539}},{{"tb_rightfoot",1,-0.00484598889052,-0.0577744693927,0.131643207399}},{{"tb_righttoebase",1,0.0156413902153,0.135048754072,0.0224900924212}},{{"tb_righttoebase",1,0.0515089987136,0.122083673407,0.021491585532}},{{"tb_righttoebase",1,0.0412371443393,-0.0733270763991,0.00643974647848}},{{"tb_righttoebase",1,0.0694366535728,-0.0449712979634,0.00862396361395}},{{"tb_righttoebase",1,0.0765731246262,0.09079222717,0.0190813756636}},{{"tb_righttoebase",1,0.0813451702933,-0.00446014621675,0.0117444268322}},{{"tb_righttoebase",1,0.00420115433349,-0.0825891708983,0.00572616811383}},{{"tb_rightfoot",1,-0.025808391464,-0.0264164017397,0.145227828909}}}},["tinkywinky_guard"]={["left"]={{{"tb_leftfoot",1,-0.0200931407192,-0.11200791333,0.141947396191}},{{"tb_leftfoot",1,0.00354815259628,-0.142206196241,0.126594562943}},{{"tb_leftfoot",1,-0.0299939642097,-0.0697909259461,0.148310737518}},{{"tb_leftfoot",1,-0.00537314988129,0.0619366460736,0.130566632618}},{{"tb_lefttoebase",1,0.0155836495824,-0.143006335684,0.0114823048232}},{{"tb_lefttoebase",1,0.0514366677886,-0.129754521611,0.0116876749292}},{{"tb_lefttoebase",1,0.0407118922657,0.074340088065,0.0119380442665}},{{"tb_lefttoebase",1,0.0689953881411,0.0443804776056,0.0118751326922}},{{"tb_lefttoebase",1,0.0764196169608,-0.0969041839526,0.0117564957641}},{{"tb_lefttoebase",1,0.0839907396717,-0.0537224896281,0.0116693513345}},{{"tb_leftfoot",1,-0.0262689146905,0.0293100226066,0.144697062461}},{{"tb_lefttoebase",1,0.00366020442074,0.0838987922705,0.0119581969399}}},["right"]={{{"tb_rightfoot",1,-0.0198562814242,0.109708468818,0.140069303674}},{{"tb_rightfoot",1,-0.0321518773315,0.0150900977925,0.149051430048}},{{"tb_rightfoot",1,0.00371583098984,0.138034515181,0.124222920539}},{{"tb_rightfoot",1,-0.00484598889052,-0.0577744693927,0.131643207399}},{{"tb_righttoebase",1,0.0156413902153,0.135048754072,0.0224900924212}},{{"tb_righttoebase",1,0.0515089987136,0.122083673407,0.021491585532}},{{"tb_righttoebase",1,0.0412371443393,-0.0733270763991,0.00643974647848}},{{"tb_righttoebase",1,0.0694366535728,-0.0449712979634,0.00862396361395}},{{"tb_righttoebase",1,0.0765731246262,0.09079222717,0.0190813756636}},{{"tb_righttoebase",1,0.0813451702933,-0.00446014621675,0.0117444268322}},{{"tb_righttoebase",1,0.00420115433349,-0.0825891708983,0.00572616811383}},{{"tb_rightfoot",1,-0.025808391464,-0.0264164017397,0.145227828909}}}}}

local LEFT_CONTACT = {"left"}
local RIGHT_CONTACT = {"right"}
local BOTH_CONTACTS = {"left", "right"}

-- Sample after scene propagation, never move a transform here. Weighted
-- plantar vertices use the same inverse-bind coordinates and bone world poses
-- as the renderer. Only numbers survive until the next animation update.
-- Synchronous read-only scratch; cleared before frame-temporary storage resets.
local ground_pose_cache = {}
local function sample_grounding_protected(record, profile)
    local left_native = mapped_side_lowest_foot_z(record, false, "left")
    local right_native = mapped_side_lowest_foot_z(record, false, "right")
    if left_native == nil and right_native == nil then return end
    local contacts
    if left_native ~= nil and right_native ~= nil then
        if math.abs(left_native - right_native) <= LIVE_GROUND_CONTACT_BAND_M then
            contacts = BOTH_CONTACTS
        elseif left_native < right_native then contacts = LEFT_CONTACT
        else contacts = RIGHT_CONTACT end
    elseif left_native ~= nil then contacts = LEFT_CONTACT
    else contacts = RIGHT_CONTACT end
    local ground = native_ground_z(record)
    local base = record.native_link_root_base
    local base_world = Matrix4x4.transform(Unit.world_pose(record.unit, 1), Vector3(base[1], base[2], base[3]))
    local actual_lift = Unit.world_position(record.visual, 1).z - base_world.z
    local poses = ground_pose_cache
    local worst, min_clearance
    for _, side in ipairs(contacts) do
        local lowest
        for _, point in ipairs(profile[side]) do
            local z = 0
            for _, influence in ipairs(point) do
                local name = influence[1]
                local pose = poses[name]
                if not pose then
                    pose = Unit.world_pose(record.visual, record.ground_contact_nodes[name])
                    poses[name] = pose
                end
                local world = Matrix4x4.transform(pose, Vector3(influence[3], influence[4], influence[5]))
                z = z + influence[2] * world.z
            end
            if lowest == nil or z < lowest then lowest = z end
        end
        local clearance = lowest - ground
        local required = actual_lift - clearance
        if worst == nil or required > worst then worst = required end
        if min_clearance == nil or clearance < min_clearance then min_clearance = clearance end
    end
    local sample = record.ground_sample_buffer or {}
    record.ground_sample_buffer = sample
    sample.required_lift_m, sample.contacts = worst, contacts
    record.ground_sample = sample
    record.ground_clearance_m = min_clearance
    record.ground_max_required_m = math.max(record.ground_max_required_m or 0, worst)
end

function M.sample_grounding(record)
    if not record.native_link or not alive(record.unit) or not alive(record.visual) then return true end
    if record.dead then record.ground_sample = nil; return true end
    local profile = record.ground_contact_profile
    if not profile then return false, "missing cooked plantar profile" end
    local v, q, m = Script.temp_count()
    local ok, err = pcall(sample_grounding_protected, record, profile)
    for name in pairs(ground_pose_cache) do ground_pose_cache[name] = nil end
    Script.set_temp_count(v, q, m)
    if not ok then record.ground_sample = nil end
    return ok, err
end

local function apply_live_grounding(record)
    -- The linked animation can overwrite the visual's local root between
    -- frames. Cache is the smoothing target, not evidence of its actual pose.
    local current_lift = record.live_root_lift_m or 0
    local actual_offset
    local base = record.native_link_root_base
    if base then
        actual_offset = Quaternion.rotate(Unit.world_rotation(record.unit, 1),
            Unit.local_position(record.visual, 1) - Vector3(base[1], base[2], base[3]))
    end
    local actual_lift = actual_offset and actual_offset.z or current_lift

    if record.dead then
        if current_lift > 0.0005 then set_live_root_lift(record, 0) end
        record.live_ground_contacts = nil
        return
    end

    -- Read-only after-scene sampling supplied actual current plantar geometry.
    -- Native animation may reset the root here; measurement remains numeric.
    local sample = record.ground_sample
    if not sample then
        if current_lift > 0.0005 then set_live_root_lift(record, current_lift) end
        return
    end
    record.live_ground_contacts = sample.contacts
    local worst = sample.required_lift_m
    local desired = 0
    if worst > LIVE_GROUND_TOLERANCE_M then
        desired = math.min(LIVE_GROUND_MAX_ROOT_LIFT_M, worst)
    end

    local target = current_lift
    if desired > current_lift then
        target = current_lift + (desired - current_lift) * LIVE_GROUND_ATTACK
    elseif desired == 0 or desired < current_lift - LIVE_GROUND_RELEASE_HYSTERESIS_M then
        target = current_lift + (desired - current_lift) * LIVE_GROUND_RELEASE
    end
    target = math.min(LIVE_GROUND_MAX_ROOT_LIFT_M, math.max(0, target))
    if desired == 0 and target < 0.0005 then target = 0 end

    local offset_error_sq = actual_offset and (actual_offset.x * actual_offset.x
        + actual_offset.y * actual_offset.y + (target - actual_lift) ^ 2) or 0
    if math.abs(target - current_lift) > 0.00005 or offset_error_sq > 0.00005 ^ 2 then
        set_live_root_lift(record, target)
    end
end

function M.ground_contact_profile(asset, family)
    return GROUND_CONTACTS[asset .. "_" .. family]
end

local function slot_is_weapon(extension, name)
    local inventory = extension and extension._inventory
    local metadata = inventory and inventory.slots and inventory.slots[name]
    -- Shields are a gameplay weapon/loadout surface even on builds where the
    -- slot metadata does not advertise is_weapon consistently.
    return name == "slot_shield" or (metadata ~= nil and metadata.is_weapon == true)
end

local function slot_visible(slot)
    return slot and slot.visible ~= false and slot.state ~= "unequipped"
end

local function hide_native_renderer_keep_weapons(record)
    if alive(record.unit) then
        -- TF2ExampleMod pattern: hide only this unit's own render objects.
        -- Loadout units are handled separately below so gameplay weapons stay.
        Unit.set_unit_objects_visibility(record.unit, false, false)
    end

    record.native_link_hidden_gear = record.native_link_hidden_gear or {}
    local restore_waiting_weapons = record.awaiting_visual_hidden == true
    local slots = record.extension and record.extension._slots or {}
    for name, slot in pairs(slots) do
        local weapon = slot_is_weapon(record.extension, name)

        if weapon then
            -- Match TF2ExampleMod's conservative rule: once the native-linked
            -- visual is ready, gameplay weapons remain owned by Darktide.
            -- Never force a ready weapon visible because that can override
            -- stowed/broken/mesh-state decisions. The only exception is a
            -- delayed asset load after hide_original_while_waiting() hid the
            -- whole slot; restore its current high-level visibility once.
            if restore_waiting_weapons then
                local should_show = slot_visible(slot)
                if alive(slot.unit) then
                    Unit.set_unit_visibility(slot.unit, should_show, true)
                end
                for _, attachment in pairs(slot.attachments or {}) do
                    if alive(attachment) then
                        Unit.set_unit_visibility(attachment, should_show, true)
                    end
                end
            end
        else
            if alive(slot.unit) then
                Unit.set_unit_visibility(slot.unit, false, true)
                record.native_link_hidden_gear[slot.unit] = true
            end
            for _, attachment in pairs(slot.attachments or {}) do
                if alive(attachment) then
                    Unit.set_unit_visibility(attachment, false, true)
                    record.native_link_hidden_gear[attachment] = true
                end
            end
        end
    end
end

local function restore_native_renderer(record)
    if alive(record.unit) then
        Unit.set_unit_objects_visibility(record.unit, true, false)
    end
    for unit in pairs(record.native_link_hidden_gear or {}) do
        if alive(unit) then Unit.set_unit_visibility(unit, true, true) end
    end
    record.native_link_hidden_gear = nil
end

local function required_node(unit, name, label)
    if not alive(unit) or not Unit.has_node(unit, name) then
        error(string.format("%s is missing required node %s", label or "unit", name))
    end
    return Unit.node(unit, name)
end

local function validate_source_chain(record)
    for _, pair in ipairs(CRITICAL_SOURCE_CHAINS) do
        local child_name, parent_name = pair[1], pair[2]
        -- Do not pcall(Unit.node): Stingray node lookup errors are engine-side
        -- and may bypass Lua protected mode. Probe with Unit.has_node first.
        local child = required_node(record.visual, child_name, "native-linked visual")
        local expected_parent = required_node(record.visual, parent_name, "native-linked visual")
        local actual_parent = Unit.scene_graph_parent(record.visual, child)
        if actual_parent ~= expected_parent then
            error(string.format(
                "retired direct-parent native asset detected: %s parent node %s, expected %s",
                child_name, tostring(actual_parent), parent_name
            ))
        end
    end
end

local function build_target_extra_pose_map(record, profile, direction_profile)
    if not profile or type(profile.joints) ~= "table" then
        error("native source-chain bridge is missing its preserved rig profile")
    end

    record.ground_sample = nil
    record.ground_contact_profile = GROUND_CONTACTS[record.asset.name .. "_" .. record.family]
    if not record.ground_contact_profile then error("missing cooked plantar profile") end
    record.ground_contact_nodes = {}
    for _, points in pairs(record.ground_contact_profile) do
        for _, point in ipairs(points) do
            for _, influence in ipairs(point) do
                local name = influence[1]
                if not Unit.has_node(record.visual, name) then error("missing plantar bone: " .. name) end
                record.ground_contact_nodes[name] = Unit.node(record.visual, name)
            end
        end
    end
    record.pose_nodes = {}
    for _, joint in ipairs(profile.joints) do
        local target_name = joint.target
        local source_name = "tb_" .. string.sub(target_name, 3)
        -- Unit.node on a missing name can be fatal at the engine boundary even
        -- inside pcall, so existence is always checked explicitly first.
        if Unit.has_node(record.unit, target_name) and Unit.has_node(record.visual, source_name) then
            local native_node = Unit.node(record.unit, target_name)
            local visual_node = Unit.node(record.visual, source_name)
            local parent_node = Unit.scene_graph_parent(record.visual, visual_node)
            if not parent_node then
                error("tb_* bridge node has no Source parent: " .. source_name)
            end
            local swing_transfer = LIVE_ARM_SWING_TRANSFER[target_name]
            local rest_local_elements
            local arm_policy
            if swing_transfer then
                -- Stingray Quaternion values are frame-temporary. Never retain
                -- Unit.local_rotation() directly in record.pose_nodes across
                -- frames; persist only numeric xyzw and the numeric authored
                -- bone axis, then rebuild everything numerically per frame.
                local rest_local_rotation = Unit.local_rotation(record.visual, visual_node)
                local rx, ry, rz, rw = Quaternion.to_elements(rest_local_rotation)
                rest_local_elements = { rx, ry, rz, rw }

                local axis = { 0, 1, 0 }
                local axis_child = LIVE_ARM_AXIS_CHILD[target_name]
                local offset
                if axis_child and Unit.has_node(record.visual, axis_child) then
                    -- Child local position is already expressed in this bone's
                    -- authored Source local frame.
                    offset = Unit.local_position(
                        record.visual, Unit.node(record.visual, axis_child)
                    )
                elseif target_name == "j_lefthand" or target_name == "j_righthand" then
                    -- A hand has no mapped child. Its own local translation is
                    -- the incoming forearm->hand segment expressed in the
                    -- forearm frame, so convert it into the hand rest-local
                    -- frame before using it as the axial-twist direction.
                    local incoming = Unit.local_position(record.visual, visual_node)
                    offset = Quaternion.rotate(Quaternion.inverse(rest_local_rotation), incoming)
                end
                if offset then
                    local length = math.sqrt(
                        offset.x * offset.x + offset.y * offset.y + offset.z * offset.z
                    )
                    if length > 1.0e-6 then
                        axis = { offset.x / length, offset.y / length, offset.z / length }
                    end
                end
                arm_policy = {
                    swing = swing_transfer,
                    swing_max_rad = LIVE_ARM_SWING_MAX_RAD[target_name],
                    twist = LIVE_ARM_TWIST_TRANSFER[target_name] or swing_transfer,
                    axis = axis,
                }
            end
            record.pose_nodes[#record.pose_nodes + 1] = {
                native_node, visual_node, parent_node, joint.correction, target_name, source_name,
                rest_local_elements, arm_policy,
            }
        end
    end

    if #record.pose_nodes == 0 then
        error("native source-chain bridge found no mapped tb_* joints")
    end

    -- Build relative metadata for armed poses/hands and anatomical calibration
    -- for unarmed upper arms/forearms only after all mapped rows exist.
    local pose_by_visual_node = {}
    for _, row in ipairs(record.pose_nodes) do
        pose_by_visual_node[row[2]] = row
    end
    for _, row in ipairs(record.pose_nodes) do
        if row[8] then
            local parent_row = pose_by_visual_node[row[3]]
            if not parent_row then
                error("live arm bridge is missing mapped Source parent for " .. tostring(row[6]))
            end
            if not parent_row[4] or not row[4] then
                error("live arm bridge is missing static correction for " .. tostring(row[6]))
            end
            row.arm_parent_native_node = parent_row[1]
            row.arm_native_rest_relative = M.native_rest_relative_from_source(
                row[7], parent_row[4], row[4]
            )
            if not row.arm_native_rest_relative then
                error("live arm bridge could not reconstruct native relative rest for "
                    .. tostring(row[6]))
            end
            if LIVE_ARM_AXIS_CHILD[row[5]] then
                local native_axis = direction_profile and direction_profile[row[5]]
                if not native_axis then
                    error("missing shipped native anatomical axis for " .. tostring(row[5]))
                end
                row.arm_axis_correction = M.calibrate_arm_axis_correction(
                    row[4], row[8].axis, native_axis
                )
            end
            row.arm_prepared = M.prepare_arm_rotation(row[7], row[4],
                row.arm_native_rest_relative, row.arm_axis_correction)
        end
    end

    -- Do not build an endpoint-chasing arm solver. The second user game test
    -- showed that a native hand pivot can sit outside the authored Teletubby arm
    -- reach envelope, and even a small hand-node residual can require a visibly
    -- bad shoulder/elbow pose. Preserve the Source arm chain and rotations.
    record.arm_reach = nil

    -- Store only numeric root coordinates across frames; Stingray Vector3
    -- values are frame-temporary just like Quaternion values.
    local root = Unit.local_position(record.visual, 1)
    record.native_link_root_base = { root.x, root.y, root.z }
    record.live_root_lift_m = 0
    record.live_root_max_lift_m = 0
    record.live_ground_contacts = nil
end

-- Targeted two-bone arm reach was retired after the second 0.3.0 game test.
-- Keep the compatibility diagnostic fields at zero instead of reintroducing
-- endpoint chasing. Native/source hand distance remains available separately.
function M.spec(family, name)
    local family_specs = SPECS[family]
    return family_specs and family_specs[name] or nil
end

function M.logical_id(family, name)
    local spec = M.spec(family, name)
    return spec and ("Teletubbies:" .. spec.id) or nil
end

function M.all_specs()
    local out = {}
    for _, family in ipairs({ "poxwalker", "guard" }) do
        for _, name in ipairs({ "po", "dipsy", "laalaa", "tinkywinky" }) do
            out[#out + 1] = SPECS[family][name]
        end
    end
    return out
end

function M.has_wielded_ranged(record)
    local extension = record and record.extension
    local slot = extension and extension._slots and extension._slots.slot_ranged_weapon
    local metadata = extension and extension._inventory and extension._inventory.slots
        and extension._inventory.slots.slot_ranged_weapon
    return record ~= nil and not record.dead and not record.native_weapons_hidden_by_flow
        and metadata ~= nil and metadata.is_weapon == true
        and slot ~= nil and slot.state == "wielded" and slot.visible ~= false and alive(slot.unit)
end

function M.has_visible_arm_weapon(record, side)
    if record.native_weapons_hidden_by_flow then return false end
    local extension = record.extension
    local inventory = extension and extension._inventory and extension._inventory.slots
    for name, slot in pairs(extension and extension._slots or {}) do
        local metadata = inventory and inventory[name]
        if metadata and metadata.is_weapon and slot.state == "wielded"
                and slot.visible ~= false and alive(slot.unit) then
            if not side then return true end
            local node = slot.item_data and slot.item_data.wielded_attach_node
            local text = tostring(node or "")
            local known = text:find("left", 1, true) or text:find("right", 1, true)
            -- The native item attachment identifies the occupied hand. Unknown
            -- attachment metadata conservatively retains both armed policies.
            if not known or text:find(side, 1, true) then return true end
        end
    end
    return false
end

local function update_pose_protected(record)
    -- Rotation-only form of the already validated 0.2.8 Source-preserved
    -- retarget. Local translations/bone lengths remain authored, while the
    -- native carriers continue to own root/ragdoll translation.
    local ranged = M.has_wielded_ranged(record)
    local left_armed, right_armed
    record.ranged_rotation_active = ranged
    record.arm_direction_active = false
    for _, joint in ipairs(record.pose_nodes) do
        local q = joint[4]
        if q then
            local corpse_cache
            local native_rotation, parent_rotation
            local unchanged = false
            if record.dead then
                corpse_cache = joint.corpse_cache or {}
                joint.corpse_cache = corpse_cache
                native_rotation = Unit.world_rotation(record.unit, joint[1])
                parent_rotation = Unit.world_rotation(record.visual, joint[3])
                local nx, ny, nz, nw = Quaternion.to_elements(native_rotation)
                local px, py, pz, pw = Quaternion.to_elements(parent_rotation)
                local x, y, z, w = Quaternion.to_elements(Unit.local_rotation(record.visual, joint[2]))
                unchanged = nx == corpse_cache.nx and ny == corpse_cache.ny
                    and nz == corpse_cache.nz and nw == corpse_cache.nw
                    and px == corpse_cache.px and py == corpse_cache.py
                    and pz == corpse_cache.pz and pw == corpse_cache.pw
                    and x == corpse_cache.x and y == corpse_cache.y
                    and z == corpse_cache.z and w == corpse_cache.w
                corpse_cache.nx, corpse_cache.ny, corpse_cache.nz, corpse_cache.nw = nx, ny, nz, nw
                corpse_cache.px, corpse_cache.py, corpse_cache.pz, corpse_cache.pw = px, py, pz, pw
            else
                joint.corpse_cache = nil
            end
            if not unchanged then
            local rest_local_elements, arm_policy = joint[7], joint[8]
            local local_rotation

            -- Inventory is stable during this synchronous pose write. Read it
            -- at most once per side here; re-read afresh on every update.
            local free_arm = false
            if not record.dead and joint.arm_axis_correction then
                if ranged then
                    free_arm = true
                elseif joint[5]:find("left", 1, true) then
                    if left_armed == nil then left_armed = M.has_visible_arm_weapon(record, "left") end
                    free_arm = not left_armed
                else
                    if right_armed == nil then right_armed = M.has_visible_arm_weapon(record, "right") end
                    free_arm = not right_armed
                end
            end
            if free_arm then
                record.arm_direction_active = true
                local px, py, pz, pw = Quaternion.to_elements(
                    Unit.world_rotation(record.visual, joint[3]))
                local nx, ny, nz, nw = Quaternion.to_elements(
                    Unit.world_rotation(record.unit, joint[1]))
                local directed = M.retarget_arm_direction(rest_local_elements,
                    elements(px, py, pz, pw), elements(nx, ny, nz, nw), joint.arm_axis_correction,
                    arm_policy.axis, ranged and 0 or arm_policy.twist, ranged, joint.arm_prepared)
                local_rotation = Quaternion.from_elements(
                    directed[1], directed[2], directed[3], directed[4])
            elseif not record.dead and not ranged and rest_local_elements and arm_policy
                    and joint.arm_parent_native_node and joint.arm_native_rest_relative then
                -- Live arms use the native mapped-parent->child RELATIVE
                -- animation delta. This prevents parent morphology
                -- softening from being reintroduced as compensating
                -- forearm/hand local rotation.
                local native_relative = Quaternion.multiply(
                    Quaternion.inverse(
                        Unit.world_rotation(record.unit, joint.arm_parent_native_node)
                    ),
                    Unit.world_rotation(record.unit, joint[1])
                )
                local nx, ny, nz, nw = Quaternion.to_elements(native_relative)
                local softened = M.retarget_relative_arm_rotation(
                    rest_local_elements,
                    q,
                    joint.arm_native_rest_relative,
                    elements(nx, ny, nz, nw),
                    arm_policy, joint.arm_prepared
                )
                local_rotation = Quaternion.from_elements(
                    softened[1], softened[2], softened[3], softened[4]
                )
            else
                -- Non-arm live joints and all ragdoll/dead joints retain the
                -- proven static world-basis mapping.
                local correction = Quaternion.from_elements(q[1], q[2], q[3], q[4])
                local desired = Quaternion.multiply(
                    native_rotation or Unit.world_rotation(record.unit, joint[1]), correction
                )
                parent_rotation = parent_rotation or Unit.world_rotation(record.visual, joint[3])
                local_rotation = Quaternion.multiply(
                    Quaternion.inverse(parent_rotation), desired
                )
            end

            Unit.set_local_rotation(record.visual, joint[2], local_rotation)
            if corpse_cache then
                corpse_cache.x, corpse_cache.y, corpse_cache.z, corpse_cache.w =
                    Quaternion.to_elements(local_rotation)
            end
            end
        end
    end

    -- D4 severing hides independent renderer groups. Never scale a
    -- Source joint: head/neck weights also influence the retained torso.

    -- Unarmed limb directions are anatomical; hands and armed live poses
    -- retain relative gesture transfer. Corpses retain their original path.
    -- All Source translations, scales and hierarchy remain authored.
    apply_live_grounding(record)

    record.arm_reach_last_error_m = 0
    record.arm_reach_last_deficit_m = 0
    record.arm_reach_max_deficit_m = 0
    record.arm_reach_unreachable_frames = 0
end

function M.update_pose(record)
    if not record.native_link or not alive(record.unit) or not alive(record.visual) then
        return false, "native source-chain bridge has no live unit pair"
    end
    if not record.pose_nodes then
        return false, "native source-chain bridge has no mapped pose nodes"
    end

    local vectors, quaternions, matrices = Script.temp_count()
    scratch_used, scratch_active = 0, true
    local ok, err = pcall(update_pose_protected, record)
    scratch_active = false
    Script.set_temp_count(vectors, quaternions, matrices)

    if not ok then return false, tostring(err) end
    return true
end

function M.pose_error_summary(records)
    local result = {
        visuals = 0,
        mapped_joints = 0,
        max_hand_m = 0,
        max_head_m = 0,
        max_foot_m = 0,
        max_arm_reach_error_m = 0,
        max_arm_reach_deficit_m = 0,
        unreachable_arm_frames = 0,
    }

    for _, record in pairs(records or {}) do
        if record.native_link and alive(record.unit) and alive(record.visual) and record.pose_nodes then
            result.visuals = result.visuals + 1
            result.max_arm_reach_error_m = math.max(
                result.max_arm_reach_error_m, record.arm_reach_last_error_m or 0
            )
            result.max_arm_reach_deficit_m = math.max(
                result.max_arm_reach_deficit_m, record.arm_reach_max_deficit_m or 0
            )
            result.unreachable_arm_frames = result.unreachable_arm_frames
                + (record.arm_reach_unreachable_frames or 0)
            for _, joint in ipairs(record.pose_nodes) do
                local target = joint[5]
                local distance = Vector3.distance(
                    Unit.world_position(record.unit, joint[1]),
                    Unit.world_position(record.visual, joint[2])
                )
                result.mapped_joints = result.mapped_joints + 1
                if target == "j_lefthand" or target == "j_righthand" then
                    result.max_hand_m = math.max(result.max_hand_m, distance)
                elseif target == "j_head" then
                    result.max_head_m = math.max(result.max_head_m, distance)
                elseif target == "j_leftfoot" or target == "j_rightfoot"
                    or target == "j_lefttoebase" or target == "j_righttoebase" then
                    result.max_foot_m = math.max(result.max_foot_m, distance)
                end
            end
        end
    end

    return result
end

function M.pose_error_rows(records, limit)
    local rows = {}

    for _, record in pairs(records or {}) do
        if record.native_link and alive(record.unit) and alive(record.visual) and record.pose_nodes then
            local row = {
                breed = tostring(record.extension and record.extension._breed_name or "unknown"),
                variant = tostring(record.asset and record.asset.name or "unknown"),
                hand_m = 0,
                head_m = 0,
                foot_m = 0,
                arm_reach_error_m = record.arm_reach_last_error_m or 0,
                arm_reach_deficit_m = record.arm_reach_max_deficit_m or 0,
                unreachable_arm_frames = record.arm_reach_unreachable_frames or 0,
            }

            for _, joint in ipairs(record.pose_nodes) do
                local target = joint[5]
                local distance = Vector3.distance(
                    Unit.world_position(record.unit, joint[1]),
                    Unit.world_position(record.visual, joint[2])
                )
                if target == "j_lefthand" or target == "j_righthand" then
                    row.hand_m = math.max(row.hand_m, distance)
                elseif target == "j_head" then
                    row.head_m = math.max(row.head_m, distance)
                elseif target == "j_leftfoot" or target == "j_rightfoot"
                    or target == "j_lefttoebase" or target == "j_righttoebase" then
                    row.foot_m = math.max(row.foot_m, distance)
                end
            end

            row.sort_m = math.max(
                row.hand_m, row.head_m, row.foot_m,
                row.arm_reach_error_m, row.arm_reach_deficit_m
            )
            rows[#rows + 1] = row
        end
    end

    table.sort(rows, function(a, b) return a.sort_m > b.sort_m end)

    local requested = tonumber(limit) or 8
    local count = math.min(#rows, math.max(1, math.floor(requested)))
    local out = {}
    for index = 1, count do out[index] = rows[index] end
    return out
end

function M.registered(api)
    if not api or type(api.get_asset) ~= "function" then return false end
    for _, spec in ipairs(M.all_specs()) do
        local asset = api.get_asset("Teletubbies:" .. spec.id)
        if not asset then return false end
    end
    return true
end

function M.spawn(record, context)
    local spec = M.spec(record.family, record.asset.name)
    if not spec or not context.native_asset_ready(spec) then return false, "native asset is not ready" end
    if not alive(record.unit) or alive(record.visual) then return false, "invalid spawn state" end

    local unit
    local ok, err = pcall(function()
        unit = World.spawn_unit_ex(record.world, spec.resource, nil, Unit.world_pose(record.unit, 1))
        if not alive(unit) then error("World.spawn_unit_ex returned no native-linked visual") end

        record.visual = unit
        record.native_link = true
        record.native_link_spec = spec
        record.scale = 1
        record.dead = false

        World.link_unit(record.world, unit, 1, record.unit, 1, World.LINK_MODE_NODE_NAME)
        pcall(Unit.set_permutation_for_materials, unit, "HAVE_WOUNDS", false, true)

        -- Refuse the old direct-parent 0.3.0 asset instead of showing detached
        -- limbs. Then establish the Source-chain rotation bridge before the
        -- replacement becomes visible.
        validate_source_chain(record)
        build_target_extra_pose_map(record, context.pose_profile, context.arm_direction_profile)
        local bridge_ok, bridge_err = M.update_pose(record)
        if not bridge_ok then
            error("initial native source-chain bridge failed: " .. tostring(bridge_err))
        end

        -- Do not expose the original human renderer even for one visible frame.
        hide_native_renderer_keep_weapons(record)

        -- Keep the single Fade owner on the authoritative native minion. This
        -- preserves the stability fix from 0.2.25 while avoiding a second Fade
        -- registration for the replacement.
        if context.suppress_native_fade then context.suppress_native_fade(record) end

        if context.wound_system then context.wound_system.initialize_record(record) end

        record.outline_dirty = true
        if context.safe_sync_outline then
            context.safe_sync_outline(record, context.get_outline_system and context.get_outline_system() or nil, false)
        end
    end)

    if not ok then
        if alive(unit) then pcall(World.destroy_unit, record.world, unit) end
        record.visual = nil
        record.native_link = nil
        record.native_link_spec = nil
        record.native_link_root_base = nil
        record.live_ground_contacts = nil
        record.live_root_lift_m = nil
        record.live_root_max_lift_m = nil
        pcall(restore_native_renderer, record)
        if context.restore_native_fade then pcall(context.restore_native_fade, record) end
        return false, tostring(err)
    end

    return true
end

function M.refresh_native_visibility(record)
    if not record.native_link then return false end
    local ok = pcall(hide_native_renderer_keep_weapons, record)
    return ok
end

function M.restore(record)
    if not record.native_link then return false end
    local ok = pcall(restore_native_renderer, record)
    return ok
end

function M.destroy(record, context, restore)
    if not record.native_link then return false end

    if context.restore_native_fade then pcall(context.restore_native_fade, record) end
    if context.wound_system then context.wound_system.clear_record(record) end
    if restore then pcall(restore_native_renderer, record) end

    if alive(record.visual) then
        pcall(World.unlink_unit, record.world, record.visual, false)
        pcall(World.destroy_unit, record.world, record.visual)
    end

    record.visual = nil
    record.native_link = nil
    record.native_link_spec = nil
    record.native_link_hidden_gear = nil
    record.pose_nodes = nil
    record.ground_sample = nil
    record.ground_contact_profile = nil
    record.ground_contact_nodes = nil
    record.arm_reach = nil
    record.native_link_root_base = nil
    record.live_ground_contacts = nil
    record.live_root_lift_m = nil
    record.live_root_max_lift_m = nil
    record.arm_reach_last_error_m = nil
    record.arm_reach_last_deficit_m = nil
    record.arm_reach_max_error_m = nil
    record.arm_reach_max_deficit_m = nil
    record.arm_reach_unreachable_frames = nil
    record.outline_layers = nil
    record.outline_color_key = nil
    record.native_outline_fallback = nil
    record.outline_dirty = true
    return true
end

function M.relink_after_native_wound(record)
    if not record.native_link or not alive(record.visual) or not alive(record.unit) then return false end
    World.link_unit(record.world, record.visual, 1, record.unit, 1, World.LINK_MODE_NODE_NAME)
    pcall(Unit.set_permutation_for_materials, record.visual, "HAVE_WOUNDS", false, true)
    local ok = M.update_pose(record)
    -- Wound application may also refresh native mesh visibility. Re-hide the
    -- authoritative body/gear before returning to the engine/render loop.
    if ok then hide_native_renderer_keep_weapons(record) end
    return ok == true
end

return M
