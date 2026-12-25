--[[ Wargames Medidor - UI/Ficha.lua
     Todo sobre un jugador (o un enemigo): resumen, detalle, línea de tiempo, autopsia de muertes, auras y comparación.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local F = { tab = "Resumen", med = 1, aura = 1 }
A.Ficha = F

local TABS = { "Resumen", "Detalle", "Línea de tiempo", "Muertes", "Auras", "Comparar" }
local MED = {
	{ "Daño", { "dano" }, true }, { "Sanación", { "cura", "absor" }, true }, { "Sobrante", { "exceso" }, true }, { "Recibido", { "recibido" }, true },
	{ "Cura recibida", { "curaRec", "absorRec" }, true }, { "Evitado", { "evitado" } }, { "Lanzados", { "lanz" } },
	{ "Utilidad", { "interr", "disip", "resu", "defensiva", "pocion", "piedra" } }, { "Recursos", { "recMana", "recIra", "recEnergia", "recRunico" } },
}
local AURAS = { { "Beneficios", "benef" }, { "Perjuicios puestos", "perj" }, { "Perjuicios sufridos", "perjRec" } }
local X0, Y0 = 176, -100    -- esquina de la zona de contenido
local AN, AL = 820, 560

local function M(j, k) return j.m[k] or 0 end
local function SanaMas(j) return M(j, "cura") + M(j, "absor") > M(j, "dano") end

local function Hoja()
	local p = CreateFrame("Frame", nil, F.f)
	p:SetPoint("TOPLEFT", X0, Y0); p:SetPoint("BOTTOMRIGHT", -10, 10); p:Hide()
	return p
end
local function Caja(p, tit, x, y, w, h)
	local c = CreateFrame("Frame", nil, p)
	c:SetPoint("TOPLEFT", x, y); c:SetWidth(w); c:SetHeight(h)
	T:Panel(c, "panel", "borde", 0.75)
	if tit then c.t = T:Texto(c, 11, "acento"); c.t:SetPoint("TOPLEFT", 8, -6); c.t:SetText(tit) end
	return c
end
local function ListaEn(c, o, arriba)
	o.alto, o.sep = o.alto or 20, o.sep or 2
	local l = T:Lista(c, o)
	l:SetPoint("TOPLEFT", 6, -(arriba or 24)); l:SetPoint("BOTTOMRIGHT", -6, 6)
	return l
end
local function ConPct(r, suma) return A.Num(r.v) .. "  |cffb0a890" .. A.Pct(r.v / math.max(suma, 1) * 100) .. "|r" end

local function AyudaHechizo(r, tt)
	local h = r.h
	if type(r.id) == "number" and r.id > 0 and r.id ~= 6603 and GetSpellLink(r.id) then tt:SetHyperlink("spell:" .. r.id); tt:AddLine(" ") else tt:AddLine(r.n, 1, 0.82, 0) end
	if not h then return end
	tt:AddDoubleLine("Veces", h.n, 0.9, 0.9, 0.9, 1, 1, 1)
	tt:AddDoubleLine("Críticos", A.Pct(h.n > 0 and (h.c or 0) / h.n * 100 or 0), 0.9, 0.9, 0.9, 1, 1, 1)
	tt:AddDoubleLine("Mínimo / media / máximo", ("%s / %s / %s"):format(A.Num(h.i or 0), A.Num(h.t / math.max(h.n, 1)), A.Num(h.x or 0)), 0.9, 0.9, 0.9, 1, 1, 1)
	tt:AddDoubleLine("Por segundo", A.Num(h.t / A.Datos:Duracion(F.seg)), 0.9, 0.9, 0.9, 1, 1, 1)
end

-- ---------------------------------------------------------------- resumen
local H = {}
H.Resumen = {
	Crear = function(p)
		p.k = {}
		for i = 1, 8 do
			local c = Caja(p, nil, ((i - 1) % 4) * 159, -math.floor((i - 1) / 4) * 56, 152, 50)
			local ln = T:Textura(c, "ARTWORK", nil, "acento", 0.8); ln:SetWidth(2); ln:SetPoint("TOPLEFT", 1, -1); ln:SetPoint("BOTTOMLEFT", 1, 1)
			c.n = T:Texto(c, 10, "tenue"); c.n:SetPoint("TOPLEFT", 10, -7)
			c.v = T:Texto(c, 17, "texto"); c.v:SetPoint("TOPLEFT", 10, -21)
			c.s = T:Texto(c, 10, "tenue", "RIGHT"); c.s:SetPoint("BOTTOMRIGHT", -7, 9)
			p.k[i] = c
		end
		local a = Caja(p, "Sus mejores hechizos", 0, -116, 350, 206)
		p.hech = ListaEn(a, { alto = 21, texto = ConPct, ayuda = AyudaHechizo, clic = function() F:Tab("Detalle") end })
		local b = Caja(p, "Contra quién", 356, -116, 273, 206); p.objT = b.t
		p.obj = ListaEn(b, { alto = 21, texto = ConPct })
		local c = Caja(p, "Ritmo del combate", 0, -328, 629, 118)
		p.g = T:Grafica(c, 150); p.g:SetPoint("TOPLEFT", 6, -24); p.g:SetPoint("BOTTOMRIGHT", -6, 6)
	end,
	Pintar = function(p, j, seg, dur)
		local cur = M(j, "cura") + M(j, "absor")
		local act = math.min((j.act or 0) / dur * 100, 100)
		local bd, bc = A.Datos:Banda(seg, "dano"), A.Datos:Banda(seg, "cura") + A.Datos:Banda(seg, "absor")
		local ex = M(j, "exceso")
		local l = {
			{ "Daño infligido", A.Num(M(j, "dano")), A.Pct(M(j, "dano") / math.max(bd, 1) * 100) },
			{ "Sanación por segundo", A.Num(cur / dur), A.Pct(cur / math.max(bc, 1) * 100) },
			{ "Daño por segundo", A.Num(M(j, "dano") / dur), "DPS" },
			{ "Curado + absorbido", A.Num(cur), M(j, "absor") > 0 and A.Pct(M(j, "absor") / math.max(cur, 1) * 100) .. " escudos" or nil },
			{ "Daño recibido", A.Num(M(j, "recibido")), A.Num(M(j, "recibido") / dur) .. "/s" },
			{ "Sanación sobrante", A.Pct(ex / math.max(ex + M(j, "cura"), 1) * 100), A.Num(ex) },
			{ "Actividad", A.Pct(act) },
			{ "Muertes", A.Num(M(j, "muertes")), M(j, "fallos") > 0 and (M(j, "fallos") .. " errores") or nil },
		}
		for i, k in ipairs(l) do p.k[i].n:SetText(k[1]); p.k[i].v:SetText(k[2]); p.k[i].s:SetText(k[3] or "") end
		local meds = SanaMas(j) and { "cura", "absor" } or { "dano" }
		p.objT:SetText(SanaMas(j) and "A quién protege" or "Contra quién")
		p.hech:Poner(A.Modos:Detalle(nil, seg, j, meds))
		p.obj:Poner(A.Modos:Objetivos(nil, seg, j, meds))
		F.Curvas(p.g, j.s, dur, SanaMas(j) and { "cura" } or { "dano" })
	end,
}

--- Dibuja varias series en la misma gráfica; devuelve el máximo por segundo
function F.Curvas(g, s, dur, cuales)
	local n = math.max(math.ceil(dur / A.Datos.TRAMO), 1)
	local mx, pinta = 1, {}
	for _, k in ipairs(cuales) do
		local t = s and s[k]
		if t then
			local q = {}
			for i = 1, n do
				q[i] = ((t[i - 1] or 0) + (t[i] or 0) * 2 + (t[i + 1] or 0)) / 4 / A.Datos.TRAMO
				if q[i] > mx then mx = q[i] end
			end
			pinta[k] = q
		end
	end
	for _, k in ipairs({ "recibido", "cura", "dano" }) do
		if pinta[k] then g:Capa(k, pinta[k], n, mx * 1.08, T:C(k)) else g:Quitar(k) end
	end
	return mx
end

-- ---------------------------------------------------------------- detalle
H.Detalle = {
	Crear = function(p)
		p.b = {}
		for i, m in ipairs(MED) do
			local b = T:Boton(p, m[1], 68.5, 24, function() F.med = i; F:Pintar() end)
			b:SetPoint("TOPLEFT", (i - 1) * 70, 0); p.b[i] = b
		end
		local a = Caja(p, "Por hechizo", 0, -30, 378, 416)
		p.hech = ListaEn(a, { alto = 22, texto = ConPct, ayuda = AyudaHechizo, clic = function(r) F.hechizo = r.k; F:Pintar() end })
		local b = Caja(p, "Por objetivo", 384, -30, 245, 230)
		p.obj = ListaEn(b, { alto = 20, texto = ConPct })
		p.inf = Caja(p, "Hechizo", 384, -266, 245, 180)
		p.ico = p.inf:CreateTexture(nil, "ARTWORK"); p.ico:SetWidth(34); p.ico:SetHeight(34); p.ico:SetPoint("TOPLEFT", 8, -26); p.ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		p.nom = T:Texto(p.inf, 12, "texto"); p.nom:SetPoint("TOPLEFT", 50, -28); p.nom:SetPoint("RIGHT", -6, 0); p.nom:SetHeight(30); p.nom:SetJustifyV("TOP")
		p.izq = T:Texto(p.inf, 11, "tenue"); p.izq:SetPoint("TOPLEFT", 10, -70); p.izq:SetText("Veces\nCríticos\nMínimo\nMedia\nMáximo\nPor segundo")
		p.der = T:Texto(p.inf, 11, "texto", "RIGHT"); p.der:SetPoint("TOPRIGHT", -10, -70)
		p.izq:SetSpacing(3); p.der:SetSpacing(3)
	end,
	Pintar = function(p, j, seg, dur)
		for i, b in ipairs(p.b) do b:Marcar(i == F.med) end
		local meds = MED[F.med][2]
		local det, suma, mx = A.Modos:Detalle(nil, seg, j, meds)
		p.hech:Poner(det, suma, mx)
		p.obj:Poner(A.Modos:Objetivos(nil, seg, j, meds))
		local r = det[1]
		for _, x in ipairs(det) do if x.k == F.hechizo then r = x break end end
		if r then
			local h = r.h
			p.ico:SetTexture(r.ico); p.ico:Show(); p.nom:SetText(r.n)
			p.izq:Show()
			p.der:SetText(("%d\n%s\n%s\n%s\n%s\n%s"):format(h.n, A.Pct(h.n > 0 and (h.c or 0) / h.n * 100 or 0), A.Num(h.i or 0),
				A.Num(h.t / math.max(h.n, 1)), A.Num(h.x or 0), A.Num(h.t / dur)))
		else p.ico:Hide(); p.izq:Hide(); p.nom:SetText("Nada registrado."); p.der:SetText("") end
	end,
}

-- ---------------------------------------------------------------- línea de tiempo
local function Reloj(c, g)   -- lectura al pasar el ratón
	g:EnableMouse(true)
	local raya = g:CreateTexture(nil, "OVERLAY"); raya:SetTexture(T.BLANCO); raya:SetWidth(1); raya:SetVertexColor(1, 1, 1, 0.5); raya:Hide()
	g:SetScript("OnLeave", function() raya:Hide(); GameTooltip:Hide(); g.dentro = nil end)
	g:SetScript("OnEnter", function() g.dentro = true end)
	g:SetScript("OnUpdate", function()
		if not g.dentro or not g.datos then return end
		local x = GetCursorPosition() / g:GetEffectiveScale() - g:GetLeft()
		local p = math.max(0, math.min(x / g:GetWidth(), 1))
		raya:ClearAllPoints(); raya:SetPoint("TOPLEFT", p * g:GetWidth(), 0); raya:SetPoint("BOTTOMLEFT", p * g:GetWidth(), 0); raya:Show()
		local s, dur = g.datos[1], g.datos[2]
		local i = math.floor(p * dur / A.Datos.TRAMO) + 1
		GameTooltip:SetOwner(g, "ANCHOR_CURSOR")
		GameTooltip:AddLine("Minuto " .. A.Tiempo(p * dur), 1, 0.82, 0)
		for _, k in ipairs({ { "dano", "Daño" }, { "cura", "Sanación" }, { "recibido", "Recibido" } }) do
			if s[k[1]] then local r, gg, b = T:C(k[1]); GameTooltip:AddDoubleLine(k[2], A.Num((s[k[1]][i] or 0) / A.Datos.TRAMO) .. "/s", r, gg, b, 1, 1, 1) end
		end
		GameTooltip:Show()
	end)
end
local function Calaveras(g, muertes, dur, solo)
	g.cal = g.cal or {}
	local n = 0
	for _, m in ipairs(muertes or {}) do
		if (not solo or m.g == solo) and m.t <= dur and n < 30 then
			n = n + 1
			local b = g.cal[n]
			if not b then
				b = CreateFrame("Button", nil, g); b:SetWidth(16); b:SetHeight(16)
				b.t = b:CreateTexture(nil, "OVERLAY"); b.t:SetAllPoints(); b.t:SetTexture(A.MEDIA .. "g_calavera"); b.t:SetVertexColor(1, 0.4, 0.3)
				b:SetScript("OnEnter", function(s)
					GameTooltip:SetOwner(s, "ANCHOR_TOP")
					GameTooltip:AddLine(A.Apodo(s.m.n) .. " murió en " .. A.Tiempo(s.m.t), 1, 0.4, 0.3)
					GameTooltip:AddLine((s.m.por or "?") .. ": " .. (A.Modos.Hechizo({ id = s.m.id })), 1, 1, 1); GameTooltip:Show()
				end)
				b:SetScript("OnLeave", function() GameTooltip:Hide() end)
				b:SetScript("OnClick", function(s) F.muerte = s.m; F:Tab("Muertes") end)
				g.cal[n] = b
			end
			b.m = m
			b:SetFrameLevel(g:GetFrameLevel() + 4)
			b:ClearAllPoints(); b:SetPoint("TOP", g, "TOPLEFT", m.t / dur * g:GetWidth(), 0); b:Show()
		end
	end
	for i = n + 1, #g.cal do g.cal[i]:Hide() end
end
H["Línea de tiempo"] = {
	Crear = function(p)
		p.g = {}
		for i = 1, 2 do
			local c = Caja(p, "", 0, -(i - 1) * 225, 629, 219)
			local g = T:Grafica(c, 200); g:SetPoint("TOPLEFT", 8, -28); g:SetPoint("BOTTOMRIGHT", -8, 20)
			Reloj(c, g)
			c.mx = T:Texto(c, 10, "tenue", "RIGHT"); c.mx:SetPoint("TOPRIGHT", -8, -7)
			c.h = {}
			for k = 0, 4 do
				local t = T:Texto(c, 9, "tenue", k == 0 and "LEFT" or k == 4 and "RIGHT" or "CENTER")
				t:SetPoint(k == 0 and "BOTTOMLEFT" or k == 4 and "BOTTOMRIGHT" or "BOTTOM", c, "BOTTOMLEFT", 8 + k / 4 * 613, 5); c.h[k] = t
			end
			g.c = c; p.g[i] = g
		end
		p.ley = T:Texto(p.g[1].c, 10, "texto"); p.ley:SetPoint("TOP", 0, -7)
	end,
	Pintar = function(p, j, seg, dur)
		p.ley:SetText(A.Hex(T:C("dano")) .. "Daño|r    " .. A.Hex(T:C("cura")) .. "Sanación|r    " .. A.Hex(T:C("recibido")) .. "Recibido|r")
		for i, d in ipairs({ { A.Apodo(j.n), j.s }, { "Toda la banda", seg.s } }) do
			local g = p.g[i]
			local hay = d[2] and next(d[2]) ~= nil
			g.c.t:SetText(hay and d[1] or (d[1] .. ": la línea de tiempo está en cada combate, no en el total"))
			local mx = F.Curvas(g, d[2], dur, i == 1 and { "dano", "cura", "recibido" } or { "dano", "cura" })
			g.datos = hay and { d[2], dur } or nil
			g.c.mx:SetText(hay and "máximo " .. A.Num(mx) .. "/s" or "")
			for k = 0, 4 do g.c.h[k]:SetText(hay and A.Tiempo(dur * k / 4) or "") end
			Calaveras(g, hay and seg.muertes or nil, dur, i == 1 and j.g or nil)
		end
	end,
}

-- ---------------------------------------------------------------- muertes: la autopsia
H.Muertes = {
	Crear = function(p)
		local a = Caja(p, "Muertes del combate", 0, 0, 190, 446)
		p.l = ListaEn(a, { alto = 24, texto = function(r) return A.Tiempo(r.m.t) end, clic = function(r) F.muerte = r.m; F:Pintar() end,
			propia = function(r) return r.m == F.muerte end })
		local b = Caja(p, "Su vida en los últimos segundos", 196, 0, 433, 140); p.tit = b.t
		p.g = T:Grafica(b, 120); p.g:SetPoint("TOPLEFT", 8, -28); p.g:SetPoint("BOTTOMRIGHT", -8, 8)
		p.c = Caja(p, "Qué pasó", 196, -146, 433, 300)
		p.f = {}
		for i = 1, 14 do
			local f = CreateFrame("Frame", nil, p.c); f:SetHeight(18)
			f:SetPoint("TOPLEFT", 6, -24 - (i - 1) * 19); f:SetPoint("TOPRIGHT", -6, -24 - (i - 1) * 19)
			f.fondo = f:CreateTexture(nil, "BACKGROUND"); f.fondo:SetTexture(T.BLANCO); f.fondo:SetPoint("TOPLEFT"); f.fondo:SetPoint("BOTTOMLEFT")
			f.hora = T:Texto(f, 10, "tenue", "RIGHT"); f.hora:SetPoint("LEFT", 0, 0); f.hora:SetWidth(34)
			f.ico = f:CreateTexture(nil, "ARTWORK"); f.ico:SetWidth(16); f.ico:SetHeight(16); f.ico:SetPoint("LEFT", 40, 0); f.ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			f.v = T:Texto(f, 11, "texto", "RIGHT"); f.v:SetPoint("RIGHT", -46, 0)
			f.vida = T:Texto(f, 10, "tenue", "RIGHT"); f.vida:SetPoint("RIGHT", -4, 0)
			f.n = T:Texto(f, 11, "texto"); f.n:SetPoint("LEFT", 60, 0); f.n:SetPoint("RIGHT", f.v, "LEFT", -6, 0); f.n:SetHeight(14)
			p.f[i] = f
		end
		p.an = T:Glifo(p.c, "anunciar", 20, "Mandar esta autopsia al chat", function() F:AnunciarMuerte() end); p.an:SetPoint("TOPRIGHT", -4, -2)
	end,
	Pintar = function(p, j, seg)
		local l, ok = {}, nil
		for i, m in ipairs(seg.muertes or {}) do
			l[#l + 1] = { k = i, n = A.Apodo(m.n), c = m.c, v = 1, m = m }
			if m == F.muerte then ok = true end
		end
		if not ok then
			F.muerte = nil
			for _, r in ipairs(l) do if r.m.g == j.g then F.muerte = r.m end end
			F.muerte = F.muerte or (l[1] and l[1].m)
		end
		p.l:Poner(l, #l, 1)
		local m = F.muerte
		for _, f in ipairs(p.f) do f:Hide() end
		p.g:Quitar("vida")
		if not m then p.tit:SetText("Nadie ha muerto. ¡Bien jugado!"); p.an:Hide(); return end
		p.an:Show()
		p.tit:SetText(("%s: lo mató %s con %s"):format(A.Apodo(m.n), m.por or "?", (A.Modos.Hechizo({ id = m.id }))))
		-- curva de vida: un punto cada medio segundo con el último valor conocido
		local ini = m.ev[1] and math.min(m.ev[1].t, -2) or -2
		local pts, n, h, k = {}, math.max(math.ceil(-ini * 2), 2), 100, 1
		for i = 1, n do
			local t = ini + (i - 1) / 2
			while m.ev[k] and m.ev[k].t <= t do h = m.ev[k].h or h; k = k + 1 end
			pts[i] = h
		end
		pts[n + 1] = 0
		p.g:Capa("vida", pts, n + 1, 100, T:C("rojo"))
		local desde = math.max(#m.ev - #p.f, 0)
		for i, f in ipairs(p.f) do
			local e = m.ev[desde + i]
			if e then
				local nom, ico = A.Modos.Hechizo({ id = e.id }, e.id)
				f.hora:SetText(("%.1f"):format(e.t):gsub("%.", ","))
				f.ico:SetTexture(ico)
				f.n:SetText(nom .. "  |cffb0a890" .. tostring(e.q or "") .. "|r")
				local r, g, b = T:C(e.k == "c" and "verde" or "rojo")
				f.v:SetText((e.k == "c" and "+" or "-") .. A.Num(e.v) .. (e.c and "!" or "") .. ((e.a or 0) > 0 and "  |cfff2bd47(" .. A.Num(e.a) .. " abs.)|r" or ""))
				f.v:SetTextColor(r, g, b)
				f.vida:SetText(e.h and ("%d%%"):format(e.h) or "")
				f.fondo:SetVertexColor(r, g, b, 0.13); f.fondo:SetWidth(math.max((e.h or 0) / 100 * 420, 1))
				f:Show()
			end
		end
	end,
}
function F:AnunciarMuerte()
	local m = self.muerte
	if not m then return end
	A.Anuncio:Abrir(function(n)
		local l = {}
		for i = math.max(#m.ev - n + 1, 1), #m.ev do
			local e = m.ev[i]
			l[#l + 1] = ("%.1f s  %s%s  %s (%s)%s"):format(e.t, e.k == "c" and "+" or "-", A.Num(e.v), (A.Modos.Hechizo({ id = e.id }, e.id)), e.q or "?", e.h and ("  vida %d%%"):format(e.h) or "")
		end
		return ("Muerte de %s en %s"):format(m.n, A.Tiempo(m.t)), l
	end)
end

-- ---------------------------------------------------------------- auras
H.Auras = {
	Crear = function(p)
		p.b = {}
		for i, a in ipairs(AURAS) do
			local b = T:Boton(p, a[1], 160, 24, function() F.aura = i; F:Pintar() end); b:SetPoint("TOPLEFT", (i - 1) * 165, 0); p.b[i] = b
		end
		local c = Caja(p, "Tiempo que estuvo activa cada una", 0, -30, 629, 416)
		p.l = ListaEn(c, { alto = 22, ayuda = function(r, tt) if GetSpellLink(r.id) then tt:SetHyperlink("spell:" .. r.id) end end })
	end,
	Pintar = function(p, j, seg)
		for i, b in ipairs(p.b) do b:Marcar(i == F.aura) end
		p.l:Poner(A.Modos:Detalle({ aura = true }, seg, j, { AURAS[F.aura][2] }))
	end,
}

-- ---------------------------------------------------------------- comparar
local COMP = {
	{ "Daño por segundo", function(j, d) return M(j, "dano") / d end }, { "Sanación por segundo", function(j, d) return (M(j, "cura") + M(j, "absor")) / d end },
	{ "Daño recibido", function(j) return M(j, "recibido") end }, { "Actividad", function(j, d) return math.min((j.act or 0) / d * 100, 100) end, true },
	{ "Hechizos lanzados", function(j) return M(j, "lanz") end }, { "Interrupciones", function(j) return M(j, "interr") end },
	{ "Disipaciones", function(j) return M(j, "disip") end }, { "Muertes", function(j) return M(j, "muertes") end },
}
H.Comparar = {
	Crear = function(p)
		p.a = T:Texto(p, 14, "texto", "RIGHT"); p.a:SetPoint("TOPRIGHT", p, "TOPLEFT", 210, -6)
		p.elige = T:Boton(p, "Elegir rival", 170, 26, function(b) F:MenuRival(b) end); p.elige:SetPoint("TOPLEFT", 415, 0)
		p.f = {}
		for i = 1, 18 do
			local f = CreateFrame("Frame", nil, p); f:SetHeight(20); f:SetPoint("TOPLEFT", 0, -34 - (i - 1) * 22.5 - (i > #COMP and 6 or 0)); f:SetWidth(629)
			f.fondo = f:CreateTexture(nil, "BACKGROUND"); f.fondo:SetTexture(T.BLANCO); f.fondo:SetAllPoints(); f.fondo:SetVertexColor(1, 1, 1, i % 2 == 0 and 0.02 or 0.05)
			f.n = T:Texto(f, 11, "tenue", "CENTER"); f.n:SetPoint("CENTER"); f.n:SetWidth(200); f.n:SetHeight(14)
			f.l = f:CreateTexture(nil, "ARTWORK"); f.l:SetPoint("RIGHT", f, "CENTER", -104, 0); f.l:SetHeight(14)
			f.r = f:CreateTexture(nil, "ARTWORK"); f.r:SetPoint("LEFT", f, "CENTER", 104, 0); f.r:SetHeight(14)
			f.vl = T:Texto(f, 11, "texto"); f.vl:SetPoint("LEFT", 6, 0)
			f.vr = T:Texto(f, 11, "texto", "RIGHT"); f.vr:SetPoint("RIGHT", -6, 0)
			p.f[i] = f
		end
	end,
	Pintar = function(p, j, seg, dur)
		local q = F.rival and seg.j[F.rival]
		if not q or q == j then   -- por defecto: el mejor de los demás, primero de su clase
			local mejor = -1
			for _, x in pairs(seg.j) do
				if x ~= j then
					local v = M(x, "dano") + M(x, "cura") + M(x, "absor") + (x.c == j.c and 1e15 or 0)
					if v > mejor then mejor, q = v, x end
				end
			end
		end
		if q == j then q = nil end
		p.a:SetText(A.Apodo(j.n)); p.a:SetTextColor(A.Color(j.c))
		p.elige:Poner(q and (A.Hex(A.Color(q.c)) .. A.Apodo(q.n) .. "|r") or "Nadie más")
		local l = {}
		for _, c in ipairs(COMP) do l[#l + 1] = { c[1], c[2](j, dur), q and c[2](q, dur) or 0, c[3] } end
		local u, o = {}, {}
		for lado, x in ipairs({ j, q }) do
			for _, r in ipairs((A.Modos:Detalle(nil, seg, x, SanaMas(j) and { "cura", "absor" } or { "dano" }))) do
				local e = u[r.n]
				if not e then e = { r.n, 0, 0 }; u[r.n] = e; o[#o + 1] = e end
				e[lado + 1] = e[lado + 1] + r.v / dur
			end
		end
		table.sort(o, function(a, b) return math.max(a[2], a[3]) > math.max(b[2], b[3]) end)
		for _, e in ipairs(o) do l[#l + 1] = e end
		local tex = T:Barra()
		for i, f in ipairs(p.f) do
			local e = l[i]
			if e then
				local mx = math.max(e[2], e[3], 0.001)
				f.n:SetText(e[1])
				for _, s in ipairs({ { f.l, f.vl, e[2], j }, { f.r, f.vr, e[3], q } }) do
					s[1]:SetTexture(tex); s[1]:SetWidth(math.max(s[3] / mx * 150, 1))
					local r, g, b = T.Suave(A.Color(s[4] and s[4].c))
					local k = s[3] >= mx and 1 or 0.55
					s[1]:SetVertexColor(r * k, g * k, b * k)
					s[2]:SetText(e[4] and A.Pct(s[3]) or A.Num(s[3]))
				end
				f:Show()
			else f:Hide() end
		end
	end,
}
function F:MenuRival(b)
	local it = {}
	for k, x in pairs(self.seg.j) do
		if x ~= self.j then it[#it + 1] = { n = A.Hex(A.Color(x.c)) .. A.Apodo(x.n) .. "|r", der = A.Num(M(x, "dano") + M(x, "cura") + M(x, "absor")),
			v = M(x, "dano") + M(x, "cura") + M(x, "absor"), marca = self.rival == k, fn = function() F.rival = k; F:Pintar() end } end
	end
	table.sort(it, function(a, c) return a.v > c.v end)
	if #it > 0 then T:Menu(b, it, 240) end
end

-- ---------------------------------------------------------------- marco
local function Hacer()
	local f = T:Ventana("WargamesMedidorFicha", AN, AL, "Ficha")
	F.f, F.h, F.tb = f, {}, {}
	local izq = CreateFrame("Frame", nil, f); izq:SetPoint("TOPLEFT", 10, -40); izq:SetPoint("BOTTOMLEFT", 10, 10); izq:SetWidth(158)
	T:Panel(izq, "panel", "borde", 0.75)
	F.gente = T:Lista(izq, { alto = 21, sep = 2, texto = function(r) return A.Num(r.v) end,
		propia = function(r) return F.j and r.j == F.j end, clic = function(r) F.j = r.j; F:Pintar() end })
	F.gente:SetPoint("TOPLEFT", 5, -5); F.gente:SetPoint("BOTTOMRIGHT", -5, 5)
	F.ico = f:CreateTexture(nil, "ARTWORK"); F.ico:SetWidth(30); F.ico:SetHeight(30); F.ico:SetPoint("TOPLEFT", X0, -37)
	F.nom = T:Texto(f, 16, "texto"); F.nom:SetPoint("TOPLEFT", X0 + 38, -37)
	F.sub = T:Texto(f, 10, "tenue"); F.sub:SetPoint("TOPLEFT", X0 + 38, -56)
	F.combate = T:Boton(f, "", 220, 24, function(b)
		A.Medidor:MenuSegmentos(b, F.ref, function(x)
			local s, g = A.Datos:Segmento(x), F.j and F.j.g
			if not s then return end
			F.ref, F.seg, F.j = x, s, s.j[g] or s.e[g]
			if not F.j then F.j = select(2, next(s.j)) end
			F.muerte = nil
			if F.j then F:Pintar() else f:Hide() end
		end)
	end)
	F.combate:SetPoint("TOPRIGHT", -10, -39)
	for i, n in ipairs(TABS) do
		local b = T:Boton(f, n, 101, 22, function() F:Tab(n) end)
		b:SetPoint("TOPLEFT", X0 + (i - 1) * 105.6, -72); F.tb[n] = b
	end
	for n, h in pairs(H) do F.h[n] = Hoja(); h.Crear(F.h[n]) end
	local ac = 0
	f:SetScript("OnUpdate", function(_, el)   -- al día mientras dura el combate
		ac = ac + el
		if ac > 1 then
			ac = 0
			if (A.Datos.actual and (F.seg == A.Datos.actual or F.seg == A.Datos.total)) or A.Datos.prueba then F:Pintar() end
		end
	end)
	A:Escuchar("DATOS", function() if f:IsShown() and not A.Datos.prueba then
		if F.seg ~= A.Datos.total and F.seg ~= A.Datos.historial[1] then
			local sigue
			for _, s in ipairs(A.Datos.historial) do if s == F.seg then sigue = true end end
			if not sigue then f:Hide() end
		end
	end end)
end

function F:Tab(n) self.tab = n; self:Pintar() end
function F:Pintar()
	local j, seg = self.j, self.seg
	if not j or not seg then return end
	A.Auras:Volcar()
	local dur = A.Datos:Duracion(seg)
	self.f.titulo:SetText("Ficha de " .. A.Apodo(j.n))
	if seg.e[j.g] == j then self.ico:SetTexture("Interface\\Icons\\INV_Misc_Head_Dragon_01"); self.ico:SetTexCoord(0.08, 0.92, 0.08, 0.92) else T:IconoClase(self.ico, j.c) end
	self.nom:SetText(A.Apodo(j.n)); self.nom:SetTextColor(A.Color(j.c))
	self.sub:SetText(((j.c and LOCALIZED_CLASS_NAMES_MALE[j.c]) or "Enemigo") .. "  ·  " .. A.Medidor.NombreSeg(seg, seg == A.Datos.total and "total" or nil) .. "  ·  " .. A.Tiempo(dur))
	self.combate:Poner(A.Medidor.NombreSeg(seg, seg == A.Datos.total and "total" or nil) .. "  |cffb0a890cambiar|r")
	self.gente:Poner(A.Modos:Filas(self.modo, seg))
	for n, b in pairs(self.tb) do
		b:Marcar(n == self.tab)
		if n == self.tab then self.h[n]:Show() else self.h[n]:Hide() end
	end
	H[self.tab].Pintar(self.h[self.tab], j, seg, dur)
end

function F:Abrir(seg, j, modoId)
	if not seg or not j then return end
	if not self.f then Hacer() end
	self.seg, self.j, self.ref, self.muerte = seg, j, nil, nil
	local m = A.Modos:De(modoId)
	self.modo = (m.grupo or m.aura) and A.Modos:De("dano") or m
	if modoId == "muertes" then self.tab = "Muertes"
	elseif modoId == "recibido" or modoId == "dtps" then self.tab, self.med = "Detalle", 4
	elseif m.aura then
		self.tab, self.aura = "Auras", m.det[1] == "benef" and 1 or m.det[1] == "perj" and 2 or 3
	elseif self.tab == "Auras" or self.tab == "Muertes" then self.tab = "Resumen" end
	self.f:Show(); self.f:Raise()
	self:Pintar()
end
