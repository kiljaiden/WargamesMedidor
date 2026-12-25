--[[ Wargames Medidor - Motor/Grupo.lua
     Quién es de los nuestros y de quién es cada mascota, tótem o guardián. ]]
local _, ns = ...
local A = ns.A
local G = { gente = {}, mascotas = {} }   -- gente[guid] = { g, n, c, u }, mascotas[guid] = { d = guid del dueño, n = nombre }
A.Grupo = G

local band = bit.band
local NUESTRO, JUGADOR, TIPO_JUGADOR = 0x7, 0x100, 0x400
local MASCOTA = 0x1000 + 0x2000 + 0x4000   -- mascota, guardián y objeto (tótems)

local function Mirar(u, pet)
	local g = UnitGUID(u)
	if not g then return end
	local n, r = UnitName(u)
	if not n or n == UNKNOWN then return end
	if r and r ~= "" then n = n .. "-" .. r end
	local _, c = UnitClass(u)
	local p = G.gente[g] or {}
	p.g, p.n, p.c, p.u = g, n, c, u
	G.gente[g] = p
	local pg = UnitGUID(pet)
	if pg then G.mascotas[pg] = { d = g, n = UnitName(pet) } end
end

function G:Unidades()
	local i, n, base, banda = 0, GetNumRaidMembers(), "raid", true
	if n == 0 then n, base, banda = GetNumPartyMembers(), "party", false end
	if not banda then i = -1 end
	return function()
		i = i + 1
		if i == 0 then return "player", "pet" end
		if i <= n then return base .. i, base .. "pet" .. i end
	end
end

function G:Actualizar()
	for _, p in pairs(self.gente) do p.u = nil end
	for u, pet in self:Unidades() do Mirar(u, pet) end
	if not A.Datos.actual then for g, p in pairs(self.gente) do if not p.u then self.gente[g] = nil end end end   -- los que se fueron
	A:Avisar("GRUPO")
end
function G:Cuantos() return math.max(GetNumRaidMembers(), GetNumPartyMembers() + 1, 1) end

A:On("RAID_ROSTER_UPDATE", function() G:Actualizar() end)
A:On("PARTY_MEMBERS_CHANGED", function() G:Actualizar() end)
A:On("PLAYER_ENTERING_WORLD", function() G:Actualizar() end)
A:On("UNIT_PET", function(u) if u and (UnitInRaid(u) or UnitInParty(u) or u == "player") then G:Actualizar() end end)

-- Último recurso: el texto de la mascota dice «Mascota de Fulano»
local tip = CreateFrame("GameTooltip", "WargamesMedidorTip", nil, "GameTooltipTemplate")
local frases
local function DuenoPorTexto(guid)
	if not frases then
		frases = {}
		for _, k in ipairs({ "UNITNAME_TITLE_PET", "UNITNAME_TITLE_MINION", "UNITNAME_TITLE_GUARDIAN", "UNITNAME_TITLE_CREATION",
			"UNITNAME_TITLE_COMPANION", "UNITNAME_TITLE_CHARM" }) do
			local s = _G[k]
			if type(s) == "string" then
				frases[#frases + 1] = "^" .. s:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)") .. "$"
			end
		end
	end
	tip:SetOwner(UIParent, "ANCHOR_NONE")
	tip:ClearLines()
	tip:SetHyperlink("unit:" .. guid)
	for i = 2, math.min(tip:NumLines(), 3) do
		local t = _G["WargamesMedidorTipTextLeft" .. i]
		t = t and t:GetText()
		if t then
			for _, f in ipairs(frases) do
				local n = t:match(f)
				if n then for g, p in pairs(G.gente) do if p.n == n then return g end end end
			end
		end
	end
end

function G:Invocado(dueno, guid, nombre) self.mascotas[guid] = { d = dueno, n = nombre } end

--- De quién es esta acción: ficha del jugador y, si la hizo una mascota, el nombre de la mascota
local sinDueno = {}
function G:Quien(guid, nombre, flags)
	local p = self.gente[guid]
	if p then return p end
	local m = self.mascotas[guid]
	if m then
		local d, vueltas = m.d, 0
		while d and vueltas < 4 do   -- tótem -> elemental -> chamán
			if self.gente[d] then return self.gente[d], m.n or nombre end
			d, vueltas = self.mascotas[d] and self.mascotas[d].d, vueltas + 1
		end
	end
	if band(flags or 0, NUESTRO) == 0 then return end
	if band(flags, TIPO_JUGADOR) ~= 0 then
		local _, c = GetPlayerInfoByGUID(guid)
		p = { g = guid, n = nombre, c = c }
		self.gente[guid] = p
		return p
	end
	if band(flags, MASCOTA) ~= 0 and band(flags, JUGADOR) ~= 0 then
		local ahora = GetTime()
		if sinDueno[guid] and ahora - sinDueno[guid] < 5 then return end
		local d = DuenoPorTexto(guid)
		if d then self:Invocado(d, guid, nombre); return self.gente[d], nombre end
		sinDueno[guid] = ahora
	end
end
function G:Nuestro(guid) return self.gente[guid] end

-- Rama de talentos con más puntos (1-3), para saber si soy sanador
local CURAN = { PRIEST = { true, true }, PALADIN = { true }, SHAMAN = { nil, nil, true }, DRUID = { nil, nil, true } }
function G:SoySanador()
	local _, c = UnitClass("player")
	if not CURAN[c] then return false end
	local mejor, rama = -1, 1
	for i = 1, GetNumTalentTabs() do
		local _, _, p = GetTalentTabInfo(i)
		if (p or 0) > mejor then mejor, rama = p or 0, i end
	end
	return CURAN[c][rama] or false
end
