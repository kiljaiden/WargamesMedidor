--[[ Wargames Medidor - UI/Medidor.lua
     Las ventanas de barras: cabecera que enseña los botones al pasar el ratón, tu fila siempre a la vista, pie con el
     pulso de la banda en vivo e imán entre ventanas. El dibujo de cada vista está en UI/Estilos.lua.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local V = { lista = {} }
A.Medidor = V

local CAB, PIE = 24, 24
local GRIS = "|cffb0a890"

local function EsMia(r) return (r.j and (r.j.yo or r.j.g == UnitGUID("player"))) or r.k == UnitName("player") end
V.EsMia = EsMia

-- ---------------------------------------------------------------- textos
function V.Derecha(modo, seg)
	local dur = A.Datos:Duracion(seg)
	return function(r, suma)
		if r.t then return r.t end
		if modo.f == "pct" then return A.Pct(r.v) end
		local s = A.Num(r.v)
		local e = {}
		if modo.tasa and A.db.colPorSegundo then e[#e + 1] = A.Num(r.v / (r.j and modo.med and A.Modos.DurDe(r.j, dur) or dur)) end
		if A.db.colPorcentaje and (suma or 0) > 0 then e[#e + 1] = A.Pct(r.v / suma * 100) end
		return #e > 0 and (s .. "  " .. GRIS .. table.concat(e, "  ") .. "|r") or s
	end
end

function V:Ayuda(modo, seg, r, tt)
	local cr, cg, cb = A.Color(r.c)
	tt:AddLine(r.n, cr, cg, cb)
	if not seg then return end
	local j, dur = r.j, A.Datos:Duracion(seg)
	if j then
		if modo.extra == "absor" or modo.id == "hps" then
			local c, a, e = j.m.cura or 0, j.m.absor or 0, j.m.exceso or 0
			local t = math.max(c + a, 1)
			tt:AddDoubleLine("Curado", A.Num(c) .. "  " .. A.Pct(c / t * 100), 0.9, 0.9, 0.9, 0.5, 1, 0.5)
			tt:AddDoubleLine("Absorbido por sus escudos", A.Num(a) .. "  " .. A.Pct(a / t * 100), 0.9, 0.9, 0.9, 1, 0.8, 0.35)
			tt:AddDoubleLine("Sobrante", A.Num(e) .. "  " .. A.Pct(e / math.max(c + e, 1) * 100), 0.9, 0.9, 0.9, 0.7, 0.7, 0.7)
		end
		local det, suma = A.Modos:Detalle(modo, seg, j)
		if #det > 0 then
			tt:AddLine(" ")
			for i = 1, math.min(#det, 6) do
				local d = det[i]
				tt:AddDoubleLine(d.n, modo.aura and A.Pct(d.v) or (A.Num(d.v) .. "  " .. A.Pct(d.v / math.max(suma, 1) * 100)), 1, 1, 1, 0.9, 0.85, 0.7)
			end
		end
		if not modo.aura then
			local ob, so = A.Modos:Objetivos(modo, seg, j)
			if #ob > 0 then
				tt:AddLine(" ")
				for i = 1, math.min(#ob, 3) do tt:AddDoubleLine("> " .. tostring(ob[i].n), A.Pct(ob[i].v / math.max(so, 1) * 100), 0.75, 0.75, 0.75, 0.75, 0.75, 0.75) end
			end
		end
		tt:AddLine(" ")
		tt:AddDoubleLine("Tiempo activo", A.Pct(math.min((j.act or 0) / dur * 100, 100)), 0.6, 0.6, 0.6, 0.6, 0.6, 0.6)
		tt:AddLine("Clic: abrir su ficha", 0.6, 0.6, 0.6)
	elseif r.de then
		local q, suma = A.Modos:Quienes(r)
		for i = 1, math.min(#q, 8) do
			local a, b, c = A.Color(q[i].c)
			tt:AddDoubleLine(q[i].n, A.Num(q[i].v) .. "  " .. A.Pct(q[i].v / math.max(suma, 1) * 100), a, b, c, 1, 1, 1)
		end
		tt:AddLine("Clic: ver quién", 0.6, 0.6, 0.6)
	end
end

-- ---------------------------------------------------------------- menú de combates
function V.NombreSeg(seg, ref)
	if A.Datos.prueba then return "Prueba: Panzachancro" end
	if ref == "total" then return "Total" end
	if not seg then return "Sin datos" end
	return seg.n
end
function V:MenuSegmentos(ancla, elegido, fn, completo)
	local it = {
		{ n = "Combate actual", der = A.Datos.actual and "en curso" or "o el último", marca = elegido == "actual", fn = function() fn("actual") end },
		{ n = "Total de la sesión", der = A.Tiempo(A.Datos.total.dur), marca = elegido == "total", fn = function() fn("total") end },
	}
	for i, s in ipairs(A.Datos.historial) do
		local c = s.jefe and (s.exito and "|cff73d966" or "|cffe64d38") or "|cffa8a08c"
		it[#it + 1] = { n = c .. s.n .. "|r", der = (s.jefe and (s.exito and "victoria  " or "derrota  ") or "") .. A.Tiempo(s.dur) .. "  " .. date("%H:%M", s.hora),
			marca = elegido == i, fn = function() fn(i) end, x = completo and function() A.Datos:Borrar(i) end or nil }
	end
	T:Menu(ancla, it, 310)
end

function V:MenuVistas(ancla, w)
	local it = {}
	for _, e in ipairs(A.Estilos.lista) do
		it[#it + 1] = { n = e.n, ico = e.ico, marca = w.v.estilo == e.id, fn = function() w.v.estilo = e.id; V:Aplicar() end }
	end
	it[#it + 1] = { n = w.v.marco and "Quitar el fondo" or "Poner fondo", ico = A.MEDIA .. "v_flotante", titulo = true, fn = function() w.v.marco = not w.v.marco; V:Aplicar() end }
	T:Menu(ancla, it, 190)
end

-- ---------------------------------------------------------------- crear una ventana
local function Iman(w)
	local f, D = w.f, 14
	local e = f:GetEffectiveScale()
	local l, r, t, b = f:GetLeft() * e, f:GetRight() * e, f:GetTop() * e, f:GetBottom() * e
	local dx, dy
	local function Mira(a, c, cur) local d = c - a; if math.abs(d) < D and (not cur or math.abs(d) < math.abs(cur)) then return d end return cur end
	for _, o in ipairs(V.lista) do
		if o ~= w and o.f:IsShown() then
			local oe = o.f:GetEffectiveScale()
			local ol, orr, ot, ob = o.f:GetLeft() * oe, o.f:GetRight() * oe, o.f:GetTop() * oe, o.f:GetBottom() * oe
			if b < ot + D and t > ob - D then dx = Mira(l, orr + 2, Mira(r, ol - 2, Mira(l, ol, Mira(r, orr, dx)))) end
			if l < orr + D and r > ol - D then dy = Mira(t, ob - 2, Mira(b, ot + 2, Mira(t, ot, Mira(b, ob, dy)))) end
		end
	end
	if dx or dy then
		local x, y = l + (dx or 0), t + (dy or 0)
		f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / e, y / e)
	end
end

local function Guardar(w)
	A.GuardarPunto(w.f, w.v.pos)
	w.v.ancho = math.floor(w.f:GetWidth() + 0.5)
	if w.v.estilo ~= "linea" then w.v.alto = math.floor(w.f:GetHeight() + 0.5) end
end

local function Crear(v)
	local w = { v = v }
	local f = CreateFrame("Frame", nil, UIParent)
	w.f = f
	f:SetFrameStrata("LOW"); f:SetToplevel(true); f:SetMovable(true); f:SetResizable(true); f:SetClampedToScreen(true); f:EnableMouse(true)
	f:SetMinResize(170, 26); f:SetMaxResize(700, 900)
	f:SetBackdrop({ bgFile = A.MEDIA .. "fondo", edgeFile = T.BLANCO, tile = true, tileSize = 256, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
	T:Vestir(function()
		local r, g, b = T:C("fondo"); f:SetBackdropColor(r * 1.5, g * 1.5, b * 1.5, v.marco and v.alfa or 0)
		r, g, b = T:C("borde"); f:SetBackdropBorderColor(r, g, b, v.marco and math.min(v.alfa + 0.1, 1) or 0)
	end)

	-- cabecera
	local cab = CreateFrame("Button", nil, f); w.cab = cab
	cab:SetPoint("TOPLEFT", 1, -1); cab:SetPoint("TOPRIGHT", -1, -1); cab:SetHeight(CAB)
	cab:RegisterForDrag("LeftButton"); cab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	local g = T:Textura(cab, "BACKGROUND", "cabecera", "acento", 0.26); g:SetAllPoints()
	local ln = T:Textura(cab, "ARTWORK", "linea", "acento", 0.85); ln:SetHeight(2); ln:SetPoint("BOTTOMLEFT"); ln:SetPoint("BOTTOMRIGHT")
	w.ico = cab:CreateTexture(nil, "ARTWORK"); w.ico:SetWidth(17); w.ico:SetHeight(17); w.ico:SetPoint("LEFT", 4, 1); w.ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	w.dato = T:Texto(cab, 10, "tenue", "RIGHT"); w.dato:SetPoint("RIGHT", -6, 1)
	w.titulo = T:Texto(cab, 12, "texto"); w.titulo:SetPoint("LEFT", 26, 1); w.titulo:SetHeight(15); w.titulo:SetPoint("RIGHT", w.dato, "LEFT", -6, 0)
	cab:SetScript("OnDragStart", function() if not v.fijada then f:StartMoving() end end)
	cab:SetScript("OnDragStop", function() f:StopMovingOrSizing(); Iman(w); Guardar(w) end)
	cab:SetScript("OnClick", function(_, k)
		if w.quien then w.quien = nil; V:Pintar(w) else A.Selector:Abrir(w) end
	end)

	-- botones que salen al pasar el ratón
	local bot = CreateFrame("Frame", nil, cab); w.bot = bot
	bot:SetPoint("RIGHT", -2, 1); bot:SetHeight(20); bot:SetWidth(6 * 19)
	local defs = {
		{ "ajustes", "Centro de mando", function()
			for i, o in ipairs(V.lista) do if o == w then A.Opciones:Abrir(i) end end
		end },
		{ "vista", "Cambiar de vista", function(b) V:MenuVistas(b, w) end, "Termómetro, orbes, velocímetro, carrera y más." },
		{ "reinicio", "Borrar los datos", function() A.Datos:Reiniciar() end, "Vacía el total y el historial de combates." },
		{ "anunciar", "Mandar al chat", function() A.Anuncio:Abrir(w) end },
		{ "reloj", "Elegir combate", function(b) V:MenuSegmentos(b, v.segmento, function(s) v.segmento = s; w.quien = nil; V:Pintar(w) end, true) end },
		{ "ficha", "Mi ficha", function()
			local s = A.Datos:Segmento(v.segmento)
			if not s then return end
			for _, j in pairs(s.j) do if j.yo or j.g == UnitGUID("player") then A.Ficha:Abrir(s, j) return end end
		end },
	}
	for i, d in ipairs(defs) do
		local b = T:Glifo(bot, d[1], 18, d[2], d[3], d[4])
		b:SetPoint("RIGHT", -(i - 1) * 19, 0)
	end
	bot:Hide()

	-- barras
	w.barras = T:Lista(f, {
		alto = function() return v.altoBarra end, sep = function() return v.sep end, numero = true,
		delgada = function() return v.estilo == "lista" end,
		propia = EsMia,
		texto = function(r, suma) return w.der and w.der(r, suma) or A.Num(r.v) end,
		ayuda = function(r, tt) V:Ayuda(A.Modos:De(w.quien and (({ curaHechizo = "curacion", recHechizo = "recibido" })[v.modo] or "dano") or v.modo), A.Datos:Segmento(v.segmento), r, tt) end,
		clic = function(r, k)
			if k == "RightButton" then
				if w.quien then w.quien = nil; V:Pintar(w) else A.Selector:Abrir(w) end
			elseif r.j then A.Ficha:Abrir(A.Datos:Segmento(v.segmento), r.j, v.modo)
			elseif r.de then w.quien = r.k; V:Pintar(w) end
		end,
	})
	w.o = w.barras.o
	w.vacio = T:Texto(f, 11, "tenue", "CENTER"); w.vacio:SetPoint("CENTER", 0, 4)
	w.vacio:SetText("Esperando combate")

	-- una sola línea
	w.linea = T:Texto(f, 11, "texto"); w.linea:SetHeight(15); w.linea:Hide()

	-- pie con el pulso de la banda
	local pie = CreateFrame("Button", nil, f); w.pie = pie
	pie:SetPoint("BOTTOMLEFT", 1, 1); pie:SetPoint("BOTTOMRIGHT", -1, 1); pie:SetHeight(PIE)
	w.pulso = T:Grafica(pie, 60); w.pulso:SetPoint("TOPLEFT", 0, 0); w.pulso:SetPoint("BOTTOMRIGHT", 0, 0)
	local enc = CreateFrame("Frame", nil, pie); enc:SetAllPoints(); enc:SetFrameLevel(pie:GetFrameLevel() + 3)
	w.pieDer = T:Texto(enc, 10, "texto", "RIGHT"); w.pieDer:SetPoint("RIGHT", -16, 0)
	w.pieIzq = T:Texto(enc, 10, "texto"); w.pieIzq:SetPoint("LEFT", 6, 0); w.pieIzq:SetPoint("RIGHT", w.pieDer, "LEFT", -6, 0); w.pieIzq:SetHeight(13)
	pie:SetScript("OnClick", function(s) V:MenuSegmentos(s, v.segmento, function(x) v.segmento = x; w.quien = nil; V:Pintar(w) end, true) end)
	T:Ayuda(pie, "Elegir combate", "La gráfica es el ritmo de toda la banda, segundo a segundo.")

	-- tirador de tamaño
	w.tira = T:Glifo(f, "agarre", 14, nil, function() end)
	w.tira:SetPoint("BOTTOMRIGHT", -1, 1); w.tira:SetFrameLevel(f:GetFrameLevel() + 8)
	w.tira:SetScript("OnMouseDown", function() if not v.fijada then f:StartSizing("BOTTOMRIGHT") end end)
	w.tira:SetScript("OnMouseUp", function() f:StopMovingOrSizing(); Guardar(w); V:Pintar(w) end)

	f:SetScript("OnUpdate", function(_, el)
		w.ac = (w.ac or 0) + el
		if w.ac < 0.1 then return end
		w.ac = 0
		local dentro = MouseIsOver(f)
		if dentro ~= w.dentro then
			w.dentro = dentro
			if dentro then bot:Show(); w.dato:Hide(); w.linea:SetPoint("RIGHT", w.cab, "RIGHT", -120, 1)
			else
				bot:Hide(); w.linea:SetPoint("RIGHT", w.cab, "RIGHT", -6, 1)
				if v.estilo ~= "linea" then w.dato:Show() end
			end
			local a = (v.marco or dentro) and 1 or 0   -- sin fondo: cabecera y pie solo con el ratón encima
			cab:SetAlpha(a); w.pie:SetAlpha(a)
			if dentro and not v.fijada then w.tira:Show() else w.tira:Hide() end
		end
	end)
	w.tira:Hide()
	return w
end

local function Vestir(w)
	local v, f = w.v, w.f
	f:SetScale(v.escala)
	f:SetWidth(v.ancho)
	A.Colocar(f, v.pos)
	local linea = v.estilo == "linea"
	f:SetHeight(linea and 26 or math.max(v.alto, 60))
	w.linea:ClearAllPoints()
	if linea then
		w.barras:Hide(); w.pie:Hide(); w.linea:Show(); w.titulo:Hide(); w.dato:Hide()
		w.linea:SetPoint("LEFT", w.cab, "LEFT", 26, 1); w.linea:SetPoint("RIGHT", w.cab, "RIGHT", -6, 1)
	else
		if A.Estilos.por[v.estilo] then w.barras:Hide() else w.barras:Show() end
		w.linea:Hide(); w.titulo:Show(); w.dato:Show()
		if v.pie then w.pie:Show() else w.pie:Hide() end
		w.barras:ClearAllPoints()
		w.barras:SetPoint("TOPLEFT", 4, -(CAB + 4))
		w.barras:SetPoint("BOTTOMRIGHT", -4, (v.pie and PIE or 0) + 4)
	end
	for id, m in pairs(w.vistas or {}) do if id ~= v.estilo then m:Hide() end end
	w.dentro = nil
end

-- ---------------------------------------------------------------- pintar
function V:Pintar(w)
	local v = w.v
	if not w.f:IsShown() then return end
	local modo, seg = A.Modos:De(v.modo), A.Datos:Segmento(v.segmento)
	local filas, suma, maximo = A.Modos:Filas(modo, seg)
	local nombre = modo.n
	if w.quien then
		local fila
		for _, r in ipairs(filas) do if r.k == w.quien then fila = r break end end
		if fila then filas, suma, maximo = A.Modos:Quienes(fila); nombre = "< " .. fila.n else w.quien = nil end
	end
	local dur = A.Datos:Duracion(seg)
	w.der = V.Derecha(modo, seg)
	w.ico:SetTexture(modo.ico)

	if v.estilo == "linea" then
		local t = {}
		for i = 1, math.min(#filas, math.max(math.floor(v.ancho / 95), 1)) do
			local r = filas[i]
			t[i] = A.Hex(A.Color(r.c)) .. r.n .. "|r " .. (modo.f == "pct" and A.Pct(r.v) or (A.Num(r.v) .. ((modo.tasa and A.db.colPorSegundo and dur > 0) and (" " .. GRIS .. "(" .. A.Num(r.v / dur) .. ")|r") or "")))
		end
		w.linea:SetText(#t > 0 and table.concat(t, GRIS .. "  ·  |r") or modo.n)
		w.vacio:Hide()
		return
	end
	w.titulo:SetText(nombre)
	w.dato:SetText((modo.tasa and suma > 0) and (A.Num(suma) .. "  " .. A.Tiempo(dur)) or (seg and A.Tiempo(dur) or ""))
	if A.Estilos.por[v.estilo] then
		w.vivo = (A.Datos.actual ~= nil and seg == A.Datos.actual) or A.Datos.prueba ~= nil
		local m = A.Estilos:Marco(w, w.f, v.estilo)
		m:SetAllPoints(w.barras); m:Show()
		A.Estilos:Poner(m, filas, maximo, modo, dur)
	else w.barras:Poner(filas, suma, maximo) end
	if #filas == 0 then
		w.vacio:SetText(seg and "Nada que mostrar aquí" or "Esperando combate"); w.vacio:Show()
	else w.vacio:Hide() end

	if v.pie then
		local sana = modo.cat == "Sanación"
		w.pieIzq:SetText(V.NombreSeg(seg, v.segmento))
		local serie = seg and seg.s and seg.s[sana and "cura" or "dano"]
		local tot = seg and (sana and (A.Datos:Banda(seg, "cura") + A.Datos:Banda(seg, "absor")) or A.Datos:Banda(seg, "dano")) or 0
		w.pieDer:SetText(tot > 0 and (A.Num(tot / dur) .. GRIS .. (sana and " SPS" or " DPS") .. "|r") or "")
		if serie then
			-- los últimos 2 minutos, suavizados
			local n = math.floor(dur / A.Datos.TRAMO)
			local ini = math.max(n - 60, 0)
			local s, mx = {}, 1
			for i = 1, n - ini do
				local k = ini + i
				s[i] = ((serie[k - 1] or serie[k] or 0) + (serie[k] or 0) * 2 + (serie[k + 1] or serie[k] or 0)) / 4
				if s[i] > mx then mx = s[i] end
			end
			w.pulso:Capa("p", s, #s, mx * 1.15, T:C(sana and "cura" or "acento"))
		else w.pulso:Quitar("p") end
	end
end

function V:Refrescar() for _, w in ipairs(self.lista) do self:Pintar(w) end end

-- ---------------------------------------------------------------- gestión
function V:Aplicar()
	for i, v in ipairs(A.db.ventanas) do
		if not self.lista[i] then self.lista[i] = Crear(v) end
		Vestir(self.lista[i])
	end
	T:Aplicar()
	self:Visibilidad()
	self:Refrescar()
end
function V:Visibilidad()
	local o = A.db.ocultar
	local fuera = not A.Datos.prueba and ((o == "combate" and A.Datos.actual) or (o == "fuera" and not A.Datos.actual) or (o == "solo" and A.Grupo:Cuantos() == 1))
	for _, w in ipairs(self.lista) do if w.v.oculta or fuera then w.f:Hide() else w.f:Show() end end
end
function V:Nueva(modo)
	if #A.db.ventanas >= 8 then A:Print("ocho ventanas son el máximo.") return end
	local v = A.Copiar(A.VENTANA)
	local n = #A.db.ventanas
	if n > 0 then
		local u = A.db.ventanas[n]
		v = A.Copiar(u); v.oculta = false
		v.pos[3], v.pos[4] = v.pos[3] - 30, v.pos[4] + 30
	end
	v.modo, v.segmento = modo or (n == 1 and "curacion" or "dano"), "actual"
	if v.modo == "curacion" and v.estilo == "termometro" then v.estilo = "orbes" end
	A.db.ventanas[n + 1] = v
	self:Aplicar()
	return n + 1
end
--- Sustituye todas las ventanas por otras (configuraciones de un clic)
function V:Cambiar(l)
	for _, w in ipairs(self.lista) do w.f:Hide() end
	wipe(self.lista)
	A.db.ventanas = l
	self:Aplicar()
end
function V:Eliminar(i)
	if #A.db.ventanas <= 1 then A:Print("tiene que quedar al menos una ventana.") return end
	local w = table.remove(self.lista, i)
	table.remove(A.db.ventanas, i)
	w.f:Hide()
	self:Aplicar()
end
function V:Alternar()
	local alguna
	for _, v in ipairs(A.db.ventanas) do if not v.oculta then alguna = true end end
	for _, v in ipairs(A.db.ventanas) do v.oculta = alguna or false end
	self:Visibilidad(); self:Refrescar()
end
function V:Mostrar()
	for _, v in ipairs(A.db.ventanas) do v.oculta = false end
	self:Visibilidad(); self:Refrescar()
end
function V:VolverActual()
	for _, w in ipairs(self.lista) do if type(w.v.segmento) == "number" then w.v.segmento = "actual" end; w.quien = nil end
end
function V:PorRol()
	if not A.db.autoModo or not self.lista[1] then return end
	local v = self.lista[1].v
	v.modo = A.Grupo:SoySanador() and "curacion" or "dano"
	self:Pintar(self.lista[1])
end

function V:Iniciar()
	self:Aplicar()
	local ac = 0
	CreateFrame("Frame"):SetScript("OnUpdate", function(_, el)
		ac = ac + el
		if ac < A.db.intervalo then return end
		ac = 0
		local vivo = A.Datos.actual or A.Datos.prueba
		for _, w in ipairs(V.lista) do
			if vivo or A.Modos:De(w.v.modo).vivo then V:Pintar(w) end
		end
	end)
	A:Escuchar("DATOS", function() for _, w in ipairs(V.lista) do w.quien = nil end; V:Visibilidad(); V:Refrescar() end)
	A:Escuchar("COMBATE", function() V:Visibilidad(); V:Refrescar() end)
	A:Escuchar("GRUPO", function() V:Visibilidad() end)
	A:On("ACTIVE_TALENT_GROUP_CHANGED", function() A:Despues(1, function() V:PorRol() end) end)
	A:Despues(3, function() V:PorRol() end)
end

-- Registro común de estilo (lo administra JaidenUI+). "" y 1 son los valores de serie.
do
	local E = _G.WargamesEstilo or {}; _G.WargamesEstilo = E; E.addons = E.addons or {}
	E.addons[A.ADDON] = {
		claves = function() return { font = true, letra = true, barra = true, escala = true } end,
		leer = function()
			local d = A.db; if not d then return end
			return { font = d.fuente ~= A.DEFAULTS.fuente and d.fuente or "", letra = d.tamTexto / A.DEFAULTS.tamTexto,
				barra = d.textura ~= A.DEFAULTS.textura and d.textura or "", escala = d.ventanas[1] and d.ventanas[1].escala or 1 }
		end,
		poner = function(t)
			local d = A.db; if not d then return end
			if t.font then d.fuente = t.font ~= "" and t.font or A.DEFAULTS.fuente end
			if t.barra then d.textura = t.barra ~= "" and t.barra or A.DEFAULTS.textura end
			if t.letra then d.tamTexto = math.max(8, math.min(16, math.floor(A.DEFAULTS.tamTexto * t.letra + 0.5))) end
			if t.escala then for _, v in ipairs(d.ventanas) do v.escala = t.escala end end
			A.Medidor:Cambiar(d.ventanas)
		end,
	}
end
