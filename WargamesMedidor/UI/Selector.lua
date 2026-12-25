--[[ Wargames Medidor - UI/Selector.lua: elegir qué mide una ventana. Categorías a la izquierda, buscador y favoritos. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local S = { cat = "Favoritos" }
A.Selector = S

local ICO = { Favoritos = "Achievement_PVP_A_A", ["Daño"] = "Ability_Warrior_SavageBlow", Defensa = "Ability_Defend", ["Sanación"] = "Spell_Holy_FlashHeal",
	Utilidad = "Ability_Kick", ["Control y auras"] = "Spell_Nature_Polymorph", Enemigos = "INV_Misc_Head_Dragon_01", ["Mis modos"] = "INV_Misc_Note_01" }
local AN, AL, LADO = 500, 336, 132

local function Plano(s)   -- minúsculas y sin tildes, para buscar
	s = s:lower()
	for a, b in pairs({ ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n" }) do s = s:gsub(a, b) end
	return s
end

local function Hacer()
	local cierre = CreateFrame("Button", nil, UIParent)
	cierre:SetAllPoints(); cierre:SetFrameStrata("DIALOG"); cierre:SetFrameLevel(1); cierre:Hide()
	cierre:RegisterForClicks("LeftButtonDown", "RightButtonDown")
	cierre:SetScript("OnClick", function() cierre:Hide() end)
	local f = CreateFrame("Frame", nil, cierre)
	f:SetFrameLevel(5); f:SetWidth(AN); f:SetHeight(AL); f:EnableMouse(true); f:SetClampedToScreen(true)
	T:Panel(f, "fondo", "borde", 0.98)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, d) S.salto = (S.salto or 0) - d * 2; S:Pintar() end)
	S.f, S.cierre, S.cats, S.b = f, cierre, {}, {}

	S.caja = T:Caja(f, AN - LADO - 18, 24); S.caja:SetPoint("TOPLEFT", LADO + 8, -8)
	local pista = T:Texto(S.caja, 11, "tenue"); pista:SetPoint("LEFT", 8, 0); pista:SetText("Buscar entre todos los modos")
	S.caja:SetScript("OnTextChanged", function(s) if s:GetText() == "" then pista:Show() else pista:Hide() end; S:Pintar() end)
	S.caja:SetScript("OnEscapePressed", function() cierre:Hide() end)

	local cats = { "Favoritos" }
	for _, c in ipairs(A.Modos.cats) do cats[#cats + 1] = c end
	for i, c in ipairs(cats) do
		local b = T:Boton(f, "", LADO - 8, 30, function() S.cat, S.salto = c, 0; S.caja:SetText(""); S.caja:ClearFocus(); S:Pintar() end)
		b:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 33)
		local t = b:CreateTexture(nil, "OVERLAY"); t:SetTexture("Interface\\Icons\\" .. ICO[c]); t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		t:SetWidth(20); t:SetHeight(20); t:SetPoint("LEFT", 5, 0)
		b.fs:ClearAllPoints(); b.fs:SetPoint("LEFT", 31, 0); b.fs:SetPoint("RIGHT", -3, 0); b.fs:SetJustifyH("LEFT"); b.fs:SetHeight(14)
		b:Poner(c)
		S.cats[c] = b
	end
	local nueva = T:Boton(f, "Abrir en ventana nueva", LADO - 8, 26, function(b) S.enNueva = not S.enNueva; b:Marcar(S.enNueva) end)
	nueva:SetPoint("BOTTOMLEFT", 8, 8); S.nueva = nueva
	S.pie = T:Texto(f, 11, "tenue"); S.pie:SetPoint("BOTTOMLEFT", LADO + 10, 10); S.pie:SetPoint("BOTTOMRIGHT", -10, 10); S.pie:SetHeight(28); S.pie:SetJustifyV("BOTTOM")
end

local function Fila(i)
	local b = S.b[i]
	if b then return b end
	b = CreateFrame("Button", nil, S.f)
	local an = (AN - LADO - 20) / 2
	b:SetWidth(an - 3); b:SetHeight(28)
	b:SetPoint("TOPLEFT", LADO + 8 + ((i - 1) % 2) * an, -40 - math.floor((i - 1) / 2) * 31)
	T:Panel(b, "panel")
	local luz = T:Textura(b, "ARTWORK", "cabecera", "acento", 0.30); luz:SetAllPoints(); luz:Hide(); b.luz = luz
	b.ico = b:CreateTexture(nil, "OVERLAY"); b.ico:SetWidth(22); b.ico:SetHeight(22); b.ico:SetPoint("LEFT", 3, 0); b.ico:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.fs = T:Texto(b, 11, "texto"); b.fs:SetPoint("LEFT", 30, 0); b.fs:SetPoint("RIGHT", -20, 0); b.fs:SetHeight(14)
	b.fav = CreateFrame("Button", nil, b); b.fav:SetWidth(16); b.fav:SetHeight(16); b.fav:SetPoint("RIGHT", -3, 0)
	b.fav.t = b.fav:CreateTexture(nil, "OVERLAY"); b.fav.t:SetTexture(A.MEDIA .. "g_estrella"); b.fav.t:SetAllPoints()
	b.fav:SetScript("OnClick", function()
		local id = b.modo.id
		A.db.favoritos[id] = not A.db.favoritos[id]
		S:Pintar()
	end)
	T:Ayuda(b.fav, "Favorito")
	b:SetScript("OnEnter", function(s)
		s.luz:Show()
		S.pie:SetText(s.modo.ayuda or (s.modo.tasa and "Total y ritmo por segundo." or "Clic en un jugador para abrir su ficha."))
	end)
	b:SetScript("OnLeave", function(s) if not s.puesto then s.luz:Hide() end end)
	b:SetScript("OnClick", function(s)
		PlaySound("igMainMenuOptionCheckBoxOn")
		S.cierre:Hide()
		if S.enNueva then A.Medidor:Nueva(s.modo.id) return end
		S.w.v.modo, S.w.quien = s.modo.id, nil
		A.Medidor:Pintar(S.w)
	end)
	S.b[i] = b
	return b
end

function S:Pintar()
	if not self.w then return end
	local busca, l = Plano(A.Trim(self.caja:GetText())), {}
	for _, m in ipairs(A.Modos.lista) do
		local va
		if busca ~= "" then va = Plano(m.n):find(busca, 1, true)
		elseif self.cat == "Favoritos" then va = A.db.favoritos[m.id]
		else va = m.cat == self.cat end
		if va then l[#l + 1] = m end
	end
	self.salto = math.max(0, math.min(self.salto or 0, math.ceil(#l / 2) * 2 - 16))
	for c, b in pairs(self.cats) do b:Marcar(busca == "" and c == self.cat) end
	for i = 1, 16 do
		local m = l[i + self.salto]
		if m then
			local b = Fila(i)
			b.modo, b.puesto = m, self.w.v.modo == m.id
			b.ico:SetTexture(m.ico); b.fs:SetText(m.n)
			if b.puesto then b.luz:Show() else b.luz:Hide() end
			if A.db.favoritos[m.id] then local r, g, bb = T:C("acento"); b.fav.t:SetVertexColor(r, g, bb, 1) else b.fav.t:SetVertexColor(1, 1, 1, 0.14) end
			b:Show()
		elseif self.b[i] then self.b[i]:Hide() end
	end
	self.pie:SetText(#l == 0 and (busca ~= "" and "Ningún modo se llama así." or "Marca la estrella de un modo para tenerlo aquí.") or "")
end

function S:Abrir(w)
	if not self.f then Hacer() end
	self.w = w
	self.enNueva = false; self.nueva:Marcar(false)
	self.caja:SetText("")
	if self.cat ~= "Favoritos" then self.cat = A.Modos:De(w.v.modo).cat end
	self.f:ClearAllPoints()
	local x = w.f:GetCenter()
	if x * w.f:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2 then self.f:SetPoint("TOPRIGHT", w.f, "TOPLEFT", -4, 0)
	else self.f:SetPoint("TOPLEFT", w.f, "TOPRIGHT", 4, 0) end
	self.cierre:Show()
	self:Pintar()
end
