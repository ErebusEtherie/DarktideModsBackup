-- Made-up player names for screenshots, derived from the real name so every
-- What mod shows the same player under the same name.
local Names = {}

-- Imperial-sounding, no two alike in their first three letters, and no canon
-- characters or Darktide NPCs. First names follow the character's gender.
local MALE = {
	"Albrecht", "Anselm", "Armand", "Atticus", "Augustin", "Aurel", "Avitus", "Balthus",
	"Bastian", "Benedikt", "Berengar", "Bohdan", "Brutus", "Caius", "Casimir", "Claudius",
	"Cormac", "Crassus", "Cyprian", "Dacian", "Darius", "Demetrius", "Dominik", "Dorian",
	"Drusus", "Edric", "Emeric", "Erasmus", "Esmund", "Evander", "Ezra", "Fabian",
	"Faustus", "Felix", "Florian", "Gaius", "Galen", "Gerhardt", "Godric", "Gratian",
	"Gunnar", "Hadrian", "Halvard", "Helmut", "Hugo", "Idris", "Ignatius", "Isidor",
	"Ivo", "Janus", "Jerome", "Jovan", "Justus", "Karsten", "Kaspar", "Kiran",
	"Klaus", "Leander", "Leofric", "Lorcan", "Lothar", "Lucan", "Malachi", "Manfred",
	"Marius", "Mattias", "Mordecai", "Nestor", "Nikander", "Novus", "Octavius", "Odran",
	"Olivar", "Orsino", "Osric", "Oswin", "Otho", "Pallas", "Pertinax", "Phineas",
	"Priscus", "Ptolemy", "Quintus", "Rainer", "Regulus", "Remus", "Roderic", "Rufus",
	"Sebastian", "Severin", "Sigmund", "Silvanus", "Stellan", "Tacitus", "Tancred", "Thaddeus",
	"Theron", "Tiberius", "Tobias", "Torvald", "Ulric", "Urban", "Valens", "Victor",
	"Vilmar", "Waldemar", "Wendel", "Wulfric", "Xavier", "Yannic", "Yorick", "Zeno",
	"Zoltan",
}

local FEMALE = {
	"Adela", "Agatha", "Aquila", "Beatrix", "Bianca", "Brigid", "Camilla", "Cassia",
	"Cecilia", "Claudia", "Corvina", "Decima", "Delphine", "Domitia", "Dorothea", "Drusilla",
	"Edith", "Elara", "Elsbeth", "Emeline", "Esther", "Eudora", "Evelyn", "Faustina",
	"Felicia", "Flavia", "Fortuna", "Freya", "Galatea", "Gisela", "Greta", "Gwendolyn",
	"Helena", "Hesper", "Hilde", "Honoria", "Hortensia", "Ilaria", "Imogen", "Ingrid",
	"Irene", "Isolde", "Johanna", "Juliana", "Junia", "Katarin", "Kestrel", "Kyra",
	"Lavinia", "Livia", "Lucia", "Ludmila", "Lydia", "Magdalena", "Marta", "Matilda",
	"Melisande", "Mercia", "Minerva", "Mirela", "Morrigan", "Nadia", "Nerissa", "Noctua",
	"Octavia", "Ophelia", "Orla", "Paulina", "Perpetua", "Petronella", "Phaedra", "Philippa",
	"Pyrrha", "Ravena", "Renata", "Rhea", "Rosalind", "Rowena", "Sabine", "Saskia",
	"Selene", "Seraphine", "Sidonie", "Sigrun", "Solenne", "Svetlana", "Sybil", "Tamsin",
	"Theodora", "Tullia", "Ulrike", "Ursula", "Valeria", "Verena", "Vespasia", "Viola",
	"Viridia", "Wanda", "Wilhelmina", "Winifred", "Xanthe", "Ysabel", "Zarah", "Zenobia",
}

-- Account names and old saves have no gender, so they draw from both lists.
local ANY = {}
for _, list in ipairs({MALE, FEMALE}) do
	for _, name in ipairs(list) do ANY[#ANY + 1] = name end
end
local FIRST = {male = MALE, female = FEMALE}

local LAST = {
	"Abernathy", "Albain", "Ardane", "Ashgrave", "Auger", "Avaric", "Bastille", "Belisar",
	"Blackthorn", "Brandt", "Brightwater", "Bulwer", "Calder", "Carrow", "Castellan", "Chalcott",
	"Cinder", "Corvane", "Crowe", "Culver", "Dace", "Darrow", "Deverell", "Doverin",
	"Drake", "Dreyfus", "Duskmere", "Ebonwood", "Eckhart", "Ember", "Esteval", "Everholt",
	"Fairweather", "Falkner", "Fennick", "Ferrand", "Flint", "Forgeron", "Frost", "Galloway",
	"Garrick", "Gethin", "Gloam", "Gorsk", "Graves", "Grimwald", "Hargrave", "Hawke",
	"Helmsley", "Hext", "Holloway", "Hune", "Ingram", "Ironside", "Ishmar", "Jarrow",
	"Jesper", "Jorund", "Kastor", "Kellan", "Ketteridge", "Kovac", "Krell", "Kurtz",
	"Lachlan", "Langrave", "Lazar", "Locke", "Lowell", "Malvern", "Marrick", "Mercer",
	"Mordant", "Mournhold", "Mulgrew", "Nacht", "Navarre", "Nightingale", "Norcross", "Oakes",
	"Obrecht", "Orlov", "Ostrava", "Pallister", "Penhallow", "Pike", "Prowse", "Pryor",
	"Quarle", "Quell", "Radek", "Ravensworth", "Redmayne", "Reinholt", "Rook", "Rothe",
	"Ruskin", "Sable", "Scythe", "Selwyn", "Shrike", "Skarn", "Sorrell", "Stavros",
	"Steele", "Strand", "Sutter", "Tallis", "Tarn", "Tennant", "Thorne", "Torrance",
	"Trask", "Tull", "Umber", "Urquhart", "Vale", "Vance", "Varkov", "Vex",
	"Vigil", "Voss", "Vrell", "Wardell", "Weller", "Whitlock", "Winter", "Wolde",
	"Wren", "Wyvern", "Yarrow", "Zander", "Zell", "Zorn",
}

-- Products stay below 2^53, so the arithmetic is exact in LuaJIT and offline.
local MODULUS = 2147483647

local function usable(text)
	return type(text) == "string" and text:match("%S") ~= nil
end

local function hash(text)
	local h = 7
	for i = 1, #text do h = (h * 31 + text:byte(i)) % MODULUS end
	for _ = 1, 3 do
		h = (h * 16807) % MODULUS
		h = (h + math.floor(h / 65536)) % MODULUS
	end
	return h
end

local function first_names(gender)
	return FIRST[gender] or ANY
end

local function name_at(first, index)
	return first[index % #first + 1] .. " " .. LAST[math.floor(index / #first) + 1]
end

function Names.generated(real_name, gender)
	if not usable(real_name) then return nil end
	local first = first_names(gender)
	return name_at(first, hash(real_name) % (#first * #LAST))
end

-- Shared by every What mod's copy of this module: each mod's setting, the names
-- handed out, and how many real-name reads are running. NameHooks passes a global.
local registry = {modes = {}, produced = {}, bypass = 0}

function Names.use_registry(shared)
	if type(shared) ~= "table" then return end
	if type(shared.modes) ~= "table" then shared.modes = {} end
	if type(shared.produced) ~= "table" then shared.produced = {} end
	if type(shared.bypass) ~= "number" then shared.bypass = 0 end
	registry = shared
end

Names.SETTING = "player_names"
local MODES = {real = true, mod = true, everywhere = true}

function Names.mode(mod)
	local value = type(mod) == "table" and type(mod.get) == "function" and mod:get(Names.SETTING)
	return MODES[value] and value or "real"
end

function Names.publish(mod)
	if type(mod) == "table" and type(mod.get_name) == "function" then
		registry.modes[mod:get_name()] = Names.mode(mod)
	end
end

function Names.everywhere()
	for _, mode in pairs(registry.modes) do
		if mode == "everywhere" then return true end
	end
	return false
end

-- Everywhere in any What mod also covers the others, so a recording never shows a real name.
function Names.on(mod)
	return Names.mode(mod) ~= "real" or Names.everywhere()
end

function Names.shown(mod, real_name, gender)
	return Names.on(mod) and Names.generated(real_name, gender) or real_name
end

-- The game's "N/A" stands for a name still loading, and callers test for it.
function Names.everywhere_name(real_name, gender)
	if registry.bypass > 0 or real_name == "N/A" or registry.produced[real_name] or not Names.everywhere() then
		return real_name
	end
	local generated = Names.generated(real_name, gender)
	if not generated then return real_name end
	registry.produced[generated] = true
	return generated
end

local function leave_real(ok, ...)
	registry.bypass = registry.bypass - 1
	if not ok then error((...), 0) end
	return ...
end

-- Saved data and our own widgets read real names past the Everywhere hooks.
function Names.real(fn, ...)
	registry.bypass = registry.bypass + 1
	return leave_real(pcall(fn, ...))
end

-- The checkbox this setting replaced: on meant generated names in this mod.
function Names.migrate(mod)
	if type(mod) ~= "table" or type(mod.get) ~= "function" or type(mod.set) ~= "function" then return end
	local old = mod:get("generated_player_names")
	if old == true then mod:set(Names.SETTING, "mod") end
	if old ~= nil then mod:set("generated_player_names", nil) end
end

-- Earlier entries keep Names.generated; later clashes move to the next free name.
function Names.distinct(seeds, genders)
	local names, taken = {}, {}
	for i = 1, type(seeds) == "table" and #seeds or 0 do
		if usable(seeds[i]) then
			local first = first_names(type(genders) == "table" and genders[i] or nil)
			local combinations = #first * #LAST
			local index = hash(seeds[i]) % combinations
			local name = name_at(first, index)
			while taken[name] do
				index = (index + 1) % combinations
				name = name_at(first, index)
			end
			taken[name] = true
			names[i] = name
		end
	end
	return names
end

return Names
