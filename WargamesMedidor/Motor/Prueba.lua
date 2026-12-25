--[[ Wargames Medidor - Motor/Prueba.lua: datos de muestra para ver y colocar el medidor sin estar en banda (/wmed prueba). ]]
local _, ns = ...
local A = ns.A
local P = {}
A.Prueba = P

local GENTE = {
	{ "Kaeltor", "MAGE", 1.00, 0, { 42833, 42891, 42859, 55360 } }, { "Sombrafiel", "ROGUE", 0.97, 0, { 48638, 48691, 57993, 6603 } },
	{ "Ragnarok", "DEATHKNIGHT", 0.93, 0, { 55268, 51411, 55095, 6603 } }, { "Lunaroja", "DRUID", 0.88, 0, { 48465, 48461, 48463, 48468 } },
	{ "Flechaveloz", "HUNTER", 0.86, 0, { 49052, 49048, 53209, 75 } }, { "Malakar", "WARLOCK", 0.84, 0, { 47809, 47813, 47843, 59164 } },
	{ "Trueno", "SHAMAN", 0.70, 0.03, { 49238, 60043, 49271, 49233 } }, { "Grommark", "WARRIOR", 0.66, 0, { 47486, 47465, 7384, 6603 } },
	{ "Escudoviejo", "PALADIN", 0.38, 0.05, { 53595, 61411, 48819, 6603 } },
	{ "Aurelia", "PRIEST", 0.04, 0.42, { 53007, 48071, 48113 }, { [48066] = 0.62, [47753] = 0.38 } },
	{ "Solferino", "PALADIN", 0.02, 0.95, { 48782, 48785, 48825 }, { [58597] = 1 }, 0.06 },
	{ "Raizviva", "DRUID", 0.01, 0.82, { 48441, 48438, 48451 } }, { "Marea", "SHAMAN", 0.02, 0.78, { 55459, 61301, 49273 } },
}

local function Poner(j, med, cant, id, obj, n, crit)
	j.m[med] = (j.m[med] or 0) + cant
	j.d[med] = j.d[med] or {}
	local h = j.d[med][id] or { n = 0, t = 0, id = id, e = 2 ^ (id % 7) }
	j.d[med][id] = h
	h.n, h.t = h.n + n, h.t + cant
	h.c = (h.c or 0) + math.floor(n * (crit or 0))
	h.x = math.max(h.x or 0, cant / n * 2)
	h.i = math.min(h.i or 1e12, math.max(cant / n * 0.6, 1))
	if obj then j.o[med] = j.o[med] or {}; j.o[med][obj] = (j.o[med][obj] or 0) + cant end
end

local function Paso(s)
	s.dur = s.dur + 2
	local t = math.floor(s.dur / 2)
	local fase = 1 + 0.35 * math.sin(t / 5)
	s.s.dano, s.s.cura = s.s.dano or {}, s.s.cura or {}
	for i, g in ipairs(GENTE) do
		local k = "prueba" .. i
		local j = s.j[k]
		if not j then j = { n = g[1], c = g[2], g = k, m = {}, d = {}, o = {}, s = { dano = {}, cura = {}, recibido = {} }, act = 0, yo = i == 10 }; s.j[k] = j end
		j.act = j.act + 1.7 + math.random() * 0.3
		local az = 0.75 + math.random() * 0.5
		local d, c = 15000 * g[3] * az * fase, 13000 * g[4] * az * fase
		for q, id in ipairs(g[5]) do
			if d > 100 and (g[4] < 0.3 or q == #g[5]) then
				Poner(j, "dano", g[4] < 0.3 and d * (5 - q) / 10 or d, id, q < 4 and "Panzachancro" or "Abominación", 1, 0.4)
			end
			if c > 100 and g[4] >= 0.3 then
				Poner(j, "cura", c * (4 - q) / 6, id, GENTE[math.random(13)][1], 1, 0.35)
				Poner(j, "exceso", c * 0.25 / 3, id, nil, 1)
			end
		end
		local ab = g[6] and 13000 * (g[7] or 0.66) * az * fase or 0
		for id, parte in pairs(g[6] or {}) do
			local q = GENTE[math.random(13)][1]
			Poner(j, "absor", ab * parte, id, q, 2)
			Poner(j, "escPerdido", ab * parte * 0.14, id, q, 1)
			j.m.escudos = (j.m.escudos or 0) + 1
		end
		local r = (i == 9 and 14000 or 900) * az
		Poner(j, "recibido", r, i == 9 and 6603 or 69195, "Panzachancro", 1)
		j.m.golpes = (j.m.golpes or 0) + 1
		j.m.util = (j.m.dano or 0) * 0.97
		if math.random(40) == 1 then Poner(j, "interr", 1, 47528, "Susurramuerte", 1) end
		if g[4] > 0 and math.random(25) == 1 then Poner(j, "disip", 1, 988, GENTE[math.random(13)][1], 1) end
		Poner(j, "lanz", 1, g[5][math.random(#g[5])], "Panzachancro", 1)
		Poner(j, "benef", 1.9, 48162, nil, 0); Poner(j, "benef", 1.6, 48470, nil, 0)
		j.s.dano[t], j.s.cura[t], j.s.recibido[t] = d, c + ab, r
		s.s.dano[t], s.s.cura[t] = (s.s.dano[t] or 0) + d, (s.s.cura[t] or 0) + c + ab
	end
	local e = s.e.Panzachancro or { n = "Panzachancro", g = "Panzachancro", m = {}, d = {}, o = {}, s = {} }
	s.e.Panzachancro = e
	for _, j in pairs(s.j) do Poner(e, "recibido", (j.s.dano[t] or 0), 6603, j.n, 1) end
	Poner(e, "dano", 25000, 69195, "Escudoviejo", 1)
	if t == 30 then
		local m = { n = "Sombrafiel", c = "ROGUE", g = "prueba2", t = s.dur, hora = time(), por = "Panzachancro", id = 69195, ev = {
			{ t = -9.2, k = "d", id = 69195, q = "Panzachancro", v = 6200, h = 78, e = 8 }, { t = -7.5, k = "c", id = 48785, q = "Solferino", v = 5100, h = 99 },
			{ t = -5.1, k = "d", id = 69195, q = "Panzachancro", v = 8800, a = 3100, h = 63, e = 8 }, { t = -3.4, k = "c", id = 48441, q = "Raizviva", v = 1900, h = 71 },
			{ t = -1.8, k = "d", id = 72219, q = "Panzachancro", v = 12100, h = 24, e = 8 }, { t = 0, k = "d", id = 69195, q = "Panzachancro", v = 9900, h = 0, e = 8, c = true } } }
		s.muertes[1] = m
		Poner(s.j.prueba2, "muertes", 1, 69195, "Panzachancro", 1)
	end
end

local ac = 0
local f = CreateFrame("Frame"); f:Hide()
f:SetScript("OnUpdate", function(_, el)
	ac = ac + el
	if ac < 1 then return end
	ac = 0
	if A.Datos.prueba.dur < 300 then Paso(A.Datos.prueba) end
end)

--- Un combate de muestra nuevo (también lo usa la vista previa de los ajustes)
function P:Muestra(pasos)
	local s = { n = "Panzachancro", jefe = true, exito = true, hora = time(), ini = GetTime(), dur = 0, j = {}, e = {}, s = {}, muertes = {},
		pull = { n = "Escudoviejo", id = 48819 } }
	for _ = 1, pasos do Paso(s) end
	return s
end
P.Paso = Paso

function P:Alternar()
	local D = A.Datos
	if D.prueba then
		D.prueba = nil; f:Hide()
		A:Print("modo de prueba apagado.")
	else
		if D.actual then A:Print("no se puede en combate.") return end
		D.prueba = self:Muestra(45); f:Show()
		A:Print("modo de prueba: banda de muestra. Repite |cffffd100/wmed prueba|r para salir.")
	end
	A.Medidor:Mostrar()
	A:Avisar("DATOS")
end
