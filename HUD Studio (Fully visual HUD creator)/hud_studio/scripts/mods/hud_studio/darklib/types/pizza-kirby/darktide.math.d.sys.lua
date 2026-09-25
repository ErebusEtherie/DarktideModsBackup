---@meta

math = {}

math._name = "Math"
math.nan = "nan"
math.half_pi = "1.5707963267949"
math.pi = "3.1415926535898"
math.huge = "inf"
math.two_pi = "6.2831853071796"
math.inverse_sqrt_2 = "0.70710678118655"

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.polar_to_cartesian(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.cartesian_to_polar(arg0, arg1) end

---@param arg0 unknown
---@return any
function math.circular_to_square_coordinates(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@return any
function math.point_is_inside_2d_triangle(arg0, arg1, arg2, arg3) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.point_is_inside_aabb(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.point_in_sphere(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@return any
function math.box_overlap_box(arg0, arg1, arg2, arg3) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@param arg4 unknown
---@param arg5 unknown
---@param arg6 unknown
---@return any
function math.box_overlap_point_radius(arg0, arg1, arg2, arg3, arg4, arg5, arg6) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.point_is_inside_2d_box(arg0, arg1, arg2) end

---@param arg0 unknown
---@return any
function math.mod_two_pi(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.random_array_entry(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.random_range(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.round_to_closest_multiple_toward_zero(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.round_to_closest_multiple(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.round_down_with_precision(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.round_with_precision(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@param arg4 unknown
---@param arg5 unknown
---@param arg6 unknown
---@return any
function math.sirp(arg0, arg1, arg2, arg3, arg4, arg5, arg6) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.radian_lerp(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@param arg4 unknown
---@return any
function math.auto_lerp(arg0, arg1, arg2, arg3, arg4) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.lerp_clamped(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.ilerp_no_clamp(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.normalize_01(arg0, arg1, arg2) end

---@param arg0 unknown
---@return any
function math.sign(arg0) end

---@param arg0 unknown
---@return any
function math.radians_to_degrees(arg0) end

---@param arg0 unknown
---@return any
function math.degrees_to_radians(arg0) end

---@param arg0 unknown
---@return any
function math.is_nan(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@return any
function math.angle(arg0, arg1, arg2, arg3) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.lerp(arg0, arg1, arg2) end

---@param ... unknown
---@return any
function math.is_valid(...) end

---@param arg0 unknown
---@return any
function math.is_uuid(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.smoothstep(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.clamp(arg0, arg1, arg2) end

---@param arg0 unknown
---@return any
function math.round(arg0) end

---@param arg0 unknown
---@return any
function math.clamp01(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.ilerp(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@return any
function math.get_uniformly_random_point_inside_sector(arg0, arg1, arg2, arg3) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.move_towards(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.quat_rotate_towards(arg0, arg1, arg2) end

---@param arg0 unknown
---@return any
function math.get_median_value(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.quat_angle(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2? unknown
---@return any
function math.approximately_equal(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.index_wrapper(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@param arg4 unknown
---@param arg5 unknown
---@return any
function math.distance_3d(arg0, arg1, arg2, arg3, arg4, arg5) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@return any
function math.distance_2d(arg0, arg1, arg2, arg3) end

---@param arg0 unknown
---@return any
function math.random_seed(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@param arg4 unknown
---@return any
function math.get_uniformly_random_point_inside_sector_seeded(arg0, arg1, arg2, arg3, arg4) end

---@return any
function math.uuid() end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function math.normalize_modulus(arg0, arg1) end

---@param ... unknown
---@return any
function math.ray_box_intersection(...) end

---@param ... unknown
---@return any
function math.ray_box_intersection_and_calculate_normal(...) end

---@param ... unknown
---@return any
function math.point_in_box(...) end

---@param ... unknown
---@return any
function math.box_in_frustum(...) end

---@param ... unknown
---@return any
function math.box_intersects_frustum(...) end

---@param ... unknown
---@return any
function math.merge_boxes(...) end

---@param ... unknown
---@return any
function math.next_random(...) end

---@param ... unknown
---@return any
function math.calculate_perlin_value(...) end

---@param ... unknown
---@return any
function math.calculate_perlin_value_N(...) end

---@param arg0 unknown
---@return any
function math.ease_in_out_cubic(arg0) end

---@param arg0 unknown
---@return any
function math.ease_in_out_quart(arg0) end

---@param arg0 unknown
---@return any
function math.ease_out_elastic(arg0) end

---@param arg0 unknown
---@return any
function math.ease_in_out_bounce(arg0) end

---@param arg0 unknown
---@return any
function math.ease_out_bounce(arg0) end

---@param arg0 unknown
---@return any
function math.bounce(arg0) end

---@param arg0 unknown
---@return any
function math.ease_pulse(arg0) end

---@param arg0 unknown
---@return any
function math.ease_in_quad(arg0) end

---@param arg0 unknown
---@return any
function math.ease_out_quad(arg0) end

---@param arg0 unknown
---@return any
function math.ease_quad(arg0) end

---@param arg0 unknown
---@return any
function math.easeOutCubic(arg0) end

---@param arg0 unknown
---@return any
function math.easeInCubic(arg0) end

---@param arg0 unknown
---@return any
function math.easeCubic(arg0) end

---@param arg0 unknown
---@return any
function math.ease_out_exp(arg0) end

---@param arg0 unknown
---@return any
function math.ease_in_exp(arg0) end

---@param arg0 unknown
---@return any
function math.ease_exp(arg0) end

---@param arg0 unknown
---@return any
function math.ease_in_out_sine(arg0) end

---@param arg0 unknown
---@return any
function math.ease_in_sine(arg0) end

---@param arg0 unknown
---@return any
function math.ease_sine(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@param arg4 unknown
---@return any
function math.remap(arg0, arg1, arg2, arg3, arg4) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@param arg4 unknown
---@return any
function math.catmullrom(arg0, arg1, arg2, arg3, arg4) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.closest_point_on_sphere(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function math.closest_position(arg0, arg1, arg2) end

---@generic Number: number
---@param x Number
---@return Number
---@nodiscard
function math.abs(x) end

---@param x number
---@return number
---@nodiscard
function math.acos(x) end

---@param x number
---@return number
---@nodiscard
function math.asin(x) end

---@param y  number
---@param x? number
---@return number
---@nodiscard
function math.atan(y, x) end

---@version <5.2

---@param y number
---@param x number
---@return number
---@nodiscard
function math.atan2(y, x) end

---@param x number
---@return integer
---@nodiscard
function math.ceil(x) end

---@param x number
---@return number
---@nodiscard
function math.cos(x) end

---@version <5.2

---@param x number
---@return number
---@nodiscard
function math.cosh(x) end

---@param x number
---@return number
---@nodiscard
function math.deg(x) end

---@param x number
---@return number
---@nodiscard
function math.exp(x) end

---@param x number
---@return integer
---@nodiscard
function math.floor(x) end

---@param x number
---@param y number
---@return number
---@nodiscard
function math.fmod(x, y) end

---@version <5.2, >5.5

---@param x number
---@return number m
---@return number e
---@nodiscard
function math.frexp(x) end

---@version <5.2, >5.5

---@param m number
---@param e number
---@return number
---@nodiscard
function math.ldexp(m, e) end

---@param x     number
---@param base? integer
---@return number
---@nodiscard
function math.log(x, base) end

---@version <5.1

---@param x number
---@return number
---@nodiscard
function math.log10(x) end

---@generic Number: number
---@param x Number
---@param ... Number
---@return Number
---@nodiscard
function math.max(x, ...) end

---@generic Number: number
---@param x Number
---@param ... Number
---@return Number
---@nodiscard
function math.min(x, ...) end

---@param x number
---@return integer
---@return number
---@nodiscard
function math.modf(x) end

---@version <5.2

---@param x number
---@param y number
---@return number
---@nodiscard
function math.pow(x, y) end

---@param x number
---@return number
---@nodiscard
function math.rad(x) end

---@overload fun():number
---@overload fun(m: integer):integer
---@param m integer
---@param n integer
---@return integer
---@nodiscard
function math.random(m, n) end

---@param x? integer
---@param y? integer
function math.randomseed(x, y) end

---@param x number
---@return number
---@nodiscard
function math.sin(x) end

---@version <5.2

---@param x number
---@return number
---@nodiscard
function math.sinh(x) end

---@param x number
---@return number
---@nodiscard
function math.sqrt(x) end

---@param x number
---@return number
---@nodiscard
function math.tan(x) end

---@version <5.2

---@param x number
---@return number
---@nodiscard
function math.tanh(x) end

---@version >5.3

---@param x any
---@return integer?
---@nodiscard
function math.tointeger(x) end

---@version >5.3

---@param x any
---@return

---@nodiscard
function math.type(x) end

---@version >5.3

---@param m integer
---@param n integer
---@return boolean
---@nodiscard
function math.ult(m, n) end
