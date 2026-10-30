local mod = get_mod("strikemap")

local SHARED_PATH = "strikemap/scripts/mods/strikemap/strikemap_shared"
local Shared = mod._strikemap_shared or mod:io_dofile(SHARED_PATH)

mod._strikemap_shared = Shared

-- DMF passes every string through string.format: write literal percent signs
-- as %%.
local loc = {
	mod_name = {
		en = "Strikemap",
		["zh-cn"] = "战术雷达地图",
	},
	mod_description = {
		en = "A live minimap built from each mission's real floor plan, with teammates, enemies, pickups, "
			.. "objectives and pings. Every run is saved as a Mission Debrief you can replay.",
		["zh-cn"] = "基于每张任务真实地形的实时小地图，显示队友、敌人、拾取物、任务目标和标记。每局对局都会保存为可回放的任务复盘。",
	},

	-- Slider units
	unit_px = { en = "px", ["zh-cn"] = "像素" },
	unit_percent = { en = "%%", ["zh-cn"] = "%%" },
	unit_metres = { en = "m", ["zh-cn"] = "米" },
	unit_seconds = { en = "s", ["zh-cn"] = "秒" },

	-- -------------------------------------------------------------------
	-- Tabs and groups
	-- -------------------------------------------------------------------
	tab_map = { en = "Map", ["zh-cn"] = "地图" },
	tab_enemies = { en = "Enemies", ["zh-cn"] = "敌人" },
	tab_enemy_types = { en = "Enemy Types", ["zh-cn"] = "敌人种类" },
	tab_allies = { en = "Allies", ["zh-cn"] = "队友" },
	tab_items = { en = "Pickups", ["zh-cn"] = "拾取物" },
	tab_debrief = { en = "Mission Debrief", ["zh-cn"] = "任务复盘" },
	tab_performance = { en = "Performance", ["zh-cn"] = "性能" },
	tab_keybinds = { en = "Controls", ["zh-cn"] = "快捷键" },
	tab_advanced = { en = "Advanced", ["zh-cn"] = "高级" },

	grp_map_layout = { en = "Position & Size", ["zh-cn"] = "位置与大小" },
	grp_map_look = { en = "Look", ["zh-cn"] = "外观" },
	grp_map_view = { en = "View", ["zh-cn"] = "视图" },
	grp_map_objectives = { en = "Objectives & Routes", ["zh-cn"] = "任务目标与路线" },
	grp_fullmap = { en = "Full-Screen Map", ["zh-cn"] = "全屏地图" },
	grp_enemy_categories = { en = "Enemy Markers", ["zh-cn"] = "敌人标记" },
	grp_types_monster = { en = "Monsters & Bosses", ["zh-cn"] = "巨兽与首领" },
	grp_types_special = { en = "Specialists", ["zh-cn"] = "特殊敌人" },
	grp_types_elite = { en = "Elites", ["zh-cn"] = "精英敌人" },
	grp_types_horde = { en = "Horde & Roamers", ["zh-cn"] = "杂兵与游荡者" },
	grp_items_stations = { en = "Medicae", ["zh-cn"] = "医疗站" },
	grp_items_supplies = { en = "Ammo, Grenades & Stimms", ["zh-cn"] = "弹药、手雷与兴奋剂" },
	grp_items_loot = { en = "Loot & Collectibles", ["zh-cn"] = "战利品与收集品" },

	-- -------------------------------------------------------------------
	-- Map
	-- -------------------------------------------------------------------
	enable_minimap = { en = "Show Minimap", ["zh-cn"] = "显示小地图" },
	enable_minimap_tooltip = {
		en = "Turns the corner minimap on or off for good. The full-screen map and Mission Debrief keep working while it is off.",
		["zh-cn"] = "长期开启或关闭角落小地图。关闭时全屏地图和任务复盘仍可使用。",
	},
	map_corner = { en = "Position", ["zh-cn"] = "位置" },
	map_corner_tooltip = {
		en = "Where the minimap sits on screen. Use the offsets to fine-tune it.",
		["zh-cn"] = "小地图在屏幕上的位置，可用偏移微调。",
	},
	corner_top_right = { en = "Top Right", ["zh-cn"] = "右上角" },
	corner_top_left = { en = "Top Left", ["zh-cn"] = "左上角" },
	corner_top_center = { en = "Top Centre", ["zh-cn"] = "顶部居中" },
	corner_bottom_right = { en = "Bottom Right", ["zh-cn"] = "右下角" },
	corner_bottom_left = { en = "Bottom Left", ["zh-cn"] = "左下角" },
	corner_bottom_center = { en = "Bottom Centre", ["zh-cn"] = "底部居中" },
	corner_center = { en = "Screen Centre", ["zh-cn"] = "屏幕中央" },
	map_size = { en = "Size", ["zh-cn"] = "大小" },
	map_size_tooltip = {
		en = "Width and height of the minimap, measured at 1080p.",
		["zh-cn"] = "小地图的宽高（以1080P为基准）。",
	},
	map_offset_x = { en = "Horizontal Offset", ["zh-cn"] = "水平偏移" },
	map_offset_x_tooltip = {
		en = "Moves the minimap left (negative) or right (positive) from its position. The map never leaves the screen.",
		["zh-cn"] = "从所选位置向左（负值）或向右（正值）移动小地图，地图不会移出屏幕。",
	},
	map_offset_y = { en = "Vertical Offset", ["zh-cn"] = "垂直偏移" },
	map_offset_y_tooltip = {
		en = "Moves the minimap up (negative) or down (positive) from its position. The map never leaves the screen.",
		["zh-cn"] = "从所选位置向上（负值）或向下（正值）移动小地图，地图不会移出屏幕。",
	},
	map_theme = { en = "Frame", ["zh-cn"] = "边框样式" },
	map_theme_tooltip = {
		en = "Square and Round: a framed panel. Square (Thin) and Round (Thin): a hairline frame. Frameless: a round map on a soft dark halo.",
		["zh-cn"] = "方形与圆形：带边框的面板。方形（细框）与圆形（细框）：细线边框。无边框：柔和暗晕上的圆形地图。",
	},
	theme_terminal = { en = "Square", ["zh-cn"] = "方形" },
	theme_round = { en = "Round", ["zh-cn"] = "圆形" },
	theme_clean = { en = "Square (Thin)", ["zh-cn"] = "方形（细框）" },
	theme_clean_circle = { en = "Round (Thin)", ["zh-cn"] = "圆形（细框）" },
	theme_ghost = { en = "Frameless", ["zh-cn"] = "无边框" },
	floor_style = { en = "Floor Style", ["zh-cn"] = "地面样式" },
	floor_style_tooltip = {
		en = "Solid: the floor you are on is filled, with crisp walls; other floors show faintly. Outlines: walls only, over a light tint.",
		["zh-cn"] = "实心：你所在楼层填充并带清晰墙线，其他楼层淡化显示。轮廓：仅墙线，底色很浅。",
	},
	floor_style_tactical = { en = "Solid", ["zh-cn"] = "实心" },
	floor_style_classic = { en = "Outlines", ["zh-cn"] = "轮廓" },
	map_opacity = { en = "Background Opacity", ["zh-cn"] = "背景不透明度" },
	map_opacity_tooltip = {
		en = "How dark the panel behind the map is.",
		["zh-cn"] = "地图后方面板的深浅。",
	},
	map_contents_opacity = { en = "Map Opacity", ["zh-cn"] = "地图不透明度" },
	map_contents_opacity_tooltip = {
		en = "Fades everything on the minimap: floor, walls, markers and text. Lower it to use the map as a see-through overlay.",
		["zh-cn"] = "淡化小地图上的一切：地面、墙体、标记和文字。调低后可作为半透明叠加层使用。",
	},
	map_palette = { en = "Colours", ["zh-cn"] = "配色" },
	map_palette_tooltip = {
		en = "The map's colours: floor, walls and the space between. Custom opens three colour pickers.",
		["zh-cn"] = "地图配色：地面、墙体与空白区域。自定义会打开三个取色器。",
	},
	palette_slate = { en = "Slate", ["zh-cn"] = "板岩" },
	palette_stone = { en = "Stone", ["zh-cn"] = "石灰" },
	palette_green = { en = "Cogitator Green", ["zh-cn"] = "机魂绿" },
	palette_amber = { en = "Amber", ["zh-cn"] = "琥珀" },
	palette_mono = { en = "Mono", ["zh-cn"] = "单色" },
	palette_custom = { en = "Custom", ["zh-cn"] = "自定义" },
	palette_floor = { en = "Floor", ["zh-cn"] = "地面" },
	palette_floor_tooltip = { en = "Colour of the floor you are on.", ["zh-cn"] = "你所在楼层的地面颜色。" },
	palette_wall = { en = "Walls", ["zh-cn"] = "墙体" },
	palette_wall_tooltip = { en = "Colour of walls, ledges and stairs.", ["zh-cn"] = "墙体、边缘与楼梯的颜色。" },
	palette_void = { en = "Background", ["zh-cn"] = "背景" },
	palette_void_tooltip = { en = "Colour of the panel behind the floor plan.", ["zh-cn"] = "平面图后方面板的颜色。" },
	show_edge_fade = { en = "Darkened Edge", ["zh-cn"] = "边缘压暗" },
	show_edge_fade_tooltip = {
		en = "Darkens the rim of the map slightly. Cosmetic.",
		["zh-cn"] = "轻微压暗地图边缘，仅为装饰。",
	},
	show_scanner_sweep = { en = "Radar Sweep", ["zh-cn"] = "雷达扫描线" },
	show_scanner_sweep_tooltip = {
		en = "A thin rotating sweep line over the map. Cosmetic.",
		["zh-cn"] = "地图上一条细的旋转扫描线，仅为装饰。",
	},
	rotate_with_camera = { en = "Rotate With Camera", ["zh-cn"] = "跟随镜头旋转" },
	rotate_with_camera_tooltip = {
		en = "On: the direction you face is always up. Off: north is always up and your arrow turns instead.",
		["zh-cn"] = "开启：你面朝的方向始终朝上。关闭：北方始终朝上，由箭头转向。",
	},
	map_zoom = { en = "Zoom", ["zh-cn"] = "缩放" },
	map_zoom_tooltip = {
		en = "How many metres the minimap covers from edge to edge. The zoom keys change this during a mission.",
		["zh-cn"] = "小地图从一边到另一边覆盖的米数。任务中可用缩放快捷键调整。",
	},
	floor_below = { en = "Floors Below You", ["zh-cn"] = "下方楼层" },
	floor_below_tooltip = {
		en = "The map always shows the floor you are on. Nearest: the floor directly below shows as a faint shape where yours does not cover it. All: every floor down to the range below, fading with depth. Off: your floor only. Floors above you are never drawn; markers up there get an arrow.",
		["zh-cn"] = "地图始终显示你所在的楼层。最近：正下方的楼层在你楼层未覆盖处以淡色显示。全部：向下显示到设定范围内的所有楼层，越深越淡。关闭：仅显示你的楼层。上方楼层不会绘制，其上的标记带有箭头。",
	},
	floor_below_nearest = { en = "Nearest", ["zh-cn"] = "最近" },
	floor_below_all = { en = "All", ["zh-cn"] = "全部" },
	floor_below_off = { en = "Off", ["zh-cn"] = "关闭" },
	floors_below = { en = "Range Below", ["zh-cn"] = "下方范围" },
	floors_below_tooltip = {
		en = "With All: floors more than this far below you are hidden.",
		["zh-cn"] = "选择“全部”时：低于你超过该距离的楼层将被隐藏。",
	},
	follow_spectated = { en = "Follow Spectated Teammate", ["zh-cn"] = "跟随观战队友" },
	follow_spectated_tooltip = {
		en = "While you are dead, the minimap follows whoever the camera is watching.",
		["zh-cn"] = "阵亡时，小地图跟随镜头正在观看的队友。",
	},
	show_when_no_map = { en = "Show Without Floor Plan", ["zh-cn"] = "无地形时仍显示" },
	show_when_no_map_tooltip = {
		en = "A few missions have no floor plan yet (including Spillway). On: the minimap still shows teammates, enemies and objectives there. Off: it hides.",
		["zh-cn"] = "少数任务暂无地形（包括泄洪道）。开启：仍显示队友、敌人和任务目标。关闭：隐藏小地图。",
	},
	integrate_objectives = { en = "Objectives Under The Map", ["zh-cn"] = "任务目标并入地图" },
	integrate_objectives_tooltip = {
		en = "Shows the objective list attached to the minimap and hides the game's own objective tracker so they never overlap.",
		["zh-cn"] = "将任务目标列表附在小地图旁，并隐藏游戏自带的目标栏，避免重叠。",
	},
	show_objectives = { en = "Objective Markers", ["zh-cn"] = "任务目标标记" },
	show_objectives_tooltip = {
		en = "Shows the game's objective markers on the map.",
		["zh-cn"] = "在地图上显示游戏的任务目标标记。",
	},
	objective_style = { en = "Marker", ["zh-cn"] = "标记" },
	objective_style_tooltip = {
		en = "A diamond map symbol or the game's objective icon.",
		["zh-cn"] = "菱形地图符号或游戏原版目标图标。",
	},
	objective_color = { en = "Colour", ["zh-cn"] = "颜色" },
	objective_color_tooltip = { en = "Colour of objective markers.", ["zh-cn"] = "任务目标标记的颜色。" },
	show_live_gates = { en = "Doors & Barriers", ["zh-cn"] = "门与屏障" },
	show_live_gates_tooltip = {
		en = "Draws closed doors and sealed paths as barriers, with a short pulse when one opens or locks.",
		["zh-cn"] = "将关闭的门和封锁的通道绘制为屏障，开启或锁定时短暂闪烁。",
	},
	show_tactical_updates = { en = "Objective Alerts", ["zh-cn"] = "目标提示" },
	show_tactical_updates_tooltip = {
		en = "Briefly highlights an area on the map when a new objective opens or extraction becomes available.",
		["zh-cn"] = "新目标开启或撤离点可用时，在地图上短暂高亮该区域。",
	},
	fullmap_rotate = { en = "Rotate With Camera", ["zh-cn"] = "跟随镜头旋转" },
	fullmap_rotate_tooltip = {
		en = "On: the full-screen map turns to face your heading. Off: north stays up.",
		["zh-cn"] = "开启：全屏地图随你的朝向旋转。关闭：北方保持朝上。",
	},
	perf_fullmap_fidelity = { en = "Detail", ["zh-cn"] = "细节" },
	perf_fullmap_fidelity_tooltip = {
		en = "High adds shadows and surface shading to the full-screen map. Low is much cheaper on large missions.",
		["zh-cn"] = "高：全屏地图带阴影和表面明暗。低：大型任务中开销更低。",
	},
	perf_quality_high = { en = "High", ["zh-cn"] = "高" },
	perf_quality_low = { en = "Low", ["zh-cn"] = "低" },
	perf_quality_off = { en = "Off", ["zh-cn"] = "关闭" },

	-- -------------------------------------------------------------------
	-- Enemies
	-- -------------------------------------------------------------------
	marker_visibility_mode = { en = "Show Enemies", ["zh-cn"] = "敌人显示方式" },
	marker_visibility_mode_tooltip = {
		en = "Sensor: specialists and monsters always show in range (the game announces them anyway), anything within 12 m shows, the rest needs a squad member to see it. Squad Sight: only what you or a teammate can see. Your Sight: only what you can see. Everything: every enemy in range, through walls.",
		["zh-cn"] = "感应：范围内的特殊敌人和巨兽始终显示（游戏本身也会提示它们），12米内的一切都显示，其余需要小队成员看到。小队视野：仅显示你或队友能看到的。自身视野：仅显示你能看到的。全部：显示范围内所有敌人，包括墙后。",
	},
	marker_visibility_sensor = { en = "Sensor", ["zh-cn"] = "感应" },
	marker_visibility_team_los = { en = "Squad Sight", ["zh-cn"] = "小队视野" },
	marker_visibility_self_los = { en = "Your Sight", ["zh-cn"] = "自身视野" },
	marker_visibility_all = { en = "Everything", ["zh-cn"] = "全部" },
	sight_memory = { en = "Remember Spotted Enemies", ["zh-cn"] = "记住已发现的敌人" },
	sight_memory_tooltip = {
		en = "How long an enemy stays on the map after it goes out of sight. It fades out over this time. Squad Sight and Your Sight only.",
		["zh-cn"] = "敌人离开视野后在地图上保留多久，并在此期间渐隐。仅适用于小队视野和自身视野。",
	},
	perf_enemy_scan_range = { en = "Detection Range", ["zh-cn"] = "探测范围" },
	perf_enemy_scan_range_tooltip = {
		en = "How far around you enemies are tracked. A shorter range is cheaper during big hordes.",
		["zh-cn"] = "追踪你周围敌人的距离。范围越短，大型尸潮时开销越低。",
	},
	show_sight_cones = { en = "View Wedge", ["zh-cn"] = "视野扇形" },
	show_sight_cones_tooltip = {
		en = "A soft wedge showing which way you are looking. Hidden with Everything.",
		["zh-cn"] = "以柔和扇形显示你的朝向。选择“全部”时隐藏。",
	},
	show_offscreen_threats = { en = "Pin Threats To The Edge", ["zh-cn"] = "威胁固定在边缘" },
	show_offscreen_threats_tooltip = {
		en = "Monsters and specialists that are detected but outside the minimap sit on its edge with a chevron pointing their way.",
		["zh-cn"] = "已探测到但在小地图外的巨兽和特殊敌人显示在边缘，附带指向它们的箭头。",
	},
	show_special_tags = { en = "Name New Specialists", ["zh-cn"] = "标注新出现的特殊敌人" },
	show_special_tags_tooltip = {
		en = "A specialist or monster shows its name above its marker for a couple of seconds when it is first detected.",
		["zh-cn"] = "特殊敌人或巨兽首次被探测到时，标记上方会显示其名称数秒。",
	},
	show_edge_alerts = { en = "Edge Alerts", ["zh-cn"] = "边缘警报" },
	show_edge_alerts_tooltip = {
		en = "A newly detected threat pinned to the edge pulses for a few seconds, so something behind you is hard to miss.",
		["zh-cn"] = "新探测到并固定在边缘的威胁会闪烁数秒，让你不会错过身后的威胁。",
	},
	show_hazards = { en = "Daemonhost Wake Ring", ["zh-cn"] = "恶魔宿主唤醒范围" },
	show_hazards_tooltip = {
		en = "A dashed ring around a sleeping daemonhost at the distance where it starts to stir. Read from the game when possible; otherwise the radius below is used.",
		["zh-cn"] = "沉睡的恶魔宿主周围显示虚线环，标出它开始躁动的距离。尽可能从游戏读取，否则使用下方半径。",
	},
	hazard_radius = { en = "Ring Radius", ["zh-cn"] = "范围半径" },
	hazard_radius_tooltip = {
		en = "Used when the game's own wake distance cannot be read.",
		["zh-cn"] = "无法从游戏读取唤醒距离时使用。",
	},
	horde_style = { en = "Horde", ["zh-cn"] = "杂兵显示" },
	horde_style_tooltip = {
		en = "Blobs: the horde shows as soft shapes, denser where there are more of them, so a wave reads as a wave. Dots: one marker per enemy.",
		["zh-cn"] = "团块：杂兵显示为柔和的色块，越密集越明显，一波敌潮一目了然。圆点：每个敌人一个标记。",
	},
	horde_style_blobs = { en = "Blobs", ["zh-cn"] = "团块" },
	horde_style_dots = { en = "Dots", ["zh-cn"] = "圆点" },
	show_height_arrows = { en = "Height Arrows", ["zh-cn"] = "高度箭头" },
	show_height_arrows_tooltip = {
		en = "Adds a small up or down arrow to markers on another floor.",
		["zh-cn"] = "为不在同一楼层的标记添加向上或向下的小箭头。",
	},
	pulse_new_threats = { en = "Pulse New Threats", ["zh-cn"] = "新威胁闪烁" },
	pulse_new_threats_tooltip = {
		en = "Specialists, monsters and bosses flash a ring when they first appear on the map.",
		["zh-cn"] = "特殊敌人、巨兽和首领首次出现在地图上时闪烁一个圆环。",
	},
	show_monsters = { en = "Monsters & Bosses", ["zh-cn"] = "巨兽与首领" },
	show_monsters_tooltip = {
		en = "Monstrosities, captains, daemonhosts and bosses.",
		["zh-cn"] = "巨兽、连长、恶魔宿主与首领。",
	},
	show_specials = { en = "Specialists", ["zh-cn"] = "特殊敌人" },
	show_specials_tooltip = {
		en = "Trappers, hounds, mutants, snipers, bombers, flamers, Poxbursters and ritualists.",
		["zh-cn"] = "陷阱手、猎犬、变种人、狙击手、轰炸者、火焰兵、自爆感染者和仪式师。",
	},
	show_elites = { en = "Elites", ["zh-cn"] = "精英敌人" },
	show_elites_tooltip = {
		en = "Crushers, Bulwarks, Reapers, ragers, gunners, shotgunners, maulers and the like.",
		["zh-cn"] = "粉碎者、盾卫、收割者、狂战士、炮手、霰弹兵、重锤兵等。",
	},
	show_horde = { en = "Horde & Roamers", ["zh-cn"] = "杂兵与游荡者" },
	show_horde_tooltip = {
		en = "Everything else: poxwalkers, Groaners, stalkers, shooters, bruisers and vanguards.",
		["zh-cn"] = "其余敌人：瘟疫行尸、呻吟者、潜行者、步枪兵、格斗兵和先锋。",
	},
	monster_icon = { en = "Marker", ["zh-cn"] = "标记" },
	special_icon = { en = "Marker", ["zh-cn"] = "标记" },
	elite_icon = { en = "Marker", ["zh-cn"] = "标记" },
	horde_icon = { en = "Marker", ["zh-cn"] = "标记" },
	monster_icon_tooltip = { en = "Icon or shape for this group.", ["zh-cn"] = "该类敌人的图标或形状。" },
	special_icon_tooltip = { en = "Icon or shape for this group.", ["zh-cn"] = "该类敌人的图标或形状。" },
	elite_icon_tooltip = { en = "Icon or shape for this group.", ["zh-cn"] = "该类敌人的图标或形状。" },
	horde_icon_tooltip = { en = "Icon or shape for this group.", ["zh-cn"] = "该类敌人的图标或形状。" },
	monster_color = { en = "Colour", ["zh-cn"] = "颜色" },
	special_color = { en = "Colour", ["zh-cn"] = "颜色" },
	elite_color = { en = "Colour", ["zh-cn"] = "颜色" },
	horde_color = { en = "Colour", ["zh-cn"] = "颜色" },
	monster_color_tooltip = { en = "Colour for this group.", ["zh-cn"] = "该类敌人的颜色。" },
	special_color_tooltip = { en = "Colour for this group.", ["zh-cn"] = "该类敌人的颜色。" },
	elite_color_tooltip = { en = "Colour for this group.", ["zh-cn"] = "该类敌人的颜色。" },
	horde_color_tooltip = { en = "Colour for this group.", ["zh-cn"] = "该类敌人的颜色。" },
	monster_scale = { en = "Size", ["zh-cn"] = "大小" },
	special_scale = { en = "Size", ["zh-cn"] = "大小" },
	elite_scale = { en = "Size", ["zh-cn"] = "大小" },
	horde_scale = { en = "Size", ["zh-cn"] = "大小" },
	monster_scale_tooltip = { en = "Marker size for this group.", ["zh-cn"] = "该类敌人的标记大小。" },
	special_scale_tooltip = { en = "Marker size for this group.", ["zh-cn"] = "该类敌人的标记大小。" },
	elite_scale_tooltip = { en = "Marker size for this group.", ["zh-cn"] = "该类敌人的标记大小。" },
	horde_scale_tooltip = { en = "Marker size for this group.", ["zh-cn"] = "该类敌人的标记大小。" },

	enemy_type_overrides = { en = "Per-Enemy Styles", ["zh-cn"] = "按敌人单独设置样式" },
	enemy_type_overrides_tooltip = {
		en = "Give individual enemies their own marker, colour and size. Enemies you leave unticked keep their group's style from the Enemies tab.",
		["zh-cn"] = "为个别敌人单独设置标记、颜色和大小。未勾选的敌人沿用“敌人”页中所属类别的样式。",
	},
	enemy_type_toggle_tooltip = {
		en = "Use a custom style for this enemy. Event and mutator variants (Maelstrom mutants, Hunting Grounds hounds and so on) use it too.",
		["zh-cn"] = "为该敌人使用自定义样式。活动与变异版本（大漩涡变种人、狩猎场猎犬等）同样适用。",
	},
	enemy_type_icon_tooltip = { en = "Icon or shape for this enemy.", ["zh-cn"] = "该敌人的图标或形状。" },
	enemy_type_color_tooltip = { en = "Colour for this enemy.", ["zh-cn"] = "该敌人的颜色。" },
	enemy_type_scale_tooltip = {
		en = "Size compared with its group (100%% is normal).",
		["zh-cn"] = "相对于所属类别的大小（100%%为默认）。",
	},

	style_enemy_priority = { en = "Priority Icon", ["zh-cn"] = "高危图标" },
	style_enemy = { en = "Enemy Icon", ["zh-cn"] = "敌人图标" },
	style_skull = { en = "Skull", ["zh-cn"] = "骷髅" },
	style_icon = { en = "Game Icon", ["zh-cn"] = "游戏图标" },
	style_class_icon = { en = "Class Icon", ["zh-cn"] = "职业图标" },
	style_dot = { en = "Dot", ["zh-cn"] = "圆点" },
	style_diamond = { en = "Diamond", ["zh-cn"] = "菱形" },
	style_cross = { en = "Cross", ["zh-cn"] = "十字" },
	style_ring = { en = "Ring", ["zh-cn"] = "圆环" },
	style_square = { en = "Square", ["zh-cn"] = "方形" },
	style_triangle = { en = "Triangle", ["zh-cn"] = "三角形" },
	style_boss = { en = "Heavy Disc", ["zh-cn"] = "重型圆盘" },

	-- -------------------------------------------------------------------
	-- Allies
	-- -------------------------------------------------------------------
	show_teammates = { en = "Teammates", ["zh-cn"] = "队友" },
	show_teammates_tooltip = {
		en = "Shows your teammates. Anyone off the map sits on its edge.",
		["zh-cn"] = "显示你的队友，超出地图的队友显示在边缘。",
	},
	ally_style = { en = "Marker", ["zh-cn"] = "标记" },
	ally_style_tooltip = {
		en = "Class Icon shows each teammate's class symbol. The shapes are simpler alternatives.",
		["zh-cn"] = "职业图标显示每位队友的职业符号，其余形状更简洁。",
	},
	ally_color_mode = { en = "Colours", ["zh-cn"] = "颜色" },
	ally_color_mode_tooltip = {
		en = "Player Colours match the game's party colours. One Colour uses the colour you pick.",
		["zh-cn"] = "玩家颜色：与游戏队伍颜色一致。单一颜色：使用你选择的颜色。",
	},
	ally_color_mode_slot = { en = "Player Colours", ["zh-cn"] = "玩家颜色" },
	ally_color_mode_fixed = { en = "One Colour", ["zh-cn"] = "单一颜色" },
	ally_color = { en = "Colour", ["zh-cn"] = "颜色" },
	ally_color_tooltip = { en = "Colour for every teammate.", ["zh-cn"] = "所有队友的颜色。" },
	show_ally_health = { en = "Health Rings", ["zh-cn"] = "血量环" },
	show_ally_health_tooltip = {
		en = "A ring around each teammate shows their health.",
		["zh-cn"] = "每位队友周围的圆环显示其血量。",
	},
	show_ally_facing = { en = "Facing Arrows", ["zh-cn"] = "朝向箭头" },
	show_ally_facing_tooltip = {
		en = "A small arrow shows which way each teammate is facing.",
		["zh-cn"] = "小箭头显示每位队友的朝向。",
	},
	show_ally_distress = { en = "Downed Alert", ["zh-cn"] = "倒地警示" },
	show_ally_distress_tooltip = {
		en = "Red rings pulse from a teammate who needs help: down, netted, pounced, grabbed or hanging.",
		["zh-cn"] = "队友需要救援（倒地、被网住、被扑倒、被抓住或悬挂）时发出红色脉冲圆环。",
	},
	show_rescue_tethers = { en = "Rescue Tethers", ["zh-cn"] = "救援连线" },
	show_rescue_tethers_tooltip = {
		en = "A dashed line from a disabled teammate to whatever has them: the trapper, hound, mutant or daemonhost.",
		["zh-cn"] = "从被控制的队友到控制者（陷阱手、猎犬、变种人或恶魔宿主）的虚线。",
	},
	show_coherency = { en = "Coherency Ring", ["zh-cn"] = "凝聚力范围" },
	show_coherency_tooltip = {
		en = "A faint dashed ring at the game's coherency radius around you. Teammates outside it get a dashed ring of their own.",
		["zh-cn"] = "以游戏的凝聚力半径在你周围显示淡虚线环。范围外的队友标记也变为虚线环。",
	},
	coherency_radius = { en = "Radius", ["zh-cn"] = "半径" },
	coherency_radius_tooltip = {
		en = "Used when the game does not report its own coherency radius.",
		["zh-cn"] = "游戏未提供凝聚力半径时使用。",
	},
	show_ally_badges = { en = "Carried Items", ["zh-cn"] = "携带物品" },
	show_ally_badges_tooltip = {
		en = "Small badges for grimoires, scriptures, batteries and other objective items a teammate is carrying.",
		["zh-cn"] = "队友携带魔法书、圣典、电池等任务物品时显示小徽章。",
	},
	show_ally_names = { en = "Names", ["zh-cn"] = "名字" },
	show_ally_names_tooltip = {
		en = "Shows each teammate's name under their marker.",
		["zh-cn"] = "在队友标记下方显示名字。",
	},
	show_companions = { en = "Companions", ["zh-cn"] = "伙伴" },
	show_companions_tooltip = {
		en = "Shows Arbites cyber-mastiffs and other companions, in their owner's colour when known.",
		["zh-cn"] = "显示执法者机械獒犬等伙伴，已知主人时使用主人的颜色。",
	},
	companions_color = { en = "Colour", ["zh-cn"] = "颜色" },
	companions_color_tooltip = {
		en = "Used when a companion's owner is unknown.",
		["zh-cn"] = "无法识别伙伴主人时使用的颜色。",
	},
	show_player_pings = { en = "Pings", ["zh-cn"] = "玩家标记" },
	show_player_pings_tooltip = {
		en = "Shows pings as pulsing rings in the pinging player's colour, with an icon for pinged items.",
		["zh-cn"] = "以标记者颜色的脉冲圆环显示标记，被标记的物品附带图标。",
	},

	grp_respawn = { en = "Respawns", ["zh-cn"] = "重生" },
	show_respawn = { en = "Respawn Point", ["zh-cn"] = "重生点" },
	show_respawn_tooltip = {
		en = "While a teammate (or you) is dead, marks the beacon they will come back to, with the seconds left: the first beacon more than 25 m along the route past the furthest-forward living player, exactly as the game picks it. A second line says how far that lead player must fall back for the earlier beacon to be chosen instead (shown faintly), or warns when they are about to push it to the next one. The label turns red when the game will post guards there (40 m or more past the furthest point the team has reached).",
		["zh-cn"] = "队友（或你）阵亡时，标出他们将要重生的信标及剩余秒数：沿路线超过最前方存活玩家25米以上的第一个信标，与游戏的选择完全一致。第二行说明领头玩家需后退多少米才会改选前一个信标（淡色显示），或在即将把重生点推到下一个信标时发出提醒。若游戏会在那里布置守卫（超过队伍到达的最远点40米以上），标签变为红色。",
	},
	show_all_beacons = { en = "Show Every Beacon", ["zh-cn"] = "显示所有重生信标" },
	show_all_beacons_tooltip = {
		en = "Faint markers at every respawn beacon in the mission.",
		["zh-cn"] = "以淡色标出任务中的每个重生信标。",
	},
	respawn_color = { en = "Colour", ["zh-cn"] = "颜色" },
	respawn_color_tooltip = { en = "Colour of respawn markers.", ["zh-cn"] = "重生标记的颜色。" },

	-- -------------------------------------------------------------------
	-- Pickups
	-- -------------------------------------------------------------------
	pickup_style = { en = "Marker Style", ["zh-cn"] = "标记样式" },
	pickup_style_tooltip = {
		en = "Symbols: small map symbols, one shape per item type. Game Icons: the game's own pickup icons.",
		["zh-cn"] = "符号：小型地图符号，每类物品一种形状。游戏图标：使用游戏自带的拾取图标。",
	},
	pickup_style_symbols = { en = "Symbols", ["zh-cn"] = "符号" },
	pickup_style_icons = { en = "Game Icons", ["zh-cn"] = "游戏图标" },
	show_medicae = { en = "Medicae Stations", ["zh-cn"] = "医疗站" },
	show_medicae_tooltip = { en = "Shows medicae stations.", ["zh-cn"] = "显示医疗站。" },
	medicae_style = { en = "Marker", ["zh-cn"] = "标记" },
	medicae_style_tooltip = { en = "A plain cross or the game's health icon.", ["zh-cn"] = "简洁十字或游戏血量图标。" },
	medicae_color = { en = "Colour", ["zh-cn"] = "颜色" },
	medicae_color_tooltip = { en = "Colour of medicae markers.", ["zh-cn"] = "医疗站标记的颜色。" },
	show_medicae_charges = { en = "Charges Left", ["zh-cn"] = "剩余次数" },
	show_medicae_charges_tooltip = {
		en = "Shows how many charges each station has left.",
		["zh-cn"] = "显示每个医疗站剩余的使用次数。",
	},
	show_ammo_pickups = { en = "Ammo", ["zh-cn"] = "弹药" },
	show_ammo_pickups_tooltip = { en = "Small and large ammo pickups.", ["zh-cn"] = "大小弹药拾取物。" },
	ammo_pickups_color = { en = "Colour", ["zh-cn"] = "颜色" },
	ammo_pickups_color_tooltip = { en = "Colour of ammo icons.", ["zh-cn"] = "弹药图标的颜色。" },
	show_grenades = { en = "Grenades", ["zh-cn"] = "手雷" },
	show_grenades_tooltip = { en = "Grenade pickups.", ["zh-cn"] = "手雷拾取物。" },
	grenades_color = { en = "Colour", ["zh-cn"] = "颜色" },
	grenades_color_tooltip = { en = "Colour of grenade icons.", ["zh-cn"] = "手雷图标的颜色。" },
	show_ammo_crates = { en = "Ammo Crates", ["zh-cn"] = "弹药箱" },
	show_ammo_crates_tooltip = {
		en = "Ammo crates, carried or placed.",
		["zh-cn"] = "可携带或已放置的弹药箱。",
	},
	ammo_crates_color = { en = "Colour", ["zh-cn"] = "颜色" },
	ammo_crates_color_tooltip = { en = "Colour of ammo crate icons.", ["zh-cn"] = "弹药箱图标的颜色。" },
	show_med_crates = { en = "Medical Crates", ["zh-cn"] = "医疗箱" },
	show_med_crates_tooltip = {
		en = "Medical crates, carried or placed.",
		["zh-cn"] = "可携带或已放置的医疗箱。",
	},
	med_crates_color = { en = "Colour", ["zh-cn"] = "颜色" },
	med_crates_color_tooltip = { en = "Colour of medical crate icons.", ["zh-cn"] = "医疗箱图标的颜色。" },
	show_stimms = { en = "Stimms", ["zh-cn"] = "兴奋剂" },
	show_stimms_tooltip = {
		en = "Stimm pickups, each with its own icon.",
		["zh-cn"] = "兴奋剂拾取物，各有专属图标。",
	},
	stimms_color_mode = { en = "Colours", ["zh-cn"] = "颜色" },
	stimms_color_mode_tooltip = {
		en = "Each stimm in its own colour, or all of them in one colour.",
		["zh-cn"] = "每种兴奋剂各用其颜色，或全部使用同一颜色。",
	},
	stimm_color_by_type = { en = "By Type", ["zh-cn"] = "按种类" },
	stimm_color_custom = { en = "One Colour", ["zh-cn"] = "单一颜色" },
	stimms_color = { en = "Colour", ["zh-cn"] = "颜色" },
	stimms_color_tooltip = { en = "Colour for every stimm.", ["zh-cn"] = "所有兴奋剂的颜色。" },
	show_supplies = { en = "Containers", ["zh-cn"] = "补给箱" },
	show_supplies_tooltip = {
		en = "Unopened loot containers, shown as small squares.",
		["zh-cn"] = "未开启的补给箱，以小方块显示。",
	},
	supplies_color = { en = "Colour", ["zh-cn"] = "颜色" },
	supplies_color_tooltip = { en = "Colour of container markers.", ["zh-cn"] = "补给箱标记的颜色。" },
	show_books = { en = "Grimoires & Scriptures", ["zh-cn"] = "魔法书与圣典" },
	show_books_tooltip = {
		en = "Side-objective books. The marker goes away once a book is picked up.",
		["zh-cn"] = "支线任务书本，拾取后标记消失。",
	},
	books_color = { en = "Colour", ["zh-cn"] = "颜色" },
	books_color_tooltip = { en = "Colour of book markers.", ["zh-cn"] = "书本标记的颜色。" },
	show_idols = { en = "Heretic Idols", ["zh-cn"] = "异端神像" },
	show_idols_tooltip = {
		en = "Destructible heretic idols. The marker goes away once an idol is destroyed.",
		["zh-cn"] = "可破坏的异端神像，摧毁后标记消失。",
	},
	idols_color = { en = "Colour", ["zh-cn"] = "颜色" },
	idols_color_tooltip = { en = "Colour of idol markers.", ["zh-cn"] = "神像标记的颜色。" },
	show_materials = { en = "Crafting Materials & Other", ["zh-cn"] = "制作材料及其他" },
	show_materials_tooltip = {
		en = "Plasteel, diamantine and anything that fits no other group. Off by default because there are a lot of them.",
		["zh-cn"] = "塑钢、金刚石及其他未分类物品。数量很多，默认关闭。",
	},
	materials_color = { en = "Colour", ["zh-cn"] = "颜色" },
	materials_color_tooltip = { en = "Colour of these markers.", ["zh-cn"] = "这些标记的颜色。" },

	-- -------------------------------------------------------------------
	-- Mission Debrief
	-- -------------------------------------------------------------------
	report_view_title = { en = "Mission Debrief", ["zh-cn"] = "任务复盘" },
	record_reports = { en = "Record Missions", ["zh-cn"] = "记录任务" },
	record_reports_tooltip = {
		en = "Saves each run (routes, downs, deaths, rescues, fights and squad stats) so you can replay it in the Mission Debrief.",
		["zh-cn"] = "保存每局对局（路线、倒地、阵亡、救援、交战和小队数据），可在任务复盘中回放。",
	},
	record_psykhanium = { en = "Include Psykhanium", ["zh-cn"] = "包括灵能室" },
	record_psykhanium_tooltip = {
		en = "Also saves Psykhanium and Mortis Trials sessions.",
		["zh-cn"] = "同时保存灵能室与殉道者试炼。",
	},
	auto_open_report = { en = "Open After Each Mission", ["zh-cn"] = "任务结束后打开" },
	auto_open_report_tooltip = {
		en = "Opens the Mission Debrief on the end-of-mission screen and plays the run back.",
		["zh-cn"] = "在任务结算界面打开任务复盘并回放本局。",
	},
	auto_replay_speed = { en = "Replay Speed", ["zh-cn"] = "回放速度" },
	auto_replay_speed_tooltip = {
		en = "Speed of that automatic replay. You can change it any time on the timeline.",
		["zh-cn"] = "自动回放的速度，可随时在时间轴上调整。",
	},
	replay_speed_4 = { en = "4x", ["zh-cn"] = "4倍" },
	replay_speed_8 = { en = "8x", ["zh-cn"] = "8倍" },
	replay_speed_16 = { en = "16x", ["zh-cn"] = "16倍" },
	replay_speed_32 = { en = "32x", ["zh-cn"] = "32倍" },
	replay_speed_64 = { en = "64x", ["zh-cn"] = "64倍" },
	feed_stream_replay = { en = "Events Appear As They Happen", ["zh-cn"] = "事件按时间出现" },
	feed_stream_replay_tooltip = {
		en = "During a replay, the event list only shows what has happened so far. Off: the full list is always shown.",
		["zh-cn"] = "回放时事件列表只显示已发生的事件。关闭：始终显示完整列表。",
	},
	perf_combat_tracking = { en = "Detailed Combat Stats", ["zh-cn"] = "详细战斗数据" },
	perf_combat_tracking_tooltip = {
		en = "Records weakspot and critical hit rates and damage per player. Runs on every hit, so turning it off helps in big hordes. Kills, routes and downs are still recorded.",
		["zh-cn"] = "记录弱点率、暴击率和每位玩家的伤害。每次命中都会运行，关闭可减轻大型尸潮时的开销。击杀、路线和倒地仍会记录。",
	},
	perf_report_autosave = { en = "Autosave", ["zh-cn"] = "自动保存" },
	perf_report_autosave_tooltip = {
		en = "How often the current run is saved during a mission, in case the game crashes. It is always saved at the end.",
		["zh-cn"] = "任务中保存当前对局的频率，以防游戏崩溃。任务结束时总会保存。",
	},
	perf_autosave_30 = { en = "Every 30 s", ["zh-cn"] = "每30秒" },
	perf_autosave_60 = { en = "Every 60 s", ["zh-cn"] = "每60秒" },
	perf_autosave_end = { en = "Only At The End", ["zh-cn"] = "仅在结束时" },
	perf_debrief_tri_budget = { en = "Map Detail", ["zh-cn"] = "地图细节" },
	perf_debrief_tri_budget_tooltip = {
		en = "How much of the floor plan the Mission Debrief draws. Only affects the Debrief screen.",
		["zh-cn"] = "任务复盘绘制的地形量，仅影响复盘界面。",
	},
	perf_tris_3000 = { en = "Low", ["zh-cn"] = "低" },
	perf_tris_6000 = { en = "Medium", ["zh-cn"] = "中" },
	perf_tris_12000 = { en = "High", ["zh-cn"] = "高" },
	perf_debrief_heat_cell = { en = "Heatmap Detail", ["zh-cn"] = "热力图细节" },
	perf_debrief_heat_cell_tooltip = {
		en = "Fine uses 4 m cells, Coarse 8 m cells. Coarse is lighter on very long runs.",
		["zh-cn"] = "精细为4米格，粗略为8米格。超长对局时粗略更轻量。",
	},
	perf_heat_fine = { en = "Fine", ["zh-cn"] = "精细" },
	perf_heat_coarse = { en = "Coarse", ["zh-cn"] = "粗略" },

	-- -------------------------------------------------------------------
	-- Performance
	-- -------------------------------------------------------------------
	perf_enemy_tick = { en = "Enemy Update Rate", ["zh-cn"] = "敌人刷新频率" },
	perf_enemy_tick_tooltip = {
		en = "How often enemy positions and sight are refreshed. Slower is cheaper; markers move a little less smoothly. The map itself always updates every frame.",
		["zh-cn"] = "刷新敌人位置与视野的频率。越慢开销越低，标记移动略不流畅。地图本身始终逐帧更新。",
	},
	perf_tick_fast = { en = "Fast (0.15 s)", ["zh-cn"] = "快（0.15秒）" },
	perf_tick_balanced = { en = "Balanced (0.25 s)", ["zh-cn"] = "均衡（0.25秒）" },
	perf_tick_relaxed = { en = "Relaxed (0.4 s)", ["zh-cn"] = "宽松（0.4秒）" },
	perf_horde_los = { en = "Horde Sight Checks", ["zh-cn"] = "杂兵视线检测" },
	perf_horde_los_tooltip = {
		en = "Cone only: horde enemies are shown if they are in a sight cone. Full checks also test walls for every horde enemy, which costs more in big waves. Other enemies always get full checks.",
		["zh-cn"] = "仅视锥：杂兵在视野扇形内即显示。完整检测还会为每个杂兵检测墙体遮挡，大型尸潮时开销更高。其他敌人始终进行完整检测。",
	},
	perf_los_cone = { en = "Cone Only", ["zh-cn"] = "仅视锥" },
	perf_los_raycast = { en = "Full Checks", ["zh-cn"] = "完整检测" },
	perf_map_tri_budget = { en = "Minimap Detail", ["zh-cn"] = "小地图细节" },
	perf_map_tri_budget_tooltip = {
		en = "Caps how much floor the minimap draws each frame. The area around you is always drawn first.",
		["zh-cn"] = "限制小地图每帧绘制的地面量，始终优先绘制你周围的区域。",
	},
	perf_tris_400 = { en = "Low", ["zh-cn"] = "低" },
	perf_tris_900 = { en = "Medium", ["zh-cn"] = "中" },
	perf_tris_1400 = { en = "High", ["zh-cn"] = "高" },
	perf_tris_unlimited = { en = "Unlimited", ["zh-cn"] = "无限制" },
	perf_effects_quality = { en = "Effects", ["zh-cn"] = "特效" },
	perf_effects_quality_tooltip = {
		en = "Quality of the soft lighting and frame effects. Low halves their cost; Off removes them. Never affects what the map shows.",
		["zh-cn"] = "柔光与边框特效的质量。低：开销减半；关闭：移除。不影响地图显示的内容。",
	},
	perf_ally_status_rate = { en = "Teammate Status Rate", ["zh-cn"] = "队友状态刷新频率" },
	perf_ally_status_rate_tooltip = {
		en = "How often teammate health and carried items are re-read. Positions and facing always update every frame.",
		["zh-cn"] = "重新读取队友血量和携带物品的频率。位置和朝向始终逐帧更新。",
	},
	perf_status_every_frame = { en = "Every Frame", ["zh-cn"] = "逐帧" },
	perf_status_10hz = { en = "10 Per Second", ["zh-cn"] = "每秒10次" },
	perf_status_4hz = { en = "4 Per Second", ["zh-cn"] = "每秒4次" },
	performance_report = { en = "Diagnostics", ["zh-cn"] = "诊断" },
	performance_report_tooltip = {
		en = "Writes what the mod is doing and how long each job takes to mods/strikemap/strikemap_diag.txt. Attach that file to bug reports.",
		["zh-cn"] = "将模组当前状态和各项任务耗时写入 mods/strikemap/strikemap_diag.txt。提交问题时请附上该文件。",
	},
	performance_report_button = { en = "Write Diagnostics File", ["zh-cn"] = "写入诊断文件" },
	performance_report_written = {
		en = "Strikemap: diagnostics saved to mods/strikemap/strikemap_diag.txt",
		["zh-cn"] = "战术雷达：诊断已保存至 mods/strikemap/strikemap_diag.txt",
	},
	performance_report_failed = {
		en = "Strikemap: could not write the diagnostics file",
		["zh-cn"] = "战术雷达：无法写入诊断文件",
	},

	-- -------------------------------------------------------------------
	-- Controls
	-- -------------------------------------------------------------------
	kb_toggle_strikemap = { en = "Show / Hide Minimap", ["zh-cn"] = "显示/隐藏小地图" },
	kb_toggle_strikemap_tooltip = {
		en = "Hides or shows the minimap for this session. In the full-screen map it changes the view angle; in the Debrief it changes the layer.",
		["zh-cn"] = "本次游戏中隐藏或显示小地图。在全屏地图中切换视角；在复盘中切换图层。",
	},
	kb_toggle_fullmap = { en = "Full-Screen Map", ["zh-cn"] = "全屏地图" },
	kb_toggle_fullmap_tooltip = { en = "Opens or closes the full-screen map.", ["zh-cn"] = "打开或关闭全屏地图。" },
	kb_peek_fullmap = { en = "Full-Screen Map (Hold)", ["zh-cn"] = "全屏地图（按住）" },
	kb_peek_fullmap_tooltip = {
		en = "Shows the full-screen map only while the key is held.",
		["zh-cn"] = "仅在按住该键时显示全屏地图。",
	},
	kb_zoom_in = { en = "Zoom In", ["zh-cn"] = "放大" },
	kb_zoom_in_tooltip = {
		en = "Zooms the minimap or full-screen map in. In the Debrief it selects the next run.",
		["zh-cn"] = "放大小地图或全屏地图。在复盘中选择下一局。",
	},
	kb_zoom_out = { en = "Zoom Out", ["zh-cn"] = "缩小" },
	kb_zoom_out_tooltip = {
		en = "Zooms the minimap or full-screen map out. In the Debrief it selects the previous run.",
		["zh-cn"] = "缩小小地图或全屏地图。在复盘中选择上一局。",
	},
	kb_fullmap_floor_up = { en = "Full-Screen Map: Floor Up", ["zh-cn"] = "全屏地图：上一层" },
	kb_fullmap_floor_up_tooltip = {
		en = "While the full-screen map is open, lights the next floor above the one shown.",
		["zh-cn"] = "全屏地图打开时，点亮当前所示楼层的上一层。",
	},
	kb_fullmap_floor_down = { en = "Full-Screen Map: Floor Down", ["zh-cn"] = "全屏地图：下一层" },
	kb_fullmap_floor_down_tooltip = {
		en = "While the full-screen map is open, lights the next floor below the one shown.",
		["zh-cn"] = "全屏地图打开时，点亮当前所示楼层的下一层。",
	},
	fullmap_view = { en = "Perspective", ["zh-cn"] = "视角" },
	fullmap_view_tooltip = {
		en = "How the full-screen map opens. Flat: a plain top-down plan. Tilted and Low Angle: floors lifted by their height, like a model. The View key cycles them while the map is open.",
		["zh-cn"] = "全屏地图打开时的视角。平面：普通俯视平面图。倾斜与低角度：按高度抬升各楼层，如同模型。地图打开时可用视角键切换。",
	},
	fullmap_view_flat = { en = "Flat", ["zh-cn"] = "平面" },
	fullmap_view_tilt = { en = "Tilted", ["zh-cn"] = "倾斜" },
	fullmap_view_low = { en = "Low Angle", ["zh-cn"] = "低角度" },
	kb_cycle_visibility = { en = "Cycle Enemy Visibility", ["zh-cn"] = "切换敌人显示方式" },
	kb_cycle_visibility_tooltip = {
		en = "Switches between Squad Sight, Your Sight and Everything.",
		["zh-cn"] = "在小队视野、自身视野和全部之间切换。",
	},
	kb_toggle_reports = { en = "Mission Debrief", ["zh-cn"] = "任务复盘" },
	kb_toggle_reports_tooltip = {
		en = "Opens or closes the Mission Debrief.",
		["zh-cn"] = "打开或关闭任务复盘。",
	},
	visibility_now = { en = "Strikemap: showing enemies by %s", ["zh-cn"] = "战术雷达：敌人显示方式：%s" },

	-- -------------------------------------------------------------------
	-- Advanced
	-- -------------------------------------------------------------------
	show_scan_status = { en = "Show Tracking Status", ["zh-cn"] = "显示追踪状态" },
	show_scan_status_tooltip = {
		en = "Prints a small line under the minimap saying how enemy tracking is working. Useful when reporting a problem.",
		["zh-cn"] = "在小地图下方显示一行敌人追踪状态，便于反馈问题。",
	},
	expedition_live_map = { en = "Expedition Maps", ["zh-cn"] = "远征地图" },
	expedition_live_map_tooltip = {
		en = "Builds a floor plan for Expeditions as you explore them.",
		["zh-cn"] = "在探索远征时实时绘制地形。",
	},
	compat_api_enabled = { en = "Share Map With Other Mods", ["zh-cn"] = "与其他模组共享地图" },
	compat_api_enabled_tooltip = {
		en = "Lets other minimap mods read Strikemap's floor plans. Does nothing unless such a mod is installed.",
		["zh-cn"] = "允许其他小地图模组读取 Strikemap 的地形。未安装此类模组时无影响。",
	},
	compat_auto_geometry_only = { en = "Step Aside For Other Minimaps", ["zh-cn"] = "为其他小地图让位" },
	compat_auto_geometry_only_tooltip = {
		en = "Hides Strikemap's own minimap while another minimap mod is using its floor plans.",
		["zh-cn"] = "当其他小地图模组使用其地形时，隐藏 Strikemap 自己的小地图。",
	},
	compat_geometry_only = { en = "Floor Plans Only", ["zh-cn"] = "仅提供地形" },
	compat_geometry_only_tooltip = {
		en = "Always hides Strikemap's own minimap but keeps loading floor plans and recording missions, for use with another minimap mod.",
		["zh-cn"] = "始终隐藏 Strikemap 自己的小地图，但仍加载地形并记录任务，供其他小地图模组使用。",
	},
	record_geometry_dumps = { en = "Record Missing Floor Plans", ["zh-cn"] = "记录缺失的地形" },
	record_geometry_dumps_tooltip = {
		en = "For mod development. Saves navigation-mesh files for missions and Expedition tiles without a floor plan. Files can be large.",
		["zh-cn"] = "供模组开发使用。为缺少地形的任务和远征区块保存导航网格文件，文件可能较大。",
	},

	-- -------------------------------------------------------------------
	-- Messages
	-- -------------------------------------------------------------------
	no_map_data = {
		en = "Strikemap: no floor plan for this mission yet. Markers still work.",
		["zh-cn"] = "战术雷达：本任务暂无地形，标记仍可使用。",
	},
	dmf_outdated = {
		en = "Strikemap: your Darktide Mod Framework is out of date. Update it for colour pickers and the full options menu.",
		["zh-cn"] = "战术雷达：你的 Darktide Mod Framework 版本过旧。更新后可使用颜色选择器和完整选项菜单。",
	},
	exp_scan_started = { en = "Strikemap: mapping this Expedition", ["zh-cn"] = "战术雷达：正在绘制远征地图" },
	exp_compose_ready = { en = "Strikemap: Expedition map ready", ["zh-cn"] = "战术雷达：远征地图已就绪" },
	exp_tiles_recorded = { en = "Strikemap: Expedition tiles saved", ["zh-cn"] = "战术雷达：远征区块已保存" },

	-- -------------------------------------------------------------------
	-- HUD text
	-- -------------------------------------------------------------------
	hud_no_floor_plan = { en = "NO FLOOR PLAN - MARKERS ONLY", ["zh-cn"] = "无地形 — 仅显示标记" },
	hud_access_open = { en = "ROUTE OPEN", ["zh-cn"] = "路线开启" },
	hud_access_granted = { en = "ACCESS GRANTED", ["zh-cn"] = "已获准通行" },
	hud_route_sealed = { en = "ROUTE SEALED", ["zh-cn"] = "路线封闭" },
	hud_route_locked = { en = "ROUTE LOCKED", ["zh-cn"] = "路线锁定" },
	hud_extraction_open = { en = "EXTRACTION OPEN", ["zh-cn"] = "撤离点开启" },
	hud_new_objective = { en = "NEW OBJECTIVE", ["zh-cn"] = "新目标" },
	hud_fullmap_title = { en = "TACTICAL MAP", ["zh-cn"] = "战术地图" },
	hud_view_top_down = { en = "TOP-DOWN", ["zh-cn"] = "俯视" },
	hud_view_tactical = { en = "TACTICAL", ["zh-cn"] = "战术" },
	hud_view_low = { en = "LOW ANGLE", ["zh-cn"] = "低角度" },
	hud_zoom = { en = "ZOOM %sx", ["zh-cn"] = "缩放 %sx" },
	hud_span = { en = "%s m", ["zh-cn"] = "%s 米" },
	hud_hint_close = { en = "%s CLOSE", ["zh-cn"] = "%s 关闭" },
	hud_hint_zoom = { en = "%s / %s ZOOM", ["zh-cn"] = "%s / %s 缩放" },
	hud_hint_view = { en = "%s VIEW", ["zh-cn"] = "%s 视角" },
	hud_hint_floor = { en = "%s / %s FLOOR", ["zh-cn"] = "%s / %s 楼层" },
	hud_floor_yours = { en = "YOUR FLOOR", ["zh-cn"] = "你的楼层" },
	hud_floor_up = { en = "%s UP", ["zh-cn"] = "上 %s 层" },
	hud_floor_down = { en = "%s DOWN", ["zh-cn"] = "下 %s 层" },
	hud_respawn_in = { en = "RESPAWN %ss", ["zh-cn"] = "重生 %s秒" },
	hud_respawn_now = { en = "RESPAWN", ["zh-cn"] = "重生点" },
	hud_respawn_guarded = { en = "GUARDED %ss", ["zh-cn"] = "有守卫 %s秒" },
	hud_respawn_guarded_now = { en = "GUARDED", ["zh-cn"] = "有守卫" },
	hud_respawn_back = { en = "%s BACK %sm = CLOSER", ["zh-cn"] = "%s 后退 %s米 = 更近" },
	hud_respawn_hold = { en = "%s HOLD: %sm TO NEXT", ["zh-cn"] = "%s 别动：再 %s米 换下一个" },
	hud_you = { en = "YOU", ["zh-cn"] = "你" },
	hud_spectating = { en = "WATCHING %s", ["zh-cn"] = "观战：%s" },
	hud_unbound = { en = "[UNBOUND]", ["zh-cn"] = "[未绑定]" },
}

-- Colour names for the named-colour dropdowns (older DMF only).
local COLOR_LABELS = {
	red = { "Red", "红色" },
	crimson = { "Crimson", "深红" },
	scarlet = { "Scarlet", "猩红" },
	vermilion = { "Vermilion", "朱红" },
	coral = { "Coral", "珊瑚色" },
	salmon = { "Salmon", "三文鱼色" },
	orange = { "Orange", "橙色" },
	tangerine = { "Tangerine", "橘黄" },
	amber = { "Amber", "琥珀色" },
	gold = { "Gold", "金色" },
	yellow = { "Yellow", "黄色" },
	lemon = { "Lemon", "柠檬黄" },
	chartreuse = { "Chartreuse", "黄绿色" },
	lime = { "Lime", "青柠色" },
	green = { "Green", "绿色" },
	emerald = { "Emerald", "翠绿" },
	jade = { "Jade", "玉绿色" },
	mint = { "Mint", "薄荷绿" },
	teal = { "Teal", "青绿色" },
	turquoise = { "Turquoise", "绿松石色" },
	cyan = { "Cyan", "青色" },
	aqua = { "Aqua", "水蓝色" },
	sky = { "Sky", "天蓝色" },
	azure = { "Azure", "蔚蓝色" },
	blue = { "Blue", "蓝色" },
	cobalt = { "Cobalt", "钴蓝色" },
	indigo = { "Indigo", "靛蓝" },
	violet = { "Violet", "紫罗兰色" },
	purple = { "Purple", "紫色" },
	plum = { "Plum", "梅子紫" },
	magenta = { "Magenta", "品红色" },
	pink = { "Pink", "粉色" },
	hot_pink = { "Hot Pink", "艳粉色" },
	rose = { "Rose", "玫瑰色" },
	lavender = { "Lavender", "薰衣草紫" },
	white = { "White", "白色" },
	ivory = { "Ivory", "象牙白" },
	silver = { "Silver", "银色" },
	steel = { "Steel", "钢灰色" },
	bone = { "Bone", "骨白色" },
	slate = { "Slate", "板岩灰" },
	void = { "Void", "暗黑色" },
}

for name, labels in pairs(COLOR_LABELS) do
	loc["color_" .. name] = { en = labels[1], ["zh-cn"] = labels[2] }
end

-- Enemy names come from the game's own localization when it is available,
-- so they match the game in every language. The fallbacks cover the case
-- where this table is built before the game's strings are loaded.
local function game_string(key)
	local localize = rawget(_G, "Localize")

	if type(key) ~= "string" or type(localize) ~= "function" then
		return nil
	end

	local ok, text = pcall(localize, key)

	if ok and type(text) == "string" and text ~= "" and text ~= key and not text:find("^<") then
		return text
	end

	return nil
end

for i = 1, #Shared.ENEMY_TYPES do
	local entry = Shared.ENEMY_TYPES[i]
	local prefix = "enemy_type_" .. entry.key
	local game_name = game_string(entry.loc)

	loc[prefix] = {
		en = game_name or entry.label,
		["zh-cn"] = game_name or entry.cn,
	}
	loc[prefix .. "_icon"] = { en = "Marker", ["zh-cn"] = "标记" }
	loc[prefix .. "_color"] = { en = "Colour", ["zh-cn"] = "颜色" }
	loc[prefix .. "_scale"] = { en = "Size", ["zh-cn"] = "大小" }
end

return loc
