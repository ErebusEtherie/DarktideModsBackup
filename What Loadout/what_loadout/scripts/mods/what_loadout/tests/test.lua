local mod = get_mod("what_loadout")

local Profile = mod.what_loadout_load_module("ui/view_elements/dossier/profile")
local Abbrev = mod.what_loadout_load_module("utilities/abbrev")
local Widgets = mod.what_loadout_load_module("ui/view_elements/dossier/widgets")
local Dump = mod.what_loadout_load_module("managers/builds/dump")
local BuildFile = mod.what_loadout_load_module("managers/builds/file")
local Json = mod.what_loadout_load_module("what_common/json")

local Test = {}

local suites = {}
local current

function Test.suite(name, fn)
	suites[#suites + 1] = { name = name, fn = fn }
end

function Test.eq(actual, expected, label)
	current.total = current.total + 1

	if actual ~= expected then
		current.failures[#current.failures + 1] = string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual))
	end
end

function Test.run_all(mod_ref)
	local passed, failed = 0, 0

	for i = 1, #suites do
		local suite = suites[i]

		current = { total = 0, failures = {} }

		local ok, err = pcall(suite.fn)

		if not ok then
			current.total = current.total + 1
			current.failures[#current.failures + 1] = "error: " .. tostring(err)
		end

		-- Echo as well as log: the console log is buffered and may not flush
		-- until the game exits, so the log is useless mid-session.
		for j = 1, #current.failures do
			mod_ref:info("FAIL %s | %s", suite.name, current.failures[j])
			mod_ref:echo("FAIL %s | %s", suite.name, current.failures[j])
		end

		failed = failed + #current.failures
		passed = passed + current.total - #current.failures
	end

	mod_ref:info("RESULT PASS %d FAIL %d", passed, failed)

	return failed == 0, passed, failed
end

Test.suite("production_json_behavior", function()
	local old_cjson = rawget(_G, "cjson")
	local forbidden = setmetatable({}, {__index = function() error("CJSON must not be used") end})
	_G.cjson = forbidden
	local controls = string.char(8, 12, 1)
	local document = {
		items = Json.array({}), nested = {empty = Json.array({}), values = {1, -2.5, 1.25e3}},
		backspace = controls:sub(1, 1), formfeed = controls:sub(2, 2), unit = controls:sub(3, 3),
		unicode = "Mörk – café", number = 1.25e3, null = Json.null,
	}
	local ok, encoded = pcall(Json.encode, document)
	local decode_ok, decoded = false, nil
	if ok then decode_ok, decoded = pcall(Json.decode, encoded) end
	_G.cjson = old_cjson
	Test.eq(ok, true, "production JSON encoder does not consult CJSON")
	Test.eq(decode_ok, true, "production JSON decoder does not consult CJSON")
	if not ok or not decode_ok then return end
	Test.eq(encoded:find('"items":[]', 1, true) ~= nil, true, "empty arrays remain arrays")
	Test.eq(encoded:find('"empty":[]', 1, true) ~= nil, true, "nested empty arrays remain arrays")
	Test.eq(#decoded.items, 0, "decoded empty array remains empty")
	Test.eq(#decoded.nested.empty, 0, "decoded nested empty array remains empty")
	Test.eq(decoded.backspace, string.char(8), "backspace escape round-trips")
	Test.eq(decoded.formfeed, string.char(12), "form-feed escape round-trips")
	Test.eq(decoded.unit, string.char(1), "unicode control escape round-trips")
	Test.eq(decoded.unicode, "Mörk – café", "Unicode text round-trips")
	Test.eq(decoded.number, 1250, "exponent notation decodes as a number")
	Test.eq(decoded.nested.values[2], -2.5, "negative decimal value round-trips")
	Test.eq(decoded.null, Json.null, "JSON null uses the production adapter sentinel")
	local malformed_ok = pcall(Json.decode, "not json")
	Test.eq(malformed_ok, false, "malformed JSON is rejected")
	local build_record = {
		format = Dump.EXPORT_FORMAT, version = Dump.EXPORT_VERSION,
		player = {name = "JSON import", selected_nodes = {{key = "node", value = 1}}},
	}
	local imported = Json.decode(Json.encode(build_record))
	Test.eq(imported and imported.player.selected_nodes[1].key, "node",
		"build records round-trip through the production JSON adapter")
end)

Test.suite("production_build_save", function()
	local original_update = BuildFile.update
	local original_notify = mod.notify_user
	local original_time = Managers.time
	local files, fail_writes, now = {}, false, 10
	local io_lib = {}
	function io_lib.open(path, mode)
		if mode == "r" then
			local text = files[path]
			if text == nil then return nil, "missing" end
			return {read = function() return text end, close = function() return true end}
		end
		return {
			write = function(_, text)
				if fail_writes then return nil, "disk full" end
				files[path] = text
				return true
			end,
			flush = function() return true end,
			close = function() return true end,
		}
	end
	local os_lib = {
		date = function() return "2026-09-24 21:00:00" end,
		remove = function(path) files[path] = nil; return true end,
		rename = function(source, target)
			if files[source] == nil then return nil, "missing" end
			files[target], files[source] = files[source], nil
			return true
		end,
	}
	local notices = {}
	local function restore()
		BuildFile.update = original_update
		mod.notify_user = original_notify
		Managers.time = original_time
		mod.cancel_build_save()
	end

	local ok, err = pcall(function()
		BuildFile.update = function(records, encode, decode)
			return original_update(records, encode, decode, {
				io = io_lib, os = os_lib, path = "wl_test_builds.json",
			})
		end
		mod.notify_user = function(key) notices[#notices + 1] = key end
		Managers.time = {time = function() now = now + 1; return now end}

		local record = {
			format = Dump.EXPORT_FORMAT,
			version = Dump.EXPORT_VERSION,
			player = {
				name = "What Loadout test",
				archetype = "psyker",
				selected_nodes = {{key = "test_node", value = 1}},
				weapons = {melee = {master_id = "test_melee"}, ranged = {master_id = "test_ranged"}},
			},
		}
		local owner = {}
		Test.eq(type(mod.confirm_build_save), "function", "view save action is registered")
		mod.confirm_build_save(owner, record, record.player.name)
		Test.eq(notices[#notices], "wl_build_confirm", "first real save click asks for confirmation")
		mod.confirm_build_save(owner, record, record.player.name)
		Test.eq(notices[#notices], "wl_build_saved", "second real save click reports a saved build")
		local saved = Json.decode(files["wl_test_builds.json"])
		Test.eq(type(saved) == "table" and type(saved.builds) == "table" and #saved.builds, 1,
			"the production update path writes one build to the test store")

		mod.confirm_build_save(owner, record, record.player.name)
		mod.confirm_build_save(owner, record, record.player.name)
		Test.eq(notices[#notices], "wl_build_exists", "real duplicate save reports already present")
		local saved_text = files["wl_test_builds.json"]
		local other_record = {
			format = Dump.EXPORT_FORMAT,
			version = Dump.EXPORT_VERSION,
			player = {name = "What Loadout failed write", archetype = "psyker"},
		}
		fail_writes = true
		mod.confirm_build_save(owner, other_record, other_record.player.name)
		mod.confirm_build_save(owner, other_record, other_record.player.name)
		Test.eq(notices[#notices], "wl_build_save_failed", "failed production write is reported")
		Test.eq(files["wl_test_builds.json"], saved_text, "failed save leaves the prior test file intact")
	end)
	restore()
	if not ok then error(err) end
end)

-- Exercise the same owned module instances used by the entrypoint.
Test.suite("engine_wiring", function()
	Test.eq(mod.what_loadout_load_module("ui/view_elements/dossier/profile"), Profile,
		"the entrypoint and self-test share the Profile instance")
	Test.eq(mod.what_loadout_load_module("ui/view_elements/dossier/widgets"), Widgets,
		"the entrypoint and views share the Widgets instance")
	Test.eq(mod.what_loadout_load_module("utilities/abbrev"), Abbrev,
		"Profile and the self-test share the abbreviation instance")
	Test.eq(mod.what_loadout_load_module("managers/builds/dump"), Dump,
		"the entrypoint and self-test share the Dump module")
	Test.eq(Profile.abbrev_loaded, true, "profile resolved the abbrev sibling")
	Test.eq(type(Abbrev.stat), "function", "abbrev module loaded")
	Test.eq(Abbrev.stat("loc_stats_display_power_stat"), Abbrev.localize("wl_short_loc_stats_display_power_stat"), "abbreviation localization reachable")
	Test.eq(type(Profile.deps.display_name), "function", "ItemUtils.display_name resolved")
	Test.eq(type(Profile.deps.get_item), "function", "MasterItems.get_item resolved")
	Test.eq(type(Profile.deps.weapon_template), "function", "weapon_template_from_item resolved")
	Test.eq(type(Profile.deps.talent_title), "function", "talent title formatter resolved")
	Test.eq(type(Profile.deps.talent_layout), "function", "talent layout loader resolved")

	-- The game reports `resistant` as Unyielding, not Flak.
	Test.eq(Abbrev.perk("weapon_trait_melee_common_wield_increased_berserker_damage"), Abbrev.localize("wl_short_perk_increased_berserker_damage"), "berserker perk code")
	Test.eq(Abbrev.perk("weapon_trait_ranged_common_wield_increased_resistant_damage"), Abbrev.localize("wl_short_perk_increased_resistant_damage"), "resistant perk code")
	Test.eq(Abbrev.perk("weapon_trait_ranged_increase_crit_chance"), Abbrev.localize("wl_short_ranged_crit"), "ranged crit keeps its scope")
	Test.eq(Abbrev.perk("weapon_trait_increase_crit_chance"), Abbrev.localize("wl_short_melee_crit"), "melee crit keeps its scope")
	Test.eq(Abbrev.perk("weapon_trait_bespoke_forcesword_2h_p1_can_block_ranged"), "", "a blessing is not a perk")
end)

-- Tier-count validation requires the game's RaritySettings.
Test.suite("rarity_colors", function()
	Test.eq(Widgets.load_rarity_colors(), true, "RaritySettings reachable")

	for tier = 1, 4 do
		Test.eq(type(Widgets.TIER_COLOR[tier]) == "table" and #Widgets.TIER_COLOR[tier], 4, "tier " .. tier .. " colour is argb")
	end

	Test.eq(Widgets.rarity_color(3), Widgets.TIER_COLOR[3], "rating takes its rarity colour")
	Test.eq(Widgets.rarity_color(nil), Widgets.COLOR.accent, "unknown rarity falls back")

	Test.eq(Widgets.load_stat_colors(), true, "engine HUD palette reachable")

	for _, family in ipairs({ "health", "toughness", "stamina", "combat_ability", "corruption" }) do
		Test.eq(type(Widgets.FAMILY_COLOR[family]) == "table" and #Widgets.FAMILY_COLOR[family], 4, family .. " colour is argb")
	end
end)

return Test
