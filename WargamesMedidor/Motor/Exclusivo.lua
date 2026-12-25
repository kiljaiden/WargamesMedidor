--[[ Wargames Medidor - Motor/Exclusivo.lua (WoW 3.3.5a)
     Medidor único: Wargames Medidor es el medidor de daño principal de la comunidad. Con la opción «unico»
     encendida (de serie), las ventanas de los demás medidores se ocultan y se mantienen ocultas:
       · Details (todas sus ventanas, también si se vuelven a abrir solas al entrar en combate),
       · Skada (y deja de recoger datos si su opción «ocultar desactiva» está puesta),
       · Centinela Damage Meter (desde la 6.0.1 se aparta solo; aquí, por si es una versión anterior),
       · EllesmereUI Damage Meters, Recount y TinyDPS.
     El medidor de amenaza de Pathwatch Raid Tools no se toca: no es un medidor de daño.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local X = {}
A.Exclusivo = X

X.ocultos = {}   -- nombre del addon -> true si se ha ocultado algo suyo

local function Ocultar(f) if f and f.IsShown and f:IsShown() then f:Hide(); return true end end

local OTROS = {
	{ "Details", function()
		local d = _G._detalhes or _G.Details
		if not (d and d.tabela_instancias) then return end
		local algo
		for _, inst in ipairs(d.tabela_instancias) do
			if inst.ativa and inst.baseframe and inst.ShutDown then pcall(inst.ShutDown, inst); algo = true end
		end
		return algo
	end },
	{ "Skada", function()
		local s = _G.Skada
		if not (s and s.SetActive) then return end
		local algo
		local ok, wins = pcall(s.GetWindows, s)
		for _, w in ipairs(ok and type(wins) == "table" and wins or {}) do
			local f = w.db and _G["SkadaBarWindow" .. tostring(w.db.name)]
			if (f and f:IsShown()) or (w.IsShown and w:IsShown()) then algo = true end
		end
		if algo or not X.skadaHecho then X.skadaHecho = true; pcall(s.SetActive, s, false); return true end
	end },
	{ "Centinela_DamageMeter", function()
		local algo
		for i = 1, 10 do if Ocultar(_G["CentinelaMeterWindow" .. i]) then algo = true end end
		return algo
	end },
	{ "EllesmereUIDamageMeters", function()
		local algo
		for i = 1, 5 do if Ocultar(_G["EllesmereUIDMFrame" .. i]) then algo = true end end
		return algo
	end },
	{ "Recount", function()
		local r = _G.Recount
		return r and Ocultar(r.MainWindow)
	end },
	{ "TinyDPS", function() return Ocultar(_G.tdpsFrame) end },
}

--- Oculta las ventanas de los otros medidores que estén cargados.
function X:Aplicar()
	if not (A.db and A.db.unico) then return end
	for _, o in ipairs(OTROS) do
		if IsAddOnLoaded(o[1]) then
			local ok, algo = pcall(o[2])
			if ok and algo then self.ocultos[o[1]] = true end
		end
	end
end

--- Lista legible de los medidores apartados (para las opciones).
function X:Texto()
	local t = {}
	for _, o in ipairs(OTROS) do if IsAddOnLoaded(o[1]) then t[#t + 1] = o[1]:gsub("_DamageMeter", " Damage Meter"):gsub("DamageMeters", " Damage Meters") end end
	if #t == 0 then return "No hay otros medidores cargados." end
	return "Medidores cargados que se mantienen ocultos: " .. table.concat(t, ", ") .. "."
end

function X:Cambiar()
	if A.db.unico then
		self:Aplicar()
		A:Print("medidor único: los demás medidores quedan ocultos.")
	else
		A:Print("medidor único apagado. Recarga (/reload) para volver a ver los demás medidores.")
	end
end

-- Se revisa al entrar, tras cada combate, al cambiar de zona y, por si un addon reabre su ventana, cada 5 s.
A:Escuchar("LISTO", function()
	A:Despues(2, function() X:Aplicar() end)
	A:Despues(8, function() X:Aplicar() end)
end)
A:On("PLAYER_REGEN_DISABLED", function() X:Aplicar() end)
A:On("PLAYER_REGEN_ENABLED", function() A:Despues(1, function() X:Aplicar() end) end)
A:On("ZONE_CHANGED_NEW_AREA", function() A:Despues(2, function() X:Aplicar() end) end)
local reloj = CreateFrame("Frame")
reloj.t = 0
reloj:SetScript("OnUpdate", function(self, el)
	self.t = self.t + el
	if self.t < 5 then return end
	self.t = 0
	if A.listo then X:Aplicar() end
end)
