--[[ Wargames Medidor - Motor/Registro.lua
     Lee el registro de combate de la 3.3.5a y lo apunta en el almacén.
     Argumentos de esta versión: hora, evento, origen (guid, nombre, marcas), destino (guid, nombre, marcas), datos... ]]
local _, ns = ...
local A = ns.A
local R = { diario = {} }        -- diario[guid] = últimos golpes y curas de cada jugador, para la autopsia
A.Registro = R
local D, G, X, S, C                -- se rellenan al entrar (los carga el .toc en orden)

local band, GetTime = bit.band, GetTime
local AMIGO, JUGADOR = 0x10, 0x400
local ENTRADAS = 24

-- ---------------------------------------------------------------- diario para las muertes
local function Vida(p)
	local u = p.u
	if not u or UnitGUID(u) ~= p.g then return end
	local m = UnitHealthMax(u)
	return m and m > 0 and UnitHealth(u) / m * 100 or nil
end
local function Diario(p, tipo, id, quien, cant, abs, crit, esc)
	local r = R.diario[p.g]
	if not r then r = { i = 0 }; R.diario[p.g] = r end
	r.i = r.i % ENTRADAS + 1
	local e = r[r.i]
	if not e then e = {}; r[r.i] = e end
	e.t, e.k, e.id, e.q, e.v, e.a, e.c, e.e, e.h = GetTime(), tipo, id, quien, cant, abs, crit, esc, Vida(p)
end
function R:Muerte(p)
	local a = D.actual
	if not a then return end
	local ahora, r = GetTime(), self.diario[p.g]
	local m = { n = p.n, g = p.g, c = p.c, t = ahora - a.ini, hora = time(), ev = {} }
	if r then
		for k = 1, ENTRADAS do
			local e = r[(r.i + k - 1) % ENTRADAS + 1]
			if e and e.t and ahora - e.t < 15 then
				m.ev[#m.ev + 1] = { t = e.t - ahora, k = e.k, id = e.id, q = e.q, v = e.v, a = e.a, c = e.c, e = e.e, h = e.h }
			end
		end
		self.diario[p.g] = nil
	end
	-- el golpe final: el último daño recibido
	for k = #m.ev, 1, -1 do if m.ev[k].k == "d" then m.por, m.id = m.ev[k].q, m.ev[k].id break end end
	a.muertes[#a.muertes + 1] = m
	local tm = D.total.muertes
	tm[#tm + 1] = m
	if #tm > 60 then table.remove(tm, 1) end
	D:Suma(p, "muertes", 1, m.id or 0, m.id, m.por)
end

-- ---------------------------------------------------------------- daño
local ultimoFallo = {}
local function Fallo(p, id)
	if not ns.Fallos[id] then return end
	local k, ahora = p.g .. id, GetTime()
	if ultimoFallo[k] and ahora - ultimoFallo[k] < 1.5 then return end
	ultimoFallo[k] = ahora
	D:Suma(p, "fallos", 1, id, id, ns.Fallos[id])
end

local function Dano(sG, sN, sF, dG, dN, dF, id, esc, cant, sobra, resis, bloq, abs, crit, periodico)
	cant, abs = cant or 0, abs or 0
	local p, pet = G:Quien(sG, sN, sF)
	local v = G:Nuestro(dG)
	if not p and not v then return end
	if not D.actual then
		if periodico or (p and v) then return end
		if band(p and dF or sF or 0, AMIGO) ~= 0 or not sG then return end
		C:Iniciar(p, id, dN)
	end
	local util = cant - ((sobra and sobra > 0) and sobra or 0)
	if p then
		if v or (band(dF, AMIGO) ~= 0 and band(dF, JUGADOR) ~= 0) then
			if dG ~= sG then D:Suma(p, "amigo", cant, id, id, dN, crit, pet, esc) end
		elseif not G.mascotas[dG] then
			local cuenta = A.db.sumarAbsorbido and cant + abs or cant
			D:Suma(p, "dano", cuenta, id, id, dN, crit, pet, esc)
			D:Suma(p, "util", util)
			if abs > 0 then D:Suma(p, "danoAbs", abs, id, id, dN, nil, pet, esc) end
			if sobra and sobra > 0 then
				D:Suma(p, "sobra", sobra, id, id, dN, nil, pet, esc)
				D:Suma(p, "final", 1, id, id, dN, nil, pet, esc)
			end
			if band(dF, JUGADOR) ~= 0 then D:Suma(p, "pvp", cant, id, id, dN, crit, pet, esc) end
			D:Serie(p, "dano", cuenta)
			if not pet then D:Activo(p) end
			D:SumaE(dN, "recibido", cant, id, id, p.n, crit, esc)
			C:Enemigo(dG, dN, cant)
		end
	end
	if v then
		D:Suma(v, "recibido", cant, id, id, sN or "Entorno", crit, nil, esc)
		D:Suma(v, "golpes", 1)
		D:Serie(v, "recibido", cant)
		if bloq and bloq > 0 then D:Suma(v, "bloqueado", bloq, "BLOCK") end
		if resis and resis > 0 then D:Suma(v, "resistido", resis, "RESIST") end
		if abs > 0 then S:Golpe(v, abs, esc, sN, id, cant) end
		Diario(v, "d", id, sN or "Entorno", cant, abs, crit, esc)
		if not p then
			if sN then D:SumaE(sN, "dano", cant, id, id, v.n, crit, esc) end
			if type(id) == "number" then Fallo(v, id) end
		end
	end
end

local function Evitado(sG, sN, sF, dG, dN, dF, id, esc, tipo, cant)
	local p, pet = G:Quien(sG, sN, sF)
	local v = G:Nuestro(dG)
	if not D.actual then return end
	if p and not v then
		D:Suma(p, "errados", 1, tipo, nil, dN)
		if tipo == "PARRY" and not pet then D:Suma(p, "parada", 1, id, id, dN) end
		if tipo == "ABSORB" and cant then D:Suma(p, "danoAbs", cant, id, id, dN, nil, pet, esc) end
		if not pet then D:Activo(p) end
	end
	if v and not p then
		if tipo == "ABSORB" then
			if cant and cant > 0 then
				S:Golpe(v, cant, esc, sN, id, 0)
				Diario(v, "d", id, sN, 0, cant, nil, esc)
			end
		else D:Suma(v, "evitado", 1, tipo, nil, sN) end
	end
end

-- ---------------------------------------------------------------- curas
local function Cura(sG, sN, sF, dG, dN, dF, id, esc, cant, exceso, crit)
	local p, pet = G:Quien(sG, sN, sF)
	local v = G:Nuestro(dG)
	if p then
		if p.c == "PRIEST" or S.valanyr[sG] then S:Cura(sG, dG, cant, crit and p.c == "PRIEST") end
		if not D.actual then return end
		if not v and not G.mascotas[dG] then C:Enemigo(dG, dN, 0) end   -- Valithria: se gana curando
		local buena = cant - (exceso or 0)
		D:Suma(p, "cura", buena, id, id, dN, crit, pet, esc)
		if exceso and exceso > 0 then D:Suma(p, "exceso", exceso, id, id, dN, nil, pet, esc) end
		D:Serie(p, "cura", buena)
		if not pet then D:Activo(p) end
		if v then
			D:Suma(v, "curaRec", buena, id, id, p.n, crit, nil, esc)
			if buena > 0 then Diario(v, "c", id, p.n, buena, nil, crit, esc) end
		end
	elseif D.actual and band(sF or 0, AMIGO) == 0 then
		D:SumaE(sN, "cura", cant - (exceso or 0), id, id, dN, crit, esc)
	end
end

-- ---------------------------------------------------------------- auras
local function AuraPuesta(sG, sN, sF, dG, dN, dF, id, esc, tipo, renueva)
	local p = G:Quien(sG, sN, sF)
	local v = G:Nuestro(dG)
	if id == 64411 and p then S.valanyr[p.g] = true end
	if v and p and ns.Escudos[id] then S:Pon(dG, dN, id, p.g) end
	if not D.actual or renueva then return end
	if tipo == "BUFF" then
		if v then X:Pon(v, "benef", id, sG or "?")
		elseif dN and band(dF, AMIGO) == 0 then X:Pon(dN, "benef", id, dG) end
	elseif p and not v then
		X:Pon(p, "perj", id, dG)
		X:Pon(dN, "perj", id, dG .. p.g)
		if ns.Control[id] then D:Suma(p, "control", 1, id, id, dN) end
	elseif v and not p then
		X:Pon(v, "perjRec", id, sG or "?")
		if ns.Control[id] then D:Suma(v, "controlRec", 1, id, id, sN) end
	end
end
local function AuraQuitada(sG, sN, sF, dG, dN, dF, id, esc, tipo)
	local p = G:Quien(sG, sN, sF)
	local v = G:Nuestro(dG)
	if id == 64411 and p then S.valanyr[p.g] = nil end
	if v and p and ns.Escudos[id] then S:Quita(dG, id, p.g) end
	if not D.actual then return end
	if tipo == "BUFF" then X:Quita(v or dN or "?", "benef", id, v and (sG or "?") or dG)
	else
		if p and not v then X:Quita(p, "perj", id, dG); X:Quita(dN or "?", "perj", id, dG .. p.g) end
		if v and not p then X:Quita(v, "perjRec", id, sG or "?") end
	end
end
local function Rota(sG, sN, sF, dG, dN, dF, id, esc, b1)
	local p, pet = G:Quien(sG, sN, sF)
	if p and D.actual then D:Suma(p, "roto", 1, id, id, dN, nil, pet) end
end

-- ---------------------------------------------------------------- lo demás
local ENERGIA = { [0] = "recMana", [1] = "recIra", [3] = "recEnergia", [6] = "recRunico" }
local function Util(med)
	return function(sG, sN, sF, dG, dN, dF, id, esc, extra)
		local p, pet = G:Quien(sG, sN, sF)
		if p and D.actual then D:Suma(p, med, 1, extra or id, extra or id, dN, nil, pet) end
	end
end
local function Lanzado(sG, sN, sF, dG, dN, dF, id, nombre)
	local p, pet = G:Quien(sG, sN, sF)
	if not p or not D.actual then return end
	D:Suma(p, "lanz", 1, id, id, dN, nil, pet)
	if pet then return end
	if ns.Pociones[id] then D:Suma(p, "pocion", 1, id, id)
	elseif nombre == ns.NombrePiedra then D:Suma(p, "piedra", 1, id, id)
	elseif nombre == ns.NombreHender or nombre == ns.NombreDevastar then D:Suma(p, "hender", 1, id, id, dN)
	elseif ns.Defensivas[id] then D:Suma(p, "defensiva", 1, id, id, dN) end
end

local E = {}
E.SWING_DAMAGE = function(sG, sN, sF, dG, dN, dF, cant, sobra, esc, res, blo, abs, crit)
	Dano(sG, sN, sF, dG, dN, dF, 6603, esc or 1, cant, sobra, res, blo, abs, crit)
end
local function DanoHechizo(periodico)
	return function(sG, sN, sF, dG, dN, dF, id, _, esc, cant, sobra, _, res, blo, abs, crit)
		Dano(sG, sN, sF, dG, dN, dF, id, esc, cant, sobra, res, blo, abs, crit, periodico)
	end
end
E.SPELL_DAMAGE, E.RANGE_DAMAGE, E.DAMAGE_SHIELD, E.DAMAGE_SPLIT = DanoHechizo(), DanoHechizo(), DanoHechizo(true), DanoHechizo(true)
E.SPELL_PERIODIC_DAMAGE, E.SPELL_BUILDING_DAMAGE = DanoHechizo(true), DanoHechizo()
E.ENVIRONMENTAL_DAMAGE = function(_, _, _, dG, dN, dF, tipo, cant, sobra, esc, res, blo, abs, crit)
	Dano(nil, nil, 0, dG, dN, dF, tipo, esc or 1, cant, sobra, res, blo, abs, crit, true)
end
E.SWING_MISSED = function(sG, sN, sF, dG, dN, dF, tipo, cant) Evitado(sG, sN, sF, dG, dN, dF, 6603, 1, tipo, cant) end
local function FalloHechizo(sG, sN, sF, dG, dN, dF, id, _, esc, tipo, cant) Evitado(sG, sN, sF, dG, dN, dF, id, esc, tipo, cant) end
E.SPELL_MISSED, E.RANGE_MISSED, E.SPELL_PERIODIC_MISSED, E.DAMAGE_SHIELD_MISSED = FalloHechizo, FalloHechizo, FalloHechizo, FalloHechizo
E.SPELL_HEAL = function(sG, sN, sF, dG, dN, dF, id, _, esc, cant, exceso, _, crit) Cura(sG, sN, sF, dG, dN, dF, id, esc, cant, exceso, crit) end
E.SPELL_PERIODIC_HEAL = E.SPELL_HEAL
E.SPELL_AURA_APPLIED = function(sG, sN, sF, dG, dN, dF, id, _, esc, tipo) AuraPuesta(sG, sN, sF, dG, dN, dF, id, esc, tipo) end
E.SPELL_AURA_REFRESH = function(sG, sN, sF, dG, dN, dF, id, _, esc, tipo) AuraPuesta(sG, sN, sF, dG, dN, dF, id, esc, tipo, true) end
E.SPELL_AURA_REMOVED = function(sG, sN, sF, dG, dN, dF, id, _, esc, tipo) AuraQuitada(sG, sN, sF, dG, dN, dF, id, esc, tipo) end
E.SPELL_AURA_BROKEN = function(sG, sN, sF, dG, dN, dF, id, _, esc) Rota(sG, sN, sF, dG, dN, dF, id, esc) end
E.SPELL_AURA_BROKEN_SPELL = E.SPELL_AURA_BROKEN
local disipar, cortar, revivir = Util("disip"), Util("interr"), Util("resu")
E.SPELL_DISPEL = function(sG, sN, sF, dG, dN, dF, id, _, esc, extra) disipar(sG, sN, sF, dG, dN, dF, id, esc, extra) end
E.SPELL_STOLEN = E.SPELL_DISPEL
E.SPELL_INTERRUPT = function(sG, sN, sF, dG, dN, dF, id, _, esc, extra) cortar(sG, sN, sF, dG, dN, dF, id, esc, extra) end
E.SPELL_RESURRECT = function(sG, sN, sF, dG, dN, dF, id, _, esc) revivir(sG, sN, sF, dG, dN, dF, id, esc) end
E.SPELL_CAST_SUCCESS = function(sG, sN, sF, dG, dN, dF, id, nombre) Lanzado(sG, sN, sF, dG, dN, dF, id, nombre) end
E.SPELL_ENERGIZE = function(_, _, _, dG, _, _, id, _, _, cant, tipo)
	local v, med = G:Nuestro(dG), ENERGIA[tipo]
	if v and med and D.actual and cant and cant > 0 then D:Suma(v, med, cant, id, id) end
end
E.SPELL_PERIODIC_ENERGIZE = E.SPELL_ENERGIZE
E.SPELL_SUMMON = function(sG, _, sF, dG, dN)
	if G.gente[sG] or G.mascotas[sG] or band(sF or 0, 0x7) ~= 0 then G:Invocado(sG, dG, dN) end
end
E.UNIT_DIED = function(_, _, _, dG, dN)
	local v = G:Nuestro(dG)
	if v then
		local u = v.u
		if u and UnitGUID(u) == dG and ((UnitIsFeignDeath and UnitIsFeignDeath(u)) or UnitBuff(u, ns.NombreFingir or "-")) then return end
		R:Muerte(v)
	else
		G.mascotas[dG] = nil
		C:HaMuerto(dG, dN)
	end
end

A:On("PLAYER_LOGIN", function()
	D, G, X, S, C = A.Datos, A.Grupo, A.Auras, A.Absorciones, A.Combate
	A:On("COMBAT_LOG_EVENT_UNFILTERED", function(_, evento, ...)
		local fn = E[evento]
		if fn and not D.prueba then fn(...) end
	end)
end)
