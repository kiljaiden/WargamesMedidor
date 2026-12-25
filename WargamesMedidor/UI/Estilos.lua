--[[ Wargames Medidor - UI/Estilos.lua
     Las vistas propias del medidor. Todas enseñan los mismos datos, con las absorciones siempre en dorado:
       flotante, termómetro, orbes, ecualizador, velocímetro, carrera, podio y cifras.
     Una vista define: caben(marco) -> cuántos jugadores entran; nueva(pieza); poner(pieza, fila, i, n); mover(pieza).
     Cada pieza persigue sus valores (v = proporción, x = parte dorada, px/py = sitio, num = cifra), así nada salta.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local E = { por = {}, lista = {} }
A.Estilos = E

local max, min, floor, abs, sin, cos = math.max, math.min, math.floor, math.abs, math.sin, math.cos
local M = A.MEDIA
local ORO = { 0.98, 0.76, 0.26 }

local function Vista(id, n, ayuda, t) t.id, t.n, t.ayuda, t.ico = id, n, ayuda, M .. "v_" .. id; E.por[id] = t; E.lista[#E.lista + 1] = t end
E.clasicas = { barras = true, lista = true, linea = true }

-- ---------------------------------------------------------------- utilidades
local function Tex(p, capa, archivo, mezcla)
	local t = p:CreateTexture(nil, capa)
	t:SetTexture(archivo and M .. archivo or T.BLANCO)
	if mezcla then t:SetBlendMode("ADD") end
	return t
end
local function Tam(t, w, h) t:SetWidth(max(w, 0.1)); t:SetHeight(max(h or w, 0.1)) end
local function Letra(fs, tam, borde)   -- solo si cambia
	tam = floor(tam)
	if fs.tam ~= tam or fs.letra ~= A.db.fuente then fs.tam, fs.letra = tam, A.db.fuente; fs:SetFont(A.db.fuente, tam, borde or "OUTLINE") end
end
local function Texto(p, justo) local fs = T:Texto(p, 10, "texto", justo); fs:SetFont(A.db.fuente, 10, "OUTLINE"); return fs end

-- Temperatura: azul, cian, amarillo, naranja, rojo
local PASOS = { { 0, 0.22, 0.50, 1.00 }, { 0.30, 0.20, 0.85, 0.90 }, { 0.55, 0.98, 0.85, 0.25 }, { 0.78, 1.00, 0.52, 0.12 }, { 1, 1.00, 0.18, 0.12 } }
function E.Calor(v)
	v = max(0, min(v, 1))
	for i = 2, #PASOS do
		local a, b = PASOS[i - 1], PASOS[i]
		if v <= b[1] then
			local k = (v - a[1]) / (b[1] - a[1])
			return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, a[4] + (b[4] - a[4]) * k
		end
	end
	return 1, 0.18, 0.12
end
local Calor = E.Calor

-- Retrato redondo de la clase, o el icono del hechizo
local function Retrato(t, r)
	local c = r.c and CLASS_ICON_TCOORDS[r.c]
	if r.ico or not c then
		t:SetTexture(r.ico or "Interface\\Icons\\INV_Misc_QuestionMark"); t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	else t:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles"); t:SetTexCoord(c[1], c[2], c[3], c[4]) end
end
local function ColorDe(r)
	if r.c and A.db.colorClase then return A.Color(r.c) end
	if r.col then return r.col[1], r.col[2], r.col[3] end
	return T:C("acento")
end
local function Nombre(p, r) p.nom:SetText(r.n); if r.mia then p.nom:SetTextColor(T:C("acento")) else p.nom:SetTextColor(T:C("texto")) end end
-- (1.1.1) total y, si el modo lo permite, su ritmo por segundo (antes solo el ritmo: el total no salía)
local function Cifra(m, v)
	if m.modo.f == "pct" then return A.Pct(v) end
	if m.modo.tasa and A.db.colPorSegundo and (m.dur or 0) > 0 then
		return A.Num(v) .. " |cffb0a890(" .. A.Num(v / m.dur) .. ")|r"
	end
	return A.Num(v)
end
-- diferencias entre puestos: solo el total
local function CifraSola(m, v)
	if m.modo.f == "pct" then return A.Pct(v) end
	return A.Num(v)
end

-- ---------------------------------------------------------------- marco común
local CAMPOS = { "v", "x", "px", "py", "num" }
local function Pieza(m)
	local p = CreateFrame("Button", nil, m)
	p.m = m
	p:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	p:SetScript("OnClick", function(s, k) if m.w.o.clic and s.fila then m.w.o.clic(s.fila, k) end end)
	p:SetScript("OnEnter", function(s)
		if not m.w.o.ayuda or not s.fila then return end
		GameTooltip:SetOwner(s, "ANCHOR_RIGHT"); m.w.o.ayuda(s.fila, GameTooltip); GameTooltip:Show()
	end)
	p:SetScript("OnLeave", function() GameTooltip:Hide() end)
	m.vista.nueva(p, m)
	return p
end

--- w = { v = ajustes, o = { clic, ayuda }, vistas = {} }
function E:Marco(w, padre, id)
	w.vistas = w.vistas or {}
	local m = w.vistas[id]
	if m then return m end
	m = CreateFrame("Frame", nil, padre)
	m.w, m.vista, m.de, m.libres, m.salto, m.t = w, self.por[id], {}, {}, 0, 0
	m:EnableMouseWheel(true)
	m:SetScript("OnMouseWheel", function(s, d) s.salto = max(0, s.salto - d); if s.filas then E:Poner(s, s.filas, s.maximo, s.modo, s.dur) end end)
	m:SetScript("OnSizeChanged", function(s) if s.filas then E:Poner(s, s.filas, s.maximo, s.modo, s.dur, true) end end)
	m:SetScript("OnUpdate", function(s, el)
		s.t = s.t + el
		local k = min(el * 7, 1)
		for _, p in pairs(s.de) do
			local mueve = s.vista.viva
			for _, c in ipairs(CAMPOS) do
				local meta = p[c .. "M"]
				local d = meta - p[c]
				if abs(d) > (c == "num" and max(meta * 0.0005, 0.05) or (c == "px" or c == "py") and 0.2 or 0.0008) then p[c] = p[c] + d * k; mueve = true
				elseif d ~= 0 then p[c] = meta; mueve = true end
			end
			if mueve then s.vista.mover(p, s, el) end
		end
	end)
	if m.vista.marco then m.vista.marco(m) end
	w.vistas[id] = m
	return m
end

function E:Poner(m, filas, maximo, modo, dur, quieto)
	m.filas, m.maximo, m.modo, m.dur = filas, maximo, modo, dur
	local W, H = m:GetWidth(), m:GetHeight()
	if not W or W < 10 or H < 10 then return end
	for i, r in ipairs(filas) do r.puesto, r.mia = i, A.Medidor.EsMia(r) end
	local caben = max(m.vista.caben(m, W, H, #filas), 1)
	m.salto = min(m.salto, max(#filas - caben, 0))
	local ver = {}
	if m.vista.uno then   -- vistas de un solo jugador: tú, o el primero
		local yo = filas[1]
		for _, r in ipairs(filas) do if r.mia then yo = r break end end
		ver[1] = yo
	else
		for i = 1, caben do ver[i] = filas[i + m.salto] end
		if A.db.propiaVisible and #filas > caben then
			local dentro, mia
			for _, r in ipairs(ver) do if r.mia then dentro = true end end
			for _, r in ipairs(filas) do if r.mia then mia = r end end
			if mia and not dentro then ver[mia.puesto < ver[1].puesto and 1 or #ver] = mia end
		end
	end
	local usadas = {}
	for _, r in ipairs(ver) do usadas[m.vista.uno and 1 or r.k] = true end
	for k, p in pairs(m.de) do
		if not usadas[k] then p:Hide(); p.fila = nil; m.de[k] = nil; m.libres[#m.libres + 1] = p end
	end
	for i, r in ipairs(ver) do
		local k = m.vista.uno and 1 or r.k
		local p, nueva = m.de[k], nil
		if not p then p = table.remove(m.libres) or Pieza(m); m.de[k] = p; nueva = true end
		p.fila = r
		p.vM = max(min(r.v / (maximo > 0 and maximo or 1), 1), 0)
		p.xM = r.x and r.v > 0 and r.x / r.v or 0
		p.numM = r.v
		p.pxM, p.pyM = 0, 0
		m.vista.poner(p, r, i, #ver, m, W, H)
		if nueva then p.v, p.x, p.px, p.py, p.num = 0, p.xM, p.pxM, p.pyM, 0 end
		if quieto or not A.db.animar then for _, c in ipairs(CAMPOS) do p[c] = p[c .. "M"] end end
		p:Show()
		m.vista.mover(p, m, 0)
	end
	if m.vista.fin then m.vista.fin(m, filas, W, H) end
end

-- ---------------------------------------------------------------- 1. termómetro
Vista("termometro", "Termómetro", "Cada jugador es un termómetro: cuanto más rinde, más sube y más se calienta. El líder hierve.", {
	viva = true,
	caben = function(_, W) return floor(W / 40) end,
	nueva = function(p)
		p.lleno = {}
		for i = 1, 3 do p.lleno[i] = Tex(p, "BORDER") end
		p.oro = Tex(p, "BORDER")
		p.bola = Tex(p, "BORDER", "disco")
		p.tubo, p.tapa, p.cris = Tex(p, "ARTWORK", "tubo"), Tex(p, "ARTWORK", "tapa"), Tex(p, "OVERLAY", "bulbo")
		p.ico = p:CreateTexture(nil, "ARTWORK")
		p.calor = Tex(p, "BACKGROUND", "halo", true)
		p.raya, p.burb = {}, {}
		for i = 1, 5 do p.raya[i] = Tex(p, "OVERLAY"); p.raya[i]:SetVertexColor(1, 1, 1, i == 3 and 0.55 or 0.3) end
		for i = 1, 3 do p.burb[i] = Tex(p, "ARTWORK", "punto"); p.burb[i]:SetVertexColor(1, 0.95, 0.8) end
		p.nom, p.val = Texto(p, "CENTER"), Texto(p, "CENTER")
	end,
	poner = function(p, r, i, n, _, W, H)
		local col = min(W / n, 64)
		local d = min(col - 6, 36)
		p.col, p.d, p.tw = col, d, d * 0.56
		p.y0 = 14 + d * 0.90
		p.ht = max(H - p.y0 - 14 - p.tw / 2, 8)
		p:SetWidth(col); p:SetHeight(H)
		p.pxM = (W - col * n) / 2 + (i - 1) * col
		Tam(p.bola, d * 0.94); p.bola:SetPoint("CENTER", p, "BOTTOM", 0, 14 + d / 2)
		Tam(p.cris, d); p.cris:SetPoint("CENTER", p.bola)
		Tam(p.ico, d * 0.66); p.ico:SetPoint("CENTER", p.bola); Retrato(p.ico, r)
		p.tubo:SetWidth(p.tw); p.tubo:SetHeight(p.ht); p.tubo:SetPoint("BOTTOM", p, "BOTTOM", 0, p.y0)
		Tam(p.tapa, p.tw, p.tw / 2); p.tapa:SetPoint("BOTTOM", p.tubo, "TOP")
		for k, t in ipairs(p.raya) do
			Tam(t, k % 2 == 1 and p.tw * 0.28 or p.tw * 0.18, 1); t:SetPoint("RIGHT", p.tubo, "BOTTOMRIGHT", -p.tw * 0.11, p.ht * k / 6)
		end
		Letra(p.nom, 9); p.nom:SetWidth(col - 1); p.nom:SetHeight(11); p.nom:SetPoint("BOTTOM", 0, 0); Nombre(p, r)
		Letra(p.val, col > 46 and 10 or 9); p.val:SetWidth(col + 6); p.val:SetHeight(12); p.val:SetPoint("TOP", 0, 0)
	end,
	mover = function(p, m)
		p:ClearAllPoints(); p:SetPoint("BOTTOMLEFT", p.px, 0)
		local base, w = p.v * (1 - p.x), p.tw * 0.56
		local y = 0
		for i, t in ipairs(p.lleno) do
			local a, b = (i - 1) / 3, min(i / 3, base)
			if b > a then
				local r1, g1, b1 = Calor(a)
				local r2, g2, b2 = Calor(b)
				t:ClearAllPoints(); t:SetPoint("BOTTOM", p.tubo, "BOTTOM", 0, a * p.ht - (i == 1 and p.d * 0.1 or 0))
				Tam(t, w, (b - a) * p.ht + (i == 1 and p.d * 0.1 or 0)); t:SetGradientAlpha("VERTICAL", r1, g1, b1, 1, r2, g2, b2, 1)
				t:Show(); y = b
			else t:Hide() end
		end
		if p.x > 0.004 then
			p.oro:Show(); p.oro:ClearAllPoints(); p.oro:SetPoint("BOTTOM", p.tubo, "BOTTOM", 0, y * p.ht); Tam(p.oro, w, (p.v - y) * p.ht)
			p.oro:SetGradientAlpha("VERTICAL", ORO[1] * 0.75, ORO[2] * 0.75, ORO[3] * 0.75, 1, ORO[1], ORO[2], ORO[3], 1)
		else p.oro:Hide() end
		local r, g, b = Calor(p.v)
		local hot = max(p.v - 0.72, 0) / 0.28
		p.bola:SetVertexColor(r * 0.85, g * 0.85, b * 0.85)
		p.calor:SetPoint("CENTER", p.bola); Tam(p.calor, p.d * 2.1); p.calor:SetVertexColor(r, g, b, hot * (0.42 + 0.14 * sin(m.t * 4 + p.px)))
		p.val:SetText(Cifra(m, p.num)); p.val:SetTextColor(0.45 + r * 0.55, 0.45 + g * 0.55, 0.45 + b * 0.55)
		for i, t in ipairs(p.burb) do   -- hierve
			if hot > 0.3 then
				local f = (m.t * (0.45 + i * 0.13) + i * 0.37) % 1
				t:ClearAllPoints(); t:SetPoint("CENTER", p.tubo, "BOTTOM", sin(m.t * 3 + i * 2) * w * 0.22, f * p.v * p.ht); Tam(t, 3 + i)
				t:SetAlpha(sin(f * 3.14) * 0.8 * hot); t:Show()
			else t:Hide() end
		end
	end,
})

-- ---------------------------------------------------------------- 2. orbes
Vista("orbes", "Orbes", "Esferas que se llenan de líquido. Lo dorado que flota arriba son las absorciones.", {
	viva = true,
	caben = function(_, W, H) return min(max(floor(W / 52), 1) * max(floor(H / 64), 1), 15) end,
	nueva = function(p)
		p.halo = Tex(p, "BACKGROUND", "halo", true)
		p.fon = Tex(p, "BACKGROUND", "disco"); p.fon:SetVertexColor(0.02, 0.02, 0.03, 0.80)
		p.liq, p.oro = Tex(p, "BORDER", "liquido"), Tex(p, "BORDER", "liquido")
		p.ola = Tex(p, "ARTWORK", "ola")
		p.vid = Tex(p, "OVERLAY", "orbe")
		p.cima = CreateFrame("Frame", nil, p); p.cima:SetAllPoints()
		p.val, p.nom = Texto(p.cima, "CENTER"), Texto(p.cima, "CENTER")
	end,
	poner = function(p, r, i, n, _, W, H)
		local mejor, cols = 0, 1
		for c = 1, n do
			local d = min(W / c - 4, H / math.ceil(n / c) - 15)
			if d > mejor then mejor, cols = d, c end
		end
		local d, fil = min(mejor, 120), math.ceil(n / cols)
		p.d = d
		local f, c = floor((i - 1) / cols), (i - 1) % cols
		local enFila = min(n - f * cols, cols)
		local ch = H / fil
		p:SetWidth(d); p:SetHeight(d)
		p.pxM = W / 2 + (c - (enFila - 1) / 2) * (W / cols) - d / 2
		p.pyM = -(f * ch + (ch - 13 - d) / 2)
		p.fon:SetPoint("CENTER"); Tam(p.fon, d - 2)
		p.vid:SetPoint("CENTER"); Tam(p.vid, d)
		p.halo:SetPoint("CENTER"); Tam(p.halo, d * 1.5)
		Letra(p.val, max(min(d * 0.22, 20), 9)); p.val:SetPoint("CENTER", 0, 0)
		Letra(p.nom, 9); p.nom:SetWidth(max(W / cols - 2, 20)); p.nom:SetHeight(11); p.nom:SetPoint("TOP", p, "BOTTOM", 0, -1); Nombre(p, r)
		local a, b, g = ColorDe(r); p.r, p.g, p.b = T.Suave(a, b, g)
	end,
	mover = function(p, m)
		p:ClearAllPoints(); p:SetPoint("TOPLEFT", p.px, p.py)
		local d = p.d - 3
		local nivel = max(min(p.v * 0.94 + 0.03 + 0.010 * sin(m.t * 2.2 + p.px), 0.985), 0.02)
		local cur = nivel * (1 - p.x)
		p.liq:ClearAllPoints(); p.liq:SetPoint("BOTTOM", 0, 1.5); Tam(p.liq, d, d * cur); p.liq:SetTexCoord(0, 1, 1 - cur, 1)
		p.liq:SetGradientAlpha("VERTICAL", p.r * 0.45, p.g * 0.45, p.b * 0.45, 1, p.r * 1.15, p.g * 1.15, p.b * 1.15, 1)
		if p.x > 0.004 then
			p.oro:Show(); p.oro:ClearAllPoints(); p.oro:SetPoint("BOTTOM", 0, 1.5 + d * cur); Tam(p.oro, d, d * (nivel - cur)); p.oro:SetTexCoord(0, 1, 1 - nivel, 1 - cur)
			p.oro:SetVertexColor(ORO[1], ORO[2], ORO[3])
		else p.oro:Hide() end
		local h = abs(nivel - 0.5)
		local ancho = math.sqrt(max(0.25 - h * h, 0)) * 2 * d
		p.ola:ClearAllPoints(); p.ola:SetPoint("CENTER", p, "BOTTOM", 0, 1.5 + d * nivel); Tam(p.ola, ancho, max(ancho * 0.10, 2))
		if p.x > 0.004 then p.ola:SetVertexColor(1, 0.90, 0.55) else p.ola:SetVertexColor(min(p.r * 1.6, 1), min(p.g * 1.6, 1), min(p.b * 1.6, 1)) end
		if p.fila and p.fila.puesto == 1 then p.halo:SetVertexColor(p.r, p.g, p.b, 0.45 + 0.15 * sin(m.t * 2)) else p.halo:SetVertexColor(0, 0, 0, 0) end
		if p.fila and p.fila.mia then p.vid:SetVertexColor(T:C("acento")) else p.vid:SetVertexColor(0.85, 0.85, 0.85) end
		p.val:SetText(Cifra(m, p.num))
	end,
})

-- ---------------------------------------------------------------- 3. ecualizador
local LUCES = 22
Vista("ecualizador", "Ecualizador", "Columnas de luces como en un equipo de música. La luz suelta de arriba recuerda el último pico.", {
	viva = true,
	caben = function(_, W) return floor(W / 30) end,
	nueva = function(p)
		p.luz = {}
		for i = 1, LUCES do p.luz[i] = Tex(p, "ARTWORK", "led") end
		p.ico = p:CreateTexture(nil, "ARTWORK")
		p.nom, p.val = Texto(p, "CENTER"), Texto(p, "CENTER")
		p.pico = 0
	end,
	poner = function(p, r, i, n, _, W, H)
		local col = min(W / n, 52)
		local ico = min(col - 6, 22)
		p:SetWidth(col); p:SetHeight(H)
		p.pxM = (W - col * n) / 2 + (i - 1) * col
		local alto = H - 26 - ico
		p.n = max(min(floor(alto / 6), LUCES), 4)
		local paso = alto / p.n
		for k, t in ipairs(p.luz) do
			if k <= p.n then t:ClearAllPoints(); t:SetPoint("BOTTOM", 0, 13 + ico + (k - 1) * paso); Tam(t, col - 5, paso - 1.5); t:Show() else t:Hide() end
		end
		Tam(p.ico, ico); p.ico:SetPoint("BOTTOM", 0, 11); Retrato(p.ico, r)
		Letra(p.nom, 8); p.nom:SetWidth(col - 1); p.nom:SetHeight(10); p.nom:SetPoint("BOTTOM", 0, 0); Nombre(p, r)
		Letra(p.val, col > 38 and 9 or 8); p.val:SetWidth(col + 8); p.val:SetHeight(11); p.val:SetPoint("TOP", 0, 0)
	end,
	mover = function(p, m, el)
		p:ClearAllPoints(); p:SetPoint("BOTTOMLEFT", p.px, 0)
		local vib = m.w.vivo and 0.018 * sin(m.t * 9 + p.px) * (p.v > 0.05 and 1 or 0) or 0   -- solo late con datos en marcha
		local v = min(p.v + vib, 1)
		if v > p.pico then p.pico = v else p.pico = max(p.pico - el * 0.07, v) end
		local on, oro, pk = floor(v * p.n + 0.5), floor(v * (1 - p.x) * p.n + 0.5), max(floor(p.pico * p.n + 0.5), 1)
		for k = 1, p.n do
			local t = p.luz[k]
			local r, g, b = Calor((k - 1) / (p.n - 1))
			if k <= on then
				if k > oro then r, g, b = ORO[1], ORO[2], ORO[3] end
				t:SetVertexColor(r, g, b, 1)
			elseif k == pk then t:SetVertexColor(r, g, b, 0.85)
			else t:SetVertexColor(r, g, b, 0.11) end
		end
		p.val:SetText(Cifra(m, p.num))
	end,
})

-- ---------------------------------------------------------------- 4. velocímetro
local LEDS, ARCO = 41, math.rad(135)
Vista("velocimetro", "Velocímetro", "Solo tú: la aguja marca lo cerca que estás del primero, con tu puesto y la distancia.", {
	uno = true, viva = true,
	caben = function() return 1 end,
	nueva = function(p)
		p.halo = Tex(p, "BACKGROUND", "halo", true)
		p.cara = Tex(p, "BORDER", "esfera")
		p.luz = {}
		for i = 1, LEDS do p.luz[i] = Tex(p, "ARTWORK", "punto") end
		p.agu = Tex(p, "OVERLAY", "aguja")
		p.cima = CreateFrame("Frame", nil, p); p.cima:SetAllPoints()
		p.puesto, p.val, p.nom, p.dif = Texto(p.cima, "CENTER"), Texto(p.cima, "CENTER"), Texto(p.cima, "CENTER"), Texto(p.cima, "CENTER")
	end,
	poner = function(p, r, _, _, m, W, H)
		local d = min(W, H * 1.04)
		p.d = d
		p:SetWidth(d); p:SetHeight(min(d, H)); p:ClearAllPoints(); p:SetPoint("CENTER")
		for _, t in ipairs({ p.cara, p.agu }) do t:SetPoint("CENTER"); Tam(t, d) end
		p.halo:SetPoint("CENTER"); Tam(p.halo, d * 1.25)
		for i, t in ipairs(p.luz) do
			local a = -ARCO + (i - 1) / (LEDS - 1) * 2 * ARCO
			t:ClearAllPoints(); t:SetPoint("CENTER", p, "CENTER", sin(a) * d * 0.405, cos(a) * d * 0.405); Tam(t, d * 0.052)
		end
		Letra(p.val, max(d * 0.13, 11)); p.val:SetPoint("CENTER", 0, -d * 0.20)
		Letra(p.nom, max(d * 0.055, 8)); p.nom:SetPoint("CENTER", 0, -d * 0.305); p.nom:SetWidth(d * 0.5); p.nom:SetHeight(max(d * 0.07, 10)); Nombre(p, r)
		Letra(p.puesto, max(d * 0.075, 9)); p.puesto:SetPoint("CENTER", 0, d * 0.16)
		p.puesto:SetText(("%d.º |cffb0a890de %d|r"):format(r.puesto, #m.filas))
		Letra(p.dif, max(d * 0.048, 8)); p.dif:SetPoint("CENTER", 0, -d * 0.39)
		local otro = m.filas[r.puesto == 1 and 2 or 1]
		if not otro then p.dif:SetText("")
		elseif r.puesto == 1 then p.dif:SetText("|cff73d966+" .. CifraSola(m, r.v - otro.v) .. " sobre el segundo|r")
		else p.dif:SetText("|cfff2a03a-" .. CifraSola(m, otro.v - r.v) .. " del primero|r") end
	end,
	mover = function(p, m)
		local v = min(max(p.v + (m.w.vivo and 0.006 * sin(m.t * 11) or 0), 0), 1)
		local a = -ARCO + v * 2 * ARCO
		local c, s = cos(a) / 2, sin(a) / 2   -- giro de la aguja con las esquinas de la textura
		p.agu:SetTexCoord(0.5 - c - s, 0.5 + s - c, 0.5 - c + s, 0.5 + s + c, 0.5 + c - s, 0.5 - s - c, 0.5 + c + s, 0.5 - s + c)
		p.agu:SetVertexColor(T:C("acento"))
		local on, oro = floor(p.v * (LEDS - 1) + 1.5), floor(p.v * (1 - p.x) * (LEDS - 1) + 1.5)
		for i, t in ipairs(p.luz) do
			local r, g, b = Calor((i - 1) / (LEDS - 1))
			if i <= on and i > oro and p.x > 0.004 then r, g, b = ORO[1], ORO[2], ORO[3] end
			t:SetVertexColor(r, g, b, i <= on and 1 or 0.13)
		end
		local r, g, b = Calor(p.v)
		p.halo:SetVertexColor(r, g, b, 0.10 + 0.22 * p.v)
		p.val:SetText(Cifra(m, p.num))
	end,
})

-- ---------------------------------------------------------------- 5. carrera
Vista("carrera", "Carrera", "Cada clase corre por su calle hacia la meta. La marca el que va primero, y los adelantamientos se ven.", {
	caben = function(m, _, H) return floor(H / (m.w.v.altoBarra + 5)) end,
	nueva = function(p)
		p.suelo = Tex(p, "BACKGROUND"); p.suelo:SetVertexColor(1, 1, 1, 0.05)
		p.este, p.oro = Tex(p, "BORDER"), Tex(p, "BORDER")
		p.meta = {}
		for i = 1, 3 do p.meta[i] = Tex(p, "BORDER", "meta"); p.meta[i]:SetAlpha(0.55) end
		p.halo = Tex(p, "ARTWORK", "halo", true)
		p.ico = p:CreateTexture(nil, "OVERLAY")
		p.cor = Tex(p, "OVERLAY", "g_corona"); p.cor:SetVertexColor(1, 0.82, 0.2)
		p.nom, p.val = Texto(p), Texto(p, "RIGHT")
	end,
	poner = function(p, r, i, _, m, W)
		local h = m.w.v.altoBarra
		p.h, p.W = h, W
		p.pista = max(W - 62 - h, 10)
		p:SetWidth(W); p:SetHeight(h)
		p.pyM = -(i - 1) * (h + 5) - 4
		p.suelo:SetPoint("BOTTOMLEFT"); Tam(p.suelo, W - 56, 1)
		for k, t in ipairs(p.meta) do t:SetPoint("TOPLEFT", p.pista + h - 6, -(k - 1) * h / 3); Tam(t, h / 3) end
		Tam(p.ico, h); Retrato(p.ico, r); Tam(p.halo, h * 1.9)
		Tam(p.cor, h * 0.62); p.cor:SetPoint("BOTTOM", p.ico, "TOP", 0, -h * 0.24)
		if r.puesto == 1 then p.cor:Show() else p.cor:Hide() end
		Letra(p.nom, max(min(h * 0.5, 13), 9)); p.nom:SetPoint("LEFT", 4, 0); Nombre(p, r)
		Letra(p.val, max(min(h * 0.5, 13), 9)); p.val:SetPoint("RIGHT", -2, 0)
		p.r, p.g, p.b = T.Suave(ColorDe(r))
		p.este:SetTexture(T:Barra()); p.oro:SetTexture(T:Barra())
	end,
	mover = function(p, m)
		p:ClearAllPoints(); p:SetPoint("TOPLEFT", 0, p.py)
		local x = p.v * p.pista
		local w = x + p.h / 2
		local wo = w * p.x
		local alto = p.h * 0.62
		p.este:ClearAllPoints(); p.este:SetPoint("LEFT", 0, 0); Tam(p.este, w - wo, alto)
		p.este:SetGradientAlpha("HORIZONTAL", p.r, p.g, p.b, 0.04, p.r, p.g, p.b, 0.85)
		if p.x > 0.004 then
			p.oro:Show(); p.oro:ClearAllPoints(); p.oro:SetPoint("LEFT", p.este, "RIGHT"); Tam(p.oro, wo, alto)
			p.oro:SetGradientAlpha("HORIZONTAL", ORO[1], ORO[2], ORO[3], 0.35, ORO[1], ORO[2], ORO[3], 0.9)
		else p.oro:Hide() end
		p.ico:ClearAllPoints(); p.ico:SetPoint("LEFT", x, 0)
		p.halo:SetPoint("CENTER", p.ico); p.halo:SetVertexColor(p.r, p.g, p.b, p.fila and p.fila.mia and 0.75 or 0.28)
		p.val:SetText(Cifra(m, p.num))
	end,
})

-- ---------------------------------------------------------------- 6. podio
Vista("podio", "Podio", "Oro, plata y bronce para los tres primeros; el resto espera su turno debajo.", {
	caben = function(_, W, H) return 3 + (H > 130 and floor(W / 44) or 0) end,
	nueva = function(p)
		p.halo = Tex(p, "BACKGROUND", "halo", true)
		p.caja, p.oro, p.luz = Tex(p, "BORDER"), Tex(p, "BORDER"), Tex(p, "ARTWORK")
		p.ico, p.cor = p:CreateTexture(nil, "ARTWORK"), Tex(p, "OVERLAY", "g_corona")
		p.cor:SetVertexColor(1, 0.82, 0.2)
		p.num1, p.nom, p.val = Texto(p, "CENTER"), Texto(p, "CENTER"), Texto(p, "CENTER")
	end,
	poner = function(p, r, i, n, m, W, H)
		local resto = n > 3 and 40 or 0
		p.alto3 = i <= 3
		p.resto = resto
		p.nom:ClearAllPoints(); p.val:ClearAllPoints(); p.ico:ClearAllPoints(); p.num1:ClearAllPoints()
		if p.alto3 then
			local w = min(W / 3, 120)
			local sitio = i == 1 and 0 or i == 2 and -1 or 1
			local ico = min(w * 0.42, 38)
			p.w, p.i = w - 4, ico
			p.tope = max(H - resto - ico - 40, 16)
			p:SetWidth(w - 4); p:SetHeight(H - resto)
			p.pxM, p.pyM = W / 2 + sitio * w - (w - 4) / 2, resto
			Tam(p.ico, ico); p.ico:SetPoint("BOTTOM", p.caja, "TOP", 0, 14)
			p.nom:SetPoint("BOTTOM", p.caja, "TOP", 0, 2); Letra(p.nom, 10); p.nom:SetWidth(w); p.nom:SetHeight(12)
			Letra(p.num1, min(w * 0.30, 26)); p.num1:SetPoint("TOP", p.caja, "TOP", 0, -5); p.num1:SetText(r.puesto)
			Letra(p.val, 11); p.val:SetPoint("BOTTOM", p.caja, "BOTTOM", 0, 4)
			local c = ({ { 1, 0.80, 0.25 }, { 0.80, 0.84, 0.90 }, { 0.86, 0.52, 0.28 } })[min(r.puesto, 3)]
			p.num1:SetTextColor(c[1], c[2], c[3]); p.luz:SetVertexColor(c[1], c[2], c[3], 1)
			p.caja:SetTexture(T:Barra()); p.caja:Show(); p.luz:Show(); p.num1:Show()
			if i == 1 and r.puesto == 1 then p.cor:Show(); Tam(p.cor, ico * 0.62); p.cor:SetPoint("BOTTOM", p.ico, "TOP", 0, -ico * 0.16) else p.cor:Hide() end
		else
			local w = W / (n - 3)
			w = min(w, 70)
			p:SetWidth(w); p:SetHeight(38)
			p.pxM, p.pyM = (W - w * (n - 3)) / 2 + (i - 4) * w, 0
			Tam(p.ico, 18); p.ico:SetPoint("TOP", 0, -1)
			p.nom:SetPoint("BOTTOM", 0, 9); Letra(p.nom, 8); p.nom:SetWidth(w); p.nom:SetHeight(9)
			p.val:SetPoint("BOTTOM", 0, 0); Letra(p.val, 8)
			p.caja:Hide(); p.oro:Hide(); p.luz:Hide(); p.num1:Hide(); p.cor:Hide()
		end
		Retrato(p.ico, r); Nombre(p, r)
		p.r, p.g, p.b = T.Suave(ColorDe(r))
		p.halo:SetPoint("CENTER", p.ico); Tam(p.halo, (p.alto3 and p.i or 18) * 2)
		p.halo:SetVertexColor(p.r, p.g, p.b, (r.mia or i == 1) and 0.6 or 0)
	end,
	mover = function(p, m)
		p:ClearAllPoints(); p:SetPoint("BOTTOMLEFT", p.px, p.py)
		p.val:SetText(Cifra(m, p.num))
		if not p.alto3 then return end
		local h = max(p.v * p.tope, 34)
		p.caja:ClearAllPoints(); p.caja:SetPoint("BOTTOM"); Tam(p.caja, p.w, h)
		p.caja:SetGradientAlpha("VERTICAL", p.r * 0.22, p.g * 0.22, p.b * 0.22, 0.95, p.r * 0.85, p.g * 0.85, p.b * 0.85, 0.95)
		p.luz:ClearAllPoints(); p.luz:SetPoint("TOP", p.caja); Tam(p.luz, p.w, 2)
		if p.x > 0.004 then
			p.oro:Show(); p.oro:ClearAllPoints(); p.oro:SetPoint("BOTTOMLEFT", p.caja); Tam(p.oro, 4, h * p.x); p.oro:SetVertexColor(ORO[1], ORO[2], ORO[3])
		else p.oro:Hide() end
	end,
})

-- ---------------------------------------------------------------- 7. flotante
Vista("flotante", "Flotante", "Nombres y cifras en el aire con un hilo de luz. Pensada para jugar sin fondo.", {
	caben = function(m, _, H) return floor(H / (m.w.v.altoBarra + m.w.v.sep)) end,
	nueva = function(p)
		p.hilo, p.oro = Tex(p, "BORDER"), Tex(p, "BORDER")
		p.punta = Tex(p, "ARTWORK", "punto", true)
		p.nom, p.val = Texto(p), Texto(p, "RIGHT")
	end,
	poner = function(p, r, i, n, m, W)
		local h = m.w.v.altoBarra
		p.W = W - 6
		p:SetWidth(W); p:SetHeight(h)
		p.pyM = -(i - 1) * (h + m.w.v.sep)
		p:SetAlpha(r.mia and 1 or 1 - 0.45 * (i - 1) / max(n, 2))
		local t = max(min(h * 0.58, 22), 8) * (r.puesto == 1 and 1.08 or 1)
		Letra(p.val, t); p.val:SetPoint("BOTTOMRIGHT", -2, 5)
		Letra(p.nom, t); p.nom:SetPoint("BOTTOMLEFT", 2, 5); p.nom:SetPoint("RIGHT", p.val, "LEFT", -6, 0); p.nom:SetHeight(t + 2)
		p.nom:SetText((A.db.puesto and "|cffb0a890" .. r.puesto .. "|r " or "") .. r.n)
		p.r, p.g, p.b = ColorDe(r); p.nom:SetTextColor(p.r, p.g, p.b)
	end,
	mover = function(p, m)
		p:ClearAllPoints(); p:SetPoint("TOPLEFT", 0, p.py)
		local w = max(p.v * p.W, 2)
		p.hilo:ClearAllPoints(); p.hilo:SetPoint("BOTTOMLEFT", 2, 1); Tam(p.hilo, w * (1 - p.x), 2)
		p.hilo:SetGradientAlpha("HORIZONTAL", p.r, p.g, p.b, 0.05, p.r, p.g, p.b, 1)
		if p.x > 0.004 then p.oro:Show(); p.oro:ClearAllPoints(); p.oro:SetPoint("LEFT", p.hilo, "RIGHT"); Tam(p.oro, w * p.x, 2); p.oro:SetVertexColor(ORO[1], ORO[2], ORO[3])
		else p.oro:Hide() end
		p.punta:ClearAllPoints(); p.punta:SetPoint("CENTER", p, "BOTTOMLEFT", 2 + w, 2); Tam(p.punta, 11)
		if p.x > 0.004 then p.punta:SetVertexColor(ORO[1], ORO[2], ORO[3]) else p.punta:SetVertexColor(p.r, p.g, p.b) end
		p.val:SetText(Cifra(m, p.num))
	end,
})

-- ---------------------------------------------------------------- 8. cifras
Vista("cifras", "Cifras", "Tu número, enorme, y nada más que estorbe: puesto y parte que aportas a la banda.", {
	uno = true,
	caben = function() return 1 end,
	nueva = function(p)
		p.halo = Tex(p, "BACKGROUND", "halo", true)
		p.val, p.pie = Texto(p, "CENTER"), Texto(p, "CENTER")
		p.guia, p.hilo, p.oro = Tex(p, "BORDER"), Tex(p, "ARTWORK"), Tex(p, "ARTWORK")
		p.guia:SetVertexColor(1, 1, 1, 0.12)
	end,
	poner = function(p, r, _, _, m, W, H)
		p:SetWidth(W); p:SetHeight(H); p:ClearAllPoints(); p:SetPoint("CENTER")
		local t = max(min(H * 0.50, W * 0.20), 12)
		p.W = W * 0.78
		Letra(p.val, t); p.val:SetPoint("CENTER", 0, H * 0.10)
		p.halo:SetPoint("CENTER", p.val); Tam(p.halo, W * 0.95, t * 2.6)
		p.guia:SetPoint("TOP", p.val, "BOTTOM", 0, -3); Tam(p.guia, p.W, 3)
		p.hilo:SetPoint("LEFT", p.guia); p.oro:SetPoint("LEFT", p.hilo, "RIGHT")
		local suma = 0
		for _, x in ipairs(m.filas) do suma = suma + x.v end
		Letra(p.pie, max(min(t * 0.34, 15), 9)); p.pie:SetPoint("TOP", p.guia, "BOTTOM", 0, -4)
		p.pie:SetText(("%s  |cffb0a890%d.º de %d%s|r"):format(r.n, r.puesto, #m.filas, (m.modo.f ~= "pct" and suma > 0) and "  ·  " .. A.Pct(r.v / suma * 100) or ""))
	end,
	mover = function(p, m)
		local r, g, b = Calor(p.v)
		p.val:SetText(Cifra(m, p.num)); p.val:SetTextColor(0.4 + r * 0.6, 0.4 + g * 0.6, 0.4 + b * 0.6)
		p.halo:SetVertexColor(r, g, b, 0.10 + 0.18 * p.v)
		Tam(p.hilo, p.W * p.v * (1 - p.x), 3); p.hilo:SetGradientAlpha("HORIZONTAL", r, g, b, 0.2, r, g, b, 1)
		if p.x > 0.004 then p.oro:Show(); Tam(p.oro, p.W * p.v * p.x, 3); p.oro:SetVertexColor(ORO[1], ORO[2], ORO[3]) else p.oro:Hide() end
	end,
})

-- Las clásicas también salen en la galería
for _, c in ipairs({ { "barras", "Barras", "La lista de siempre, con degradado y barras que se deslizan al cambiar de puesto." },
	{ "lista", "Lista fina", "Igual, pero con una línea en vez de la barra llena." }, { "linea", "Una línea", "Los primeros en un solo renglón. Para quien no quiere ocupar pantalla." } }) do
	E.lista[#E.lista + 1] = { id = c[1], n = c[2], ayuda = c[3], ico = M .. "v_" .. c[1] }
end
