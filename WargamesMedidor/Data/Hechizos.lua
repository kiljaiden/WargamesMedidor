--[[ Wargames Medidor - Data/Hechizos.lua: listas cortas hechas a mano (defensivas, pociones, piedras) y escuelas. ]]
local _, ns = ...

local function Set(...) local t = {}; for i = 1, select("#", ...) do t[(select(i, ...))] = true end return t end

-- Habilidades de supervivencia propias y las que se ponen a otros
ns.Defensivas = Set(871, 12975, 55233, 48792, 49222, 48707, 61336, 22812, 498, 642, 47788, 33206, 64205, 6940, 10278, 45438,
	31224, 26669, 5277, 19263, 47585, 64843, 48447, 31821)

ns.Pociones = Set(53908, 53909, 53762, 28507, 28494, 43185, 43186, 67489, 67490, 53750, 53753, 28508, 53761, 17528,
	53910, 53911, 53913, 53914, 53915)

-- Se comparan por nombre para que valgan todos los rangos y cualquier idioma
ns.NombrePiedra = GetSpellInfo(47875)
ns.NombreHender = GetSpellInfo(7386)
ns.NombreDevastar = GetSpellInfo(47498)
ns.NombreFingir = GetSpellInfo(5384)

ns.Escuela = {
	[1] = { "Física", 0.80, 0.72, 0.58 }, [2] = { "Sagrado", 1.00, 0.90, 0.50 }, [4] = { "Fuego", 1.00, 0.45, 0.12 },
	[8] = { "Naturaleza", 0.35, 0.85, 0.35 }, [16] = { "Escarcha", 0.45, 0.80, 1.00 }, [32] = { "Sombras", 0.62, 0.42, 0.92 },
	[64] = { "Arcano", 0.95, 0.55, 0.95 },
}
function ns.InfoEscuela(m)
	local e = ns.Escuela[m]
	if e then return e[1], e[2], e[3], e[4] end
	for k, v in pairs(ns.Escuela) do if bit.band(m or 1, k) ~= 0 then return "Mixta (" .. v[1] .. ")", v[2], v[3], v[4] end end
	return "Otra", 0.7, 0.7, 0.7
end

ns.TipoFallo = {
	DODGE = "Esquivado", PARRY = "Parado", MISS = "Falló", BLOCK = "Bloqueado", RESIST = "Resistido", IMMUNE = "Inmune",
	ABSORB = "Absorbido", DEFLECT = "Desviado", EVADE = "Evadido", REFLECT = "Reflejado",
}
ns.Ambiente = {
	FALLING = "Caída", DROWNING = "Ahogamiento", FATIGUE = "Fatiga", FIRE = "Fuego del suelo", LAVA = "Lava", SLIME = "Cieno",
}
