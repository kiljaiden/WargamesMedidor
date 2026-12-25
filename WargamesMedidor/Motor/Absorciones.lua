--[[ Wargames Medidor - Motor/Absorciones.lua
     En 3.3.5a el registro dice cuánto se absorbió, pero no de quién era el escudo. Aquí se sigue cada escudo:
       1. Quién lo puso y sobre quién, también los puestos antes del combate.
       2. Cuánto aguanta: Égida divina (30 % del crítico) y Val'anyr (15 % de la cura) se calculan; los demás se aprenden
          al verlos romperse y, mientras tanto, se estiman.
       3. Cada golpe se reparte con 0,2 s de retraso, cuando ya se sabe qué escudos se rompieron con él. El primero que
          sigue en pie según el orden del servidor se lleva el resto.
     Lo que no es de ningún escudo conocido (talentos pasivos) se apunta aparte y no se regala a nadie.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local S = { de = {}, cola = {}, aprendido = {}, pend = {}, valanyr = {} }   -- de[guid protegido] = lista de escudos
A.Absorciones = S

local band, min, max = bit.band, math.min, math.max
local EGIDA, VALANYR, VALANYR_PROC = 47753, 64413, 64411

-- Estimación inicial con equipo de banda (poder con hechizos incluido); el resto parte de la cantidad base
local TIPICO = {
	[48066] = 7000, [48065] = 6400, [25218] = 4200, [25217] = 4000, [58597] = 2200, [43039] = 5300, [43038] = 4800,
	[43020] = 3300, [43019] = 3000, [47891] = 5300, [47890] = 4700, [43012] = 3900, [43010] = 3900, [62606] = 2000,
	[47986] = 9500, [55277] = 1800, [48707] = 15000, [50461] = 12000,
}

local function Capacidad(id, src)
	return S.aprendido[src .. id] or TIPICO[id] or max(ns.Escudos[id][2], 500)
end

--- Una cura puede alimentar la Égida divina (crítica) o el escudo de Val'anyr
function S:Cura(src, dst, cant, crit)
	if crit then local k = EGIDA .. src .. dst; self.pend[k] = (self.pend[k] or 0) + cant * 0.30 end
	if self.valanyr[src] then local k = VALANYR .. src .. dst; self.pend[k] = (self.pend[k] or 0) + cant * 0.15 end
end

local function Buscar(dst, id, src)
	for _, e in ipairs(S.de[dst] or {}) do if e.id == id and e.src == src and not e.fin then return e end end
end

--- Cerrar la vida de un escudo: lo que le quedaba se apunta como desperdiciado
local function Sobrante(e, cap)
	local p = A.Grupo:Nuestro(e.src)
	local resto = (cap or e.cap) - e.uso
	if p and resto > 0 then A.Datos:Suma(p, "escPerdido", resto, e.id, e.id, e.dstN) end
end

function S:Pon(dst, dstN, id, src, previo)
	local p = A.Grupo:Nuestro(src)
	local lista = self.de[dst]
	if not lista then lista = {}; self.de[dst] = lista end
	local e = Buscar(dst, id, src)
	local k = id .. src .. dst
	local cap
	if id == EGIDA or id == VALANYR then
		cap = (e and max(e.cap - e.uso, 0) or 0) + (self.pend[k] or (e and 0 or 1500))
		cap = min(cap, id == EGIDA and UnitLevel("player") * 125 or 20000)
		self.pend[k] = nil
		if e then e.cap, e.uso, e.t = cap, 0, GetTime() end
	else
		cap = Capacidad(id, src)
		if e then Sobrante(e); e.cap, e.uso, e.t, e.entero = cap, 0, GetTime(), true end
	end
	if not e then
		lista[#lista + 1] = { id = id, src = src, dstN = dstN, cap = cap, uso = 0, t = GetTime(), entero = not previo }
	end
	if p and not previo then A.Datos:Suma(p, "escudos", 1, id, id, dstN) end
end

function S:Quita(dst, id, src)
	local e = Buscar(dst, id, src)
	if e then e.fin = GetTime() end
end

--- Golpe absorbido: se guarda con los escudos que podían pararlo
function S:Golpe(p, cant, escuela, origen, hechizo, pasado)
	local ahora, pueden = GetTime(), {}
	for _, e in ipairs(self.de[p.g] or {}) do
		if (not e.fin or ahora - e.fin < 0.2) and band(ns.Escudos[e.id][1], escuela or 1) ~= 0 then pueden[#pueden + 1] = e end
	end
	self.cola[#self.cola + 1] = { t = ahora, p = p, cant = cant, pueden = pueden, origen = origen, id = hechizo,
		total = cant + (pasado or 0) }
end

local function Orden(a, b)
	local pa, pb = ns.Escudos[a.id][3], ns.Escudos[b.id][3]
	if pa ~= pb then return pa < pb end
	return a.t < b.t
end

local function Dar(e, cant, g)
	if cant <= 0 then return end
	e.uso = e.uso + cant
	e.golpe = g.t
	local p = A.Grupo:Nuestro(e.src)
	if p then
		A.Datos:Suma(p, "absor", cant, e.id, e.id, g.p.n)
		A.Datos:Serie(p, "cura", cant)
		A.Datos:Activo(p)
	end
	A.Datos:Suma(g.p, "absorRec", cant, e.id, e.id, p and p.n or "Otros")
end

-- Estos no paran el golpe entero, solo el 75 %
local PARCIAL = { [48707] = 0.75, [50461] = 0.75 }

local function Repartir(g)
	local l = g.pueden
	local resto = g.cant
	if #l == 0 then A.Datos:Suma(g.p, "absorSin", resto, g.id or 6603, g.id, g.origen) return end
	table.sort(l, Orden)
	for i, e in ipairs(l) do
		local roto = e.fin and e.fin - g.t < 0.2
		local tope = PARCIAL[e.id] and g.total * PARCIAL[e.id]
		if i == #l or not (roto or tope) then Dar(e, resto, g) break end
		local parte = min(tope or max(e.cap - e.uso, 0), resto)
		Dar(e, parte, g)
		resto = resto - parte
		if resto <= 0 then break end
	end
	-- un solo escudo, visto desde que se puso y roto ahora: ya sabemos cuánto aguantan los de este jugador
	local e = l[1]
	if #l == 1 and e.fin and e.entero and not PARCIAL[e.id] and e.id ~= EGIDA and e.id ~= VALANYR then
		S.aprendido[e.src .. e.id] = e.uso
		e.cap = e.uso
	end
end

local acum = 0
local f = CreateFrame("Frame")
function S:Procesar(todo)
	local ahora = GetTime()
	while self.cola[1] and (todo or ahora - self.cola[1].t >= 0.2) do Repartir(table.remove(self.cola, 1)) end
	for dst, l in pairs(self.de) do
		for i = #l, 1, -1 do
			local e = l[i]
			if e.fin and ahora - e.fin > 0.6 then
				-- se fue sin un golpe en ese momento: caducó con algo dentro
				if not e.golpe or math.abs(e.fin - e.golpe) > 0.25 then Sobrante(e) end
				table.remove(l, i)
			end
		end
		if #l == 0 then self.de[dst] = nil end
	end
end
f:SetScript("OnUpdate", function(_, el)
	acum = acum + el
	if acum < 0.1 then return end
	acum = 0
	S:Procesar()
end)

--- Escudos que ya estaban puestos (antes del combate o al entrar en el grupo)
function S:Mirar()
	for u in A.Grupo:Unidades() do
		local g = UnitGUID(u)
		if g then
			for i = 1, 40 do
				local n, _, _, _, _, _, _, c, _, _, id = UnitAura(u, i, "HELPFUL")
				if not n then break end
				local src = c and UnitGUID(c)
				if id and ns.Escudos[id] and src and not Buscar(g, id, src) then self:Pon(g, (UnitName(u)), id, src, true) end
			end
		end
	end
end
