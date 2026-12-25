--[[ Wargames Medidor - UI/Anuncio.lua: mandar una lista al chat viendo antes lo que se va a enviar. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local N = {}
A.Anuncio = N

local CANALES = {
	{ "RAID", "Banda", function() return GetNumRaidMembers() > 0 end },
	{ "PARTY", "Grupo", function() return GetNumPartyMembers() > 0 end },
	{ "GUILD", "Hermandad", function() return IsInGuild() end },
	{ "OFFICER", "Oficiales", function() return IsInGuild() end },
	{ "SAY", "Decir", function() return true end },
	{ "WHISPER", "Susurro", function() return true end },
	{ "YO", "Solo yo", function() return true end },
}
function A.Limpio(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", "")) end

local function Hacer()
	local f = T:Ventana("WargamesMedidorAnuncio", 420, 400, "Mandar al chat")
	N.f, N.b = f, {}
	for i, c in ipairs(CANALES) do
		local b = T:Boton(f, c[2], 96, 24, function() A.db.anuncio.canal = c[1]; N:Pintar() end)
		b:SetPoint("TOPLEFT", 12 + ((i - 1) % 4) * 100, -42 - math.floor((i - 1) / 4) * 28)
		N.b[c[1]] = b
	end
	N.para = T:Caja(f, 96, 24); N.para:SetPoint("TOPLEFT", 312, -70)
	T:Ayuda(N.para, "Susurrar a", "Nombre del personaje. Vacío: tu objetivo.")
	N.para:SetScript("OnTextChanged", function(s) A.db.anuncio.susurro = A.Trim(s:GetText()) end)
	local tl = T:Texto(f, 11, "tenue"); tl:SetPoint("TOPLEFT", 14, -108); tl:SetText("Líneas")
	for i, n in ipairs({ 3, 5, 10, 15, 25 }) do
		local b = T:Boton(f, n, 44, 22, function() A.db.anuncio.lineas = n; N:Pintar() end)
		b:SetPoint("TOPLEFT", 62 + (i - 1) * 48, -103)
		N.b[n] = b
	end
	local p = CreateFrame("Frame", nil, f); p:SetPoint("TOPLEFT", 12, -134); p:SetPoint("BOTTOMRIGHT", -12, 44); T:Panel(p, "panel")
	N.vista = T:Texto(p, 11, "texto"); N.vista:SetPoint("TOPLEFT", 8, -8); N.vista:SetPoint("BOTTOMRIGHT", -8, 8); N.vista:SetJustifyV("TOP")
	local e = T:Boton(f, "Enviar", 120, 26, function() N:Enviar() end); e:SetPoint("BOTTOMRIGHT", -12, 10)
end

--- fuente: una ventana del medidor o function(lineas) -> título, lista de textos
function N:Abrir(fuente)
	if not fuente then return end
	if type(fuente) == "table" then
		local w = fuente
		fuente = function(n)
			local modo, seg = A.Modos:De(w.v.modo), A.Datos:Segmento(w.v.segmento)
			local filas, suma = A.Modos:Filas(modo, seg)
			local der, l = A.Medidor.Derecha(modo, seg), {}
			for i = 1, math.min(n, #filas) do l[i] = ("%d. %s  %s"):format(i, filas[i].n, der(filas[i], suma)) end
			return ("%s: %s (%s)"):format(modo.n, A.Medidor.NombreSeg(seg, w.v.segmento), A.Tiempo(A.Datos:Duracion(seg))), l
		end
	end
	if not self.f then Hacer() end
	self.fuente = fuente
	self.para:SetText(A.db.anuncio.susurro)
	self.f:Show(); self.f:Raise()
	self:Pintar()
end
function N:Textos()
	local tit, l = self.fuente(A.db.anuncio.lineas)
	local out = { "Wargames Medidor - " .. A.Limpio(tit) }
	for _, x in ipairs(l) do out[#out + 1] = A.Limpio(x) end
	return out
end
function N:Pintar()
	for _, c in ipairs(CANALES) do
		self.b[c[1]]:Marcar(A.db.anuncio.canal == c[1])
		self.b[c[1]]:SetAlpha(c[3]() and 1 or 0.4)
	end
	for _, n in ipairs({ 3, 5, 10, 15, 25 }) do self.b[n]:Marcar(A.db.anuncio.lineas == n) end
	if A.db.anuncio.canal == "WHISPER" then self.para:Show() else self.para:Hide() end
	local t = self:Textos()
	local ver = {}
	for i = 1, math.min(#t, 14) do ver[i] = t[i] end
	if #t > 14 then ver[14] = "..." end
	self.vista:SetText(table.concat(ver, "\n"))
end
function N:Enviar()
	local canal, t = A.db.anuncio.canal, self:Textos()
	if #t < 2 then A:Print("no hay nada que mandar.") return end
	for _, c in ipairs(CANALES) do if c[1] == canal and not c[3]() then A:Print("ahora no puedes usar ese canal: " .. c[2] .. ".") return end end
	local para
	if canal == "WHISPER" then
		para = A.db.anuncio.susurro ~= "" and A.db.anuncio.susurro or (UnitIsPlayer("target") and UnitName("target"))
		if not para then A:Print("escribe a quién susurrar o selecciona a un jugador.") return end
	end
	self.f:Hide()
	for i, l in ipairs(t) do
		if canal == "YO" then DEFAULT_CHAT_FRAME:AddMessage(l, 1, 0.85, 0.5)
		else A:Despues((i - 1) * 0.25, function() SendChatMessage(l:sub(1, 250), canal, nil, para) end) end
	end
end
