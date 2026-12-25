--[[ Wargames Medidor - UI/Tema.lua
     Pieles, letras y piezas: botones, lista de barras animadas, gráficas y menús. Todo se repinta al cambiar de piel.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = {}
A.Tema = T

local BLANCO = "Interface\\Buttons\\WHITE8X8"
T.BLANCO = BLANCO
T.pieles = {
	forja    = { n = "Forja", fondo = { 0.055, 0.047, 0.040 }, panel = { 0.110, 0.092, 0.072 }, borde = { 0.42, 0.32, 0.17 }, acento = { 0.95, 0.70, 0.16 } },
	cristal  = { n = "Cristal", fondo = { 0.035, 0.040, 0.050 }, panel = { 0.090, 0.100, 0.120 }, borde = { 0.20, 0.23, 0.28 }, acento = { 0.82, 0.87, 0.95 } },
	escarcha = { n = "Escarcha", fondo = { 0.025, 0.050, 0.080 }, panel = { 0.050, 0.100, 0.150 }, borde = { 0.18, 0.38, 0.52 }, acento = { 0.42, 0.82, 1.00 } },
	sombra   = { n = "Sombra", fondo = { 0.050, 0.030, 0.075 }, panel = { 0.100, 0.065, 0.145 }, borde = { 0.34, 0.22, 0.48 }, acento = { 0.76, 0.52, 1.00 } },
	clase    = { n = "Color de mi clase", fondo = { 0.045, 0.045, 0.048 }, panel = { 0.095, 0.095, 0.102 }, borde = { 0.25, 0.25, 0.27 } },
}
T.ordenPieles = { "forja", "cristal", "escarcha", "sombra", "clase" }
T.fijos = { texto = { 0.95, 0.92, 0.85 }, tenue = { 0.66, 0.62, 0.54 }, rojo = { 0.90, 0.30, 0.22 }, verde = { 0.45, 0.85, 0.40 },
	dano = { 1.00, 0.42, 0.22 }, cura = { 0.35, 0.88, 0.45 }, recibido = { 0.72, 0.40, 0.95 }, absor = { 0.95, 0.74, 0.28 } }

function T:C(k)
	local c = self.fijos[k]
	if not c then
		local p = self.pieles[A.db.skin] or self.pieles.forja
		c = p[k]
		if not c then   -- acento de la piel «clase»
			local _, cl = UnitClass("player")
			return A.Color(cl)
		end
	end
	return c[1], c[2], c[3]
end

-- ---------------------------------------------------------------- repintado
local vestidos, textos = {}, {}
function T:Vestir(fn) vestidos[#vestidos + 1] = fn; fn() end
function T:Aplicar()
	for _, fn in ipairs(vestidos) do fn() end
	for _, t in ipairs(textos) do t[1]:SetFont(self:Fuente(), math.max(t[2] + (A.db.tamTexto - 11), 7), "") end
end
function T:Fuente() return A.db.fuente end

function T:Texto(padre, tam, color, justo)
	local fs = padre:CreateFontString(nil, "OVERLAY")
	tam = tam or 11
	fs:SetFont(self:Fuente(), math.max(tam + (A.db.tamTexto - 11), 7), "")
	if not fs:GetFont() then fs:SetFont("Fonts\\FRIZQT__.TTF", tam, "") end
	fs:SetShadowOffset(1, -1); fs:SetShadowColor(0, 0, 0, 0.9)
	fs:SetJustifyH(justo or "LEFT")
	textos[#textos + 1] = { fs, tam }
	self:Vestir(function() fs:SetTextColor(T:C(color or "texto")) end)
	return fs
end

function T:Panel(f, fondo, borde, alfa)
	f:SetBackdrop({ bgFile = BLANCO, edgeFile = BLANCO, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
	self:Vestir(function()
		local r, g, b = T:C(fondo or "panel")
		f:SetBackdropColor(r, g, b, f.alfa or alfa or 0.96)
		r, g, b = T:C(borde or "borde")
		f:SetBackdropBorderColor(r, g, b, 1)
	end)
end

function T:Textura(padre, capa, archivo, color, alfa)
	local t = padre:CreateTexture(nil, capa or "ARTWORK")
	t:SetTexture(archivo and A.MEDIA .. archivo or BLANCO)
	if color then self:Vestir(function() local r, g, b = T:C(color); t:SetVertexColor(r, g, b, alfa or 1) end) end
	return t
end

function T:Ayuda(f, titulo, texto)
	f:HookScript("OnEnter", function(s)
		GameTooltip:SetOwner(s, "ANCHOR_TOP")
		GameTooltip:AddLine(type(titulo) == "function" and titulo() or titulo, 1, 0.82, 0)
		local t = type(texto) == "function" and texto() or texto
		if t then GameTooltip:AddLine(t, 1, 1, 1, true) end
		GameTooltip:Show()
	end)
	f:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Botón con dibujo
function T:Glifo(padre, glifo, tam, titulo, fn, texto)
	local b = CreateFrame("Button", nil, padre)
	b:SetWidth(tam); b:SetHeight(tam)
	local t = b:CreateTexture(nil, "ARTWORK")
	t:SetTexture(A.MEDIA .. "g_" .. glifo); t:SetPoint("CENTER"); t:SetWidth(tam - 4); t:SetHeight(tam - 4)
	b.t = t
	local function Normal() local r, g, bb = T:C("tenue"); t:SetVertexColor(r, g, bb, 1) end
	self:Vestir(Normal)
	b:SetScript("OnEnter", function() local r, g, bb = T:C("acento"); t:SetVertexColor(r, g, bb, 1) end)
	b:SetScript("OnLeave", Normal)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(s, k) PlaySound("igMainMenuOptionCheckBoxOn"); fn(s, k) end)
	if titulo then self:Ayuda(b, titulo, texto) end
	return b
end

-- Botón de texto. b:Marcar(true) lo deja encendido
function T:Boton(padre, texto, w, h, fn)
	local b = CreateFrame("Button", nil, padre)
	b:SetWidth(w); b:SetHeight(h or 22)
	self:Panel(b, "panel")
	local luz = self:Textura(b, "ARTWORK", "cabecera", "acento", 0.35)
	luz:SetPoint("TOPLEFT", 1, -1); luz:SetPoint("BOTTOMRIGHT", -1, 1); luz:Hide()
	local linea = self:Textura(b, "ARTWORK", nil, "acento")
	linea:SetHeight(2); linea:SetPoint("BOTTOMLEFT", 1, 1); linea:SetPoint("BOTTOMRIGHT", -1, 1); linea:Hide()
	local fs = self:Texto(b, 11, "texto", "CENTER")
	fs:SetPoint("LEFT", 4, 0); fs:SetPoint("RIGHT", -4, 0); fs:SetHeight(14)
	fs:SetText(texto)
	b.fs = fs
	b:SetScript("OnEnter", function() luz:Show() end)
	b:SetScript("OnLeave", function() if not b.marcado then luz:Hide() end end)
	b:SetScript("OnClick", function(s, k) PlaySound("igMainMenuOptionCheckBoxOn"); if fn then fn(s, k) end end)
	function b:Marcar(si)
		self.marcado = si
		if si then luz:Show(); linea:Show() else luz:Hide(); linea:Hide() end
	end
	function b:Poner(t) fs:SetText(t) end
	return b
end

function T:Caja(padre, w, h)
	local e = CreateFrame("EditBox", nil, padre)
	e:SetWidth(w); e:SetHeight(h or 22)
	e:SetAutoFocus(false); e:SetFontObject(ChatFontNormal); e:SetTextInsets(6, 6, 0, 0)
	self:Panel(e, "fondo")
	e:SetScript("OnEscapePressed", e.ClearFocus)
	e:SetScript("OnEnterPressed", e.ClearFocus)
	return e
end

-- Ventana grande con título, cierre y arrastre
function T:Ventana(nombre, w, h, titulo)
	local f = CreateFrame("Frame", nombre, UIParent)
	f:SetWidth(w); f:SetHeight(h); f:SetPoint("CENTER"); f:SetFrameStrata("HIGH"); f:SetToplevel(true)
	f:EnableMouse(true); f:SetMovable(true); f:SetClampedToScreen(true)
	self:Panel(f, "fondo", "borde", 0.97)
	local cab = CreateFrame("Frame", nil, f)
	cab:SetPoint("TOPLEFT", 1, -1); cab:SetPoint("TOPRIGHT", -1, -1); cab:SetHeight(30)
	cab:EnableMouse(true); cab:RegisterForDrag("LeftButton")
	cab:SetScript("OnDragStart", function() f:StartMoving() end)
	cab:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
	local g = self:Textura(cab, "BACKGROUND", "cabecera", "acento", 0.30); g:SetAllPoints()
	local l = self:Textura(cab, "ARTWORK", "linea", "acento", 0.9)
	l:SetHeight(2); l:SetPoint("BOTTOMLEFT"); l:SetPoint("BOTTOMRIGHT")
	local logo = cab:CreateTexture(nil, "ARTWORK")
	logo:SetTexture(A.MEDIA .. "logo"); logo:SetWidth(24); logo:SetHeight(24); logo:SetPoint("LEFT", 5, 0)
	f.titulo = self:Texto(cab, 13, "texto"); f.titulo:SetPoint("LEFT", 35, 0); f.titulo:SetText(titulo or "")
	f.cerrar = self:Glifo(cab, "cerrar", 20, nil, function() f:Hide() end); f.cerrar:SetPoint("RIGHT", -5, 0)
	f.cab = cab
	f:Hide()
	tinsert(UISpecialFrames, nombre)
	return f
end

-- ---------------------------------------------------------------- iconos y colores
function T:IconoClase(t, clase)
	local c = clase and CLASS_ICON_TCOORDS[clase]
	if c then
		t:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
		local m = 0.018
		t:SetTexCoord(c[1] + m, c[2] - m, c[3] + m, c[4] - m)
	else t:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark"); t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
end
-- Baja el brillo de los colores muy claros (sacerdote, pícaro) para que el texto se lea siempre
function T.Suave(r, g, b)
	local l = 0.3 * r + 0.59 * g + 0.11 * b
	local k = l > 0.58 and 0.58 / l or 1
	return r * k, g * k, b * k
end
function T:Barra() return A.db.textura:find("\\") and A.db.textura or A.MEDIA .. A.db.textura end

-- ---------------------------------------------------------------- lista de barras animadas
--[[ o.alto, o.sep      medidas (número o función)
     o.texto(fila, suma)        texto de la derecha
     o.clic(fila, boton, barra)
     o.ayuda(fila, tooltip)
     o.propia(fila)             la fila que se queda siempre a la vista
     o.numero                   mostrar el puesto                                  ]]
local function Val(x) if type(x) == "function" then return x() end return x end

local function NuevaBarra(l)
	local b = CreateFrame("Button", nil, l)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.fondo = b:CreateTexture(nil, "BACKGROUND"); b.fondo:SetTexture(BLANCO); b.fondo:SetAllPoints()
	b.fondo:SetVertexColor(1, 1, 1, 0.045)
	b.fill = b:CreateTexture(nil, "BORDER")
	b.extra = b:CreateTexture(nil, "BORDER")
	b.chispa = b:CreateTexture(nil, "ARTWORK"); b.chispa:SetTexture(A.MEDIA .. "brillo"); b.chispa:SetBlendMode("ADD")
	b.chispa:SetWidth(12); b.chispa:SetAlpha(0.45)
	b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetPoint("LEFT")
	b.marca = b:CreateTexture(nil, "OVERLAY"); b.marca:SetTexture(BLANCO); b.marca:SetWidth(2)
	b.marca:SetPoint("TOPLEFT"); b.marca:SetPoint("BOTTOMLEFT"); b.marca:Hide()
	b.der = T:Texto(b, 11, "texto", "RIGHT"); b.der:SetPoint("RIGHT", -5, 0)
	b.izq = T:Texto(b, 11, "texto"); b.izq:SetPoint("RIGHT", b.der, "LEFT", -6, 0); b.izq:SetHeight(14)
	local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(BLANCO); hl:SetAllPoints(); hl:SetVertexColor(1, 1, 1, 0.10)
	b:SetScript("OnClick", function(s, k) if l.o.clic and s.fila then l.o.clic(s.fila, k, s) end end)
	b:SetScript("OnEnter", function(s)
		l.encima = s
		if l.o.ayuda and s.fila then
			GameTooltip:SetOwner(s, "ANCHOR_NONE")
			local x = s:GetCenter()
			if x and x * s:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2 then GameTooltip:SetPoint("TOPRIGHT", l, "TOPLEFT", -6, 0)
			else GameTooltip:SetPoint("TOPLEFT", l, "TOPRIGHT", 6, 0) end
			l.o.ayuda(s.fila, GameTooltip); GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function() l.encima = nil; GameTooltip:Hide() end)
	return b
end

local function Ajustar(b)   -- coloca la barra según su estado animado
	local l = b:GetParent()
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", l, "TOPLEFT", 0, b.y); b:SetPoint("TOPRIGHT", l, "TOPRIGHT", 0, b.y)
	local libre = math.max(l:GetWidth() - b.sangria, 1)
	local w = math.max(b.w * libre, 1)
	local x = b.x or 0
	local wx = w * x
	local liso = b.delgada
	b.fill:SetWidth(math.max(w - wx, 0.1)); b.fill:SetTexCoord(0, math.max(b.w * (1 - x), 0.01), 0, 1)
	if x > 0.001 and not liso then
		b.extra:Show(); b.extra:SetWidth(math.max(wx, 0.1)); b.extra:SetTexCoord(0, math.max(b.w * x, 0.01), 0, 1)
	else b.extra:Hide() end
	b.chispa:SetPoint("CENTER", b, "LEFT", b.sangria + w, 0)
end

function T:Lista(padre, o)
	local l = CreateFrame("Frame", nil, padre)
	l.o, l.de, l.libres, l.filas, l.salto = o, {}, {}, {}, 0
	l:EnableMouseWheel(true)
	l:SetScript("OnMouseWheel", function(s, d)
		s.salto = math.max(0, math.min(s.salto - d * 2, math.max(#s.filas - s:Caben(), 0)))
		s:Dibujar()
	end)
	l:SetScript("OnSizeChanged", function(s) s:Dibujar(true) end)
	l:SetScript("OnUpdate", function(s, el)
		if not s.mueve then return end
		local k, sigue = math.min(el * 9, 1), false
		for _, b in pairs(s.de) do
			local dy, dw, dx = b.yM - b.y, b.wM - b.w, b.xM - b.x
			if math.abs(dy) > 0.3 or math.abs(dw) > 0.001 or math.abs(dx) > 0.002 then
				b.y, b.w, b.x = b.y + dy * k, b.w + dw * k, b.x + dx * k
				sigue = true
			else b.y, b.w, b.x = b.yM, b.wM, b.xM end
			Ajustar(b)
		end
		s.mueve = sigue
	end)

	function l:Caben()
		local a, s = Val(self.o.alto), Val(self.o.sep or 2)
		return math.max(math.floor((self:GetHeight() + s + 0.5) / (a + s)), 1)
	end
	function l:Poner(filas, suma, max)
		self.filas, self.suma, self.maximo = filas, suma or 0, max or 1
		if self.salto > math.max(#filas - self:Caben(), 0) then self.salto = math.max(#filas - self:Caben(), 0) end
		self:Dibujar()
	end
	function l:Dibujar(quieto)
		local alto, sep, caben = Val(self.o.alto), Val(self.o.sep or 2), self:Caben()
		local filas, ver = self.filas, {}
		for i = 1, caben do local n = i + self.salto; if filas[n] then ver[#ver + 1] = n end end
		if self.o.propia and A.db.propiaVisible and #filas > caben then
			local mia
			for i, r in ipairs(filas) do if self.o.propia(r) then mia = i break end end
			if mia and mia > ver[#ver] then ver[#ver] = mia
			elseif mia and mia < ver[1] then ver[1] = mia end
		end
		local usadas = {}
		for _, n in ipairs(ver) do usadas[filas[n].k] = true end
		for k, b in pairs(self.de) do
			if not usadas[k] then b:Hide(); b.fila = nil; self.de[k] = nil; self.libres[#self.libres + 1] = b end
		end
		local textura = T:Barra()
		for i, n in ipairs(ver) do
			local r = filas[n]
			local b = self.de[r.k]
			local y = -(i - 1) * (alto + sep)
			if not b then
				b = table.remove(self.libres) or NuevaBarra(self)
				self.de[r.k] = b
				b.y, b.w, b.x = y, 0, 0
				b:Show()
			end
			b.fila = r
			b:SetHeight(alto)
			local conIco = A.db.iconos and (r.ico or r.c) and true
			b.sangria = conIco and alto or 0
			b.delgada = Val(self.o.delgada)
			if conIco then
				b.ico:Show(); b.ico:SetWidth(alto); b.ico:SetHeight(alto)
				if r.ico then b.ico:SetTexture(r.ico); b.ico:SetTexCoord(0.08, 0.92, 0.08, 0.92) else T:IconoClase(b.ico, r.c) end
			else b.ico:Hide() end
			local cr, cg, cb
			if r.c and A.db.colorClase then cr, cg, cb = A.Color(r.c)
			elseif r.col then cr, cg, cb = unpack(r.col)
			else cr, cg, cb = T:C("acento") end
			cr, cg, cb = T.Suave(cr, cg, cb)
			b.fill:ClearAllPoints(); b.extra:ClearAllPoints()
			b.fill:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", b.sangria, 0)
			b.extra:SetPoint("BOTTOMLEFT", b.fill, "BOTTOMRIGHT")
			local h = b.delgada and 2 or alto
			b.fill:SetHeight(h); b.extra:SetHeight(h); b.chispa:SetHeight(alto)
			if b.delgada then b.chispa:Hide(); b.fondo:SetVertexColor(1, 1, 1, 0) else b.chispa:Show(); b.fondo:SetVertexColor(1, 1, 1, 0.045) end
			b.fill:SetTexture(textura); b.extra:SetTexture(textura)
			b.fill:SetGradientAlpha("HORIZONTAL", cr * 0.50, cg * 0.50, cb * 0.50, 0.95, cr, cg, cb, 0.98)
			b.chispa:SetVertexColor(cr, cg, cb)
			local ar, ag, ab = T:C("absor")
			b.extra:SetGradientAlpha("HORIZONTAL", ar * 0.62, ag * 0.62, ab * 0.62, 0.95, ar * 0.85, ag * 0.85, ab * 0.85, 0.98)
			if self.o.propia and self.o.propia(r) then
				b.marca:Show(); b.marca:SetVertexColor(T:C("acento"))
			else b.marca:Hide() end
			b.izq:SetPoint("LEFT", b, "LEFT", b.sangria + 5, 0)
			b.izq:SetText((self.o.numero and A.db.puesto) and ("|cffb0a890%d|r  %s"):format(n, r.n) or r.n)
			b.der:SetText(r.t or (self.o.texto and self.o.texto(r, self.suma)) or A.Num(r.v))
			b.yM = y
			b.wM = math.max(math.min(r.v / (self.maximo > 0 and self.maximo or 1), 1), 0)
			b.xM = (r.x and r.v > 0) and r.x / r.v or 0
			if quieto or not A.db.animar then b.y, b.w, b.x = b.yM, b.wM, b.xM end
			Ajustar(b)
		end
		self.mueve = true
		if self.encima and self.encima.fila and self.o.ayuda and GameTooltip:IsOwned(self.encima) then
			GameTooltip:ClearLines(); self.o.ayuda(self.encima.fila, GameTooltip); GameTooltip:Show()
		end
	end
	return l
end

-- ---------------------------------------------------------------- gráfica de área
--- g:Capa(nombre, serie, puntos, maximo, r, g, b, linea): serie = tabla [1..puntos] con huecos permitidos
function T:Grafica(padre, n)
	local g = CreateFrame("Frame", nil, padre)
	g.capas = {}
	g.n = n
	function g:Capa(nombre, serie, puntos, maximo, r, gg, b, linea)
		local c = self.capas[nombre]
		if not c then
			c = { a = {}, l = {} }
			for i = 1, n do
				c.a[i] = self:CreateTexture(nil, "BORDER"); c.a[i]:SetTexture(BLANCO)
				c.l[i] = self:CreateTexture(nil, "ARTWORK"); c.l[i]:SetTexture(BLANCO)
			end
			self.capas[nombre] = c
		end
		local W, H = self:GetWidth(), self:GetHeight()
		local paso = W / n
		maximo = math.max(maximo or 1, 1)
		local antes
		for i = 1, n do
			local v
			if serie and puntos > 0 then
				-- valor interpolado en el centro de la columna
				local p = puntos > 1 and (i - 1) / (n - 1) * (puntos - 1) + 1 or 1
				local k = math.floor(p)
				v = (serie[k] or 0) + ((serie[math.min(k + 1, puntos)] or 0) - (serie[k] or 0)) * (p - k)
			end
			local a, l = c.a[i], c.l[i]
			if v then
				local h = math.max(math.min(v / maximo, 1) * (H - 2), 0.5)
				local x = (i - 1) * paso
				a:ClearAllPoints(); a:SetPoint("BOTTOMLEFT", x, 0); a:SetWidth(paso); a:SetHeight(h)
				a:SetGradientAlpha("VERTICAL", r, gg, b, linea and 0 or 0.06, r, gg, b, linea and 0 or 0.40)
				local y0 = antes or h
				l:ClearAllPoints(); l:SetPoint("BOTTOMLEFT", x, math.min(h, y0)); l:SetWidth(paso)
				l:SetHeight(math.max(math.abs(h - y0), 1.6)); l:SetVertexColor(r, gg, b, 0.95)
				antes = h
				a:Show(); l:Show()
			else a:Hide(); l:Hide() end
		end
	end
	function g:Quitar(nombre)
		local c = self.capas[nombre]
		if c then for i = 1, n do c.a[i]:Hide(); c.l[i]:Hide() end end
	end
	return g
end

-- ---------------------------------------------------------------- menú desplegable propio
--- items = { { n, ico, der, marca, titulo, fn, x = function borrar } ... }
local menu
function T:Menu(ancla, items, ancho)
	if not menu then
		local cierre = CreateFrame("Button", nil, UIParent)
		cierre:SetAllPoints(); cierre:SetFrameStrata("FULLSCREEN_DIALOG"); cierre:SetFrameLevel(1)
		cierre:RegisterForClicks("LeftButtonDown", "RightButtonDown"); cierre:Hide()
		cierre:SetScript("OnClick", function() cierre:Hide() end)
		menu = CreateFrame("Frame", nil, cierre)
		menu:SetFrameLevel(5); menu:EnableMouse(true); menu:EnableMouseWheel(true); menu:SetClampedToScreen(true)
		T:Panel(menu, "fondo", "borde", 0.98)
		menu.cierre, menu.b = cierre, {}
		function menu:Dibujar()
			for i = 1, 18 do
				local it, b = self.items[i + self.salto], self.b[i]
				if it and not b then
					b = CreateFrame("Button", nil, self)
					b:SetHeight(20); b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 20); b:SetPoint("TOPRIGHT", -4, -4 - (i - 1) * 20)
					b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetWidth(16); b.ico:SetHeight(16); b.ico:SetPoint("LEFT", 3, 0); b.ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
					b.punto = T:Textura(b, "ARTWORK", nil, "acento"); b.punto:SetWidth(2); b.punto:SetPoint("TOPLEFT", 0, -3); b.punto:SetPoint("BOTTOMLEFT", 0, 3)
					b.x = T:Glifo(b, "cerrar", 16, "Borrar", function() b.it.x(); menu.cierre:Hide() end); b.x:SetPoint("RIGHT", -2, 0)
					b.der = T:Texto(b, 10, "tenue", "RIGHT"); b.der:SetPoint("RIGHT", -20, 0)
					b.fs = T:Texto(b, 11, "texto"); b.fs:SetPoint("RIGHT", b.der, "LEFT", -6, 0); b.fs:SetHeight(14)
					local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(BLANCO); hl:SetAllPoints(); hl:SetVertexColor(1, 1, 1, 0.10)
					b:SetScript("OnClick", function(s) if s.it.fn then PlaySound("igMainMenuOptionCheckBoxOn"); menu.cierre:Hide(); s.it.fn() end end)
					self.b[i] = b
				end
				if b then
					if it then
						b.it = it
						if it.ico then b.ico:SetTexture(it.ico); b.ico:Show() else b.ico:Hide() end
						b.fs:SetPoint("LEFT", it.ico and 24 or 8, 0); b.fs:SetText(it.n)
						b.der:SetText(it.der or "")
						if it.titulo then b.fs:SetTextColor(T:C("acento")) else b.fs:SetTextColor(T:C("texto")) end
						if it.marca then b.punto:Show() else b.punto:Hide() end
						if it.x then b.x:Show() else b.x:Hide() end
						b:Show()
					else b:Hide() end
				end
			end
		end
		menu:SetScript("OnMouseWheel", function(s, d)
			s.salto = math.max(0, math.min(s.salto - d * 3, math.max(#s.items - 18, 0))); s:Dibujar()
		end)
	end
	menu.items, menu.salto = items, 0
	menu:SetWidth(ancho or 220); menu:SetHeight(math.min(#items, 18) * 20 + 8)
	menu:ClearAllPoints()
	local _, y = ancla:GetCenter()
	if y and y * ancla:GetEffectiveScale() > UIParent:GetHeight() * UIParent:GetEffectiveScale() / 2 then menu:SetPoint("TOPLEFT", ancla, "BOTTOMLEFT", 0, -2)
	else menu:SetPoint("BOTTOMLEFT", ancla, "TOPLEFT", 0, 2) end
	menu.cierre:Show()
	menu:Dibujar()
end

-- Texturas y letras: las propias y, si está, las de LibSharedMedia
function T:Medios(tipo)
	local l
	if tipo == "statusbar" then l = { { "seda", "Seda" }, { "cristal", "Vidrio" }, { "carbon", "Carbono" }, { "plana", "Plana" }, { "pincel", "Metal cepillado" } }
	else l = { { "Fonts\\FRIZQT__.TTF", "Friz Quadrata" }, { "Fonts\\ARIALN.TTF", "Arial estrecha" }, { "Fonts\\MORPHEUS.TTF", "Morpheus" }, { "Fonts\\skurri.ttf", "Skurri" } } end
	local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
	if LSM then
		for _, n in ipairs(LSM:List(tipo)) do
			local p = LSM:Fetch(tipo, n, true)
			if type(p) == "string" then l[#l + 1] = { p, n } end
		end
	end
	return l
end
