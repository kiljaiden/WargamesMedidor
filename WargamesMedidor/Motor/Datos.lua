--[[ Wargames Medidor - Motor/Datos.lua
     Almacén. Todo lo medido usa la misma forma, así cualquier modo se pinta, detalla, anuncia y compara igual:
       jugador.m[medida]          total
       jugador.d[medida][clave]   detalle por hechizo { n veces, t total, c críticos, x máximo, i mínimo, id, p mascota, e escuela }
       jugador.o[medida][nombre]  reparto por objetivo u origen
       jugador.s[serie][tramo]    línea de tiempo (tramos de 2 s)                                                     ]]
local _, ns = ...
local A = ns.A
local D = { TRAMO = 2 }
A.Datos = D

local function Segmento(nombre)
	return { n = nombre, hora = time(), ini = GetTime(), dur = 0, j = {}, e = {}, s = {}, muertes = {} }
end

function D:Cargar()
	local g = WargamesMedidorPJ
	g.historial = g.historial or {}
	self.historial = g.historial          -- [1] es el más reciente
	self.total = g.total or Segmento("Total")
	g.total = self.total
	self.actual = nil                     -- solo mientras hay combate
end

function D:Nuevo()
	self.actual = Segmento("Combate")
	self.total.desde = self.total.dur
	return self.actual
end

function D:Reiniciar()
	self.total = Segmento("Total")
	WargamesMedidorPJ.total = self.total
	wipe(self.historial)
	if self.actual then self.actual = Segmento(self.actual.n) ; self.total.desde = 0 end
	A:Avisar("DATOS")
end

--- Segmento que pide una ventana: "actual" (o el último), "total" o un número del historial
function D:Segmento(ref)
	if self.prueba then return self.prueba end
	if ref == "total" then return self.total end
	if type(ref) == "number" then return self.historial[ref] or self.historial[1] end
	return self.actual or self.historial[1]
end
function D:Duracion(seg)
	if not seg then return 1 end
	if self.actual and seg == self.actual then return math.max(GetTime() - seg.ini, 1) end
	if self.actual and seg == self.total then return math.max((seg.desde or 0) + GetTime() - self.actual.ini, 1) end
	return math.max(seg.dur or 1, 1)
end

-- ---------------------------------------------------------------- escribir
local function Ficha(t, k, nombre, clase)
	local j = t[k]
	if not j then j = { n = nombre, c = clase, g = k, m = {}, d = {}, o = {}, s = {}, act = 0 }; t[k] = j end
	if clase and not j.c then j.c = clase end
	return j
end

local function Escribir(j, med, cant, clave, id, obj, crit, pet, esc, veces)
	j.m[med] = (j.m[med] or 0) + cant
	if clave then
		local d = j.d[med]
		if not d then d = {}; j.d[med] = d end
		if pet then clave = pet .. ":" .. clave end
		local h = d[clave]
		if not h then h = { n = 0, t = 0, id = id, p = pet, e = esc }; d[clave] = h end
		h.n = h.n + (veces or 1)
		h.t = h.t + cant
		if crit then h.c = (h.c or 0) + 1 end
		if cant > (h.x or 0) then h.x = cant end
		if cant > 0 and cant < (h.i or 1e12) then h.i = cant end
	end
	if obj then
		local o = j.o[med]
		if not o then o = {}; j.o[med] = o end
		o[obj] = (o[obj] or 0) + cant
	end
end

--- Suma a un jugador, en el combate actual y en el total
function D:Suma(p, med, cant, clave, id, obj, crit, pet, esc, veces)
	if not self.actual then return end
	Escribir(Ficha(self.actual.j, p.g, p.n, p.c), med, cant, clave, id, obj, crit, pet, esc, veces)
	Escribir(Ficha(self.total.j, p.g, p.n, p.c), med, cant, clave, id, obj, crit, pet, esc, veces)
end
--- Igual para un enemigo (se juntan por nombre)
function D:SumaE(nombre, med, cant, clave, id, obj, crit, esc, veces)
	if not self.actual or not nombre then return end
	Escribir(Ficha(self.actual.e, nombre, nombre), med, cant, clave, id, obj, crit, nil, esc, veces)
	Escribir(Ficha(self.total.e, nombre, nombre), med, cant, clave, id, obj, crit, nil, esc, veces)
end
--- Línea de tiempo del combate actual (del jugador y de la banda)
function D:Serie(p, serie, cant)
	local a = self.actual
	if not a then return end
	local i = math.floor((GetTime() - a.ini) / self.TRAMO) + 1
	local j = Ficha(a.j, p.g, p.n, p.c)
	local t = j.s[serie]; if not t then t = {}; j.s[serie] = t end
	t[i] = (t[i] or 0) + cant
	t = a.s[serie]; if not t then t = {}; a.s[serie] = t end
	t[i] = (t[i] or 0) + cant
end
--- Tiempo activo: huecos de más de 3,5 s no cuentan
function D:Activo(p)
	local a = self.actual
	if not a then return end
	local ahora = GetTime()
	local j = Ficha(a.j, p.g, p.n, p.c)
	local mas = math.min(ahora - (j.ult or ahora - 1.5), 3.5)
	j.ult = ahora
	j.act = (j.act or 0) + mas
	local t = Ficha(self.total.j, p.g, p.n, p.c)
	t.act = (t.act or 0) + mas
end

-- ---------------------------------------------------------------- cerrar un combate
function D:Cerrar(guardar)
	local a = self.actual
	if not a then return end
	a.dur = math.max(GetTime() - a.ini, 1)
	self.total.dur = (self.total.desde or 0) + a.dur
	self.actual = nil
	if guardar then
		for _, j in pairs(a.j) do j.ult = nil end
		table.insert(self.historial, 1, a)
		for _, v in ipairs(A.db.ventanas) do   -- quien mira un combate viejo lo sigue viendo
			if type(v.segmento) == "number" then v.segmento = math.min(v.segmento + 1, A.db.guardar) end
		end
		while #self.historial > A.db.guardar do table.remove(self.historial) end
	end
	A:Avisar("DATOS")
	return a
end
function D:Borrar(i)
	table.remove(self.historial, i)
	for _, v in ipairs(A.db.ventanas) do
		if v.segmento == i then v.segmento = "actual"
		elseif type(v.segmento) == "number" and v.segmento > i then v.segmento = v.segmento - 1 end
	end
	A:Avisar("DATOS")
end

--- Suma todos los jugadores de un segmento para una medida
function D:Banda(seg, med)
	local t = 0
	for _, j in pairs(seg.j) do t = t + (j.m[med] or 0) end
	return t
end
