--[[ Wargames Medidor - UI/Informe.lua: al caer un jefe, medallas de la banda y tu comparación con tu propio récord. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local R = {}
A.Informe = R

local function Mejor(seg, f, menos)
	local q, v
	for _, j in pairs(seg.j) do
		local x = f(j)
		if x and x > 0 and (not v or (menos and x < v) or (not menos and x > v)) then q, v = j, x end
	end
	return q, v
end
local function Med(k) return function(j) return j.m[k] end end

local I = "Interface\\Icons\\"
function R:Medallas(seg)
	local d, l = A.Datos:Duracion(seg), {}
	local function Pon(tit, ico, q, t) if q then l[#l + 1] = { tit = tit, ico = I .. ico, n = A.Apodo(q.n), c = q.c, t = t, j = q } end end
	local q, v = Mejor(seg, Med("dano")); Pon("Más daño", "Ability_Warrior_SavageBlow", q, v and A.Num(v / d) .. " por segundo")
	q, v = Mejor(seg, function(j) return (j.m.cura or 0) + (j.m.absor or 0) end); Pon("Mejor sanador", "Spell_Holy_FlashHeal", q, v and A.Num(v / d) .. " por segundo")
	q, v = Mejor(seg, Med("absor")); Pon("Muralla de escudos", "Spell_Holy_PowerWordShield", q, v and A.Num(v) .. " absorbidos")
	q, v = Mejor(seg, Med("recibido")); Pon("Muro de la banda", "Ability_Defend", q, v and A.Num(v) .. " encajados")
	q, v = Mejor(seg, Med("interr")); Pon("Boca cerrada", "Ability_Kick", q, v and v .. " interrupciones")
	q, v = Mejor(seg, Med("disip")); Pon("Manos limpias", "Spell_Holy_DispelMagic", q, v and v .. " disipaciones")
	q, v = Mejor(seg, function(j) return (j.act or 0) / d * 100 end); Pon("Sin descanso", "INV_Misc_PocketWatch_01", q, v and A.Pct(math.min(v, 100)) .. " activo")
	q, v = Mejor(seg, Med("fallos"))
	if q then Pon("Le gusta el fuego", "Spell_Fire_SelfDestruct", q, v .. " golpes evitables")
	elseif seg.muertes[1] then local m = seg.muertes[1]; Pon("Primera baja", "Ability_Creature_Cursed_02", m, "en " .. A.Tiempo(m.t)) end
	return l
end

local function Hacer()
	local f = T:Ventana("WargamesMedidorInforme", 520, 336, "Informe")
	f:ClearAllPoints(); f:SetPoint("TOP", 0, -90)
	R.f, R.c = f, {}
	R.res = T:Texto(f, 17, "texto"); R.res:SetPoint("TOPLEFT", 14, -40)
	R.sub = T:Texto(f, 11, "tenue"); R.sub:SetPoint("TOPLEFT", 14, -62)
	for i = 1, 8 do
		local b = CreateFrame("Button", nil, f); b:SetWidth(242); b:SetHeight(44)
		b:SetPoint("TOPLEFT", 14 + ((i - 1) % 2) * 250, -84 - math.floor((i - 1) / 2) * 49)
		T:Panel(b, "panel", "borde", 0.8)
		b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetWidth(34); b.ico:SetHeight(34); b.ico:SetPoint("LEFT", 5, 0); b.ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.tit = T:Texto(b, 10, "acento"); b.tit:SetPoint("TOPLEFT", 46, -7)
		b.t = T:Texto(b, 10, "tenue", "RIGHT"); b.t:SetPoint("TOPRIGHT", -7, -7)
		b.n = T:Texto(b, 13, "texto"); b.n:SetPoint("BOTTOMLEFT", 46, 7)
		local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.BLANCO); hl:SetAllPoints(); hl:SetVertexColor(1, 1, 1, 0.08)
		b:SetScript("OnClick", function(s) local j = R.seg.j[s.d.j.g]; if j then A.Ficha:Abrir(R.seg, j) end end)
		R.c[i] = b
	end
	R.rec = T:Texto(f, 11, "acento"); R.rec:SetPoint("BOTTOMLEFT", 14, 16); R.rec:SetPoint("RIGHT", -150, 0); R.rec:SetHeight(28)
	local an = T:Boton(f, "Mandar al chat", 120, 26, function()
		A.Anuncio:Abrir(function(n)
			local l = {}
			for i, m in ipairs(R:Medallas(R.seg)) do if i <= n then l[i] = ("%s: %s (%s)"):format(m.tit, m.n, m.t) end end
			return ("%s en %s"):format(R.seg.n, A.Tiempo(A.Datos:Duracion(R.seg))), l
		end)
	end)
	an:SetPoint("BOTTOMRIGHT", -14, 12)
	f:SetScript("OnUpdate", function(s, el)
		if not s.quedan then return end
		if MouseIsOver(s) then s.quedan = nil; s:SetAlpha(1) return end
		s.quedan = s.quedan - el
		s:SetAlpha(math.max(math.min(s.quedan, 1), 0))
		if s.quedan <= 0 then s:Hide() end
	end)
	f:SetScript("OnHide", function(s) s.quedan = nil; s:SetAlpha(1) end)
end

function R:Abrir(seg, solo)
	seg = seg or A.Datos:Segmento("actual")
	if not seg then A:Print("todavía no hay ningún combate.") return end
	if not self.f then Hacer() end
	self.seg = seg
	self.f.titulo:SetText("Informe del combate")
	self.res:SetText(seg.n .. (seg.jefe and (seg.exito and "  |cff73d966Victoria|r" or "  |cffe64d38Derrota|r") or ""))
	local d = A.Datos:Duracion(seg)
	self.sub:SetText(("%s  ·  %s de daño por segundo  ·  %d %s%s"):format(A.Tiempo(d), A.Num(A.Datos:Banda(seg, "dano") / d), #seg.muertes, #seg.muertes == 1 and "muerte" or "muertes",
		seg.pull and "  ·  empezó " .. A.Apodo(seg.pull.n) or ""))
	local l = self:Medallas(seg)
	for i, b in ipairs(self.c) do
		local m = l[i]
		if m then
			b.d = m; b.ico:SetTexture(m.ico); b.tit:SetText(m.tit); b.t:SetText(m.t); b.n:SetText(m.n); b.n:SetTextColor(A.Color(m.c)); b:Show()
		else b:Hide() end
	end
	local r = A.db.records[A.PJ()] and A.db.records[A.PJ()][seg.n]
	self.rec:SetText(seg.recordD and ("¡Tu mejor daño aquí! Antes: " .. A.Num(seg.antes.dps)) or seg.recordH and ("¡Tu mejor sanación aquí! Antes: " .. A.Num(seg.antes.hps))
		or (r and ("Tu récord: %s de daño y %s de sanación por segundo"):format(A.Num(r.dps), A.Num(r.hps))) or "")
	self.f:Show()
	self.f.quedan = solo and A.db.informeSegundos or nil
end

A:Escuchar("COMBATE", function(empieza, seg)
	if empieza then if R.f and R.f.quedan then R.f:Hide() end
	elseif seg and seg.jefe and seg.exito and A.db.informe then A:Despues(1.5, function() if not A.Datos.actual then R:Abrir(seg, true) end end) end
end)
