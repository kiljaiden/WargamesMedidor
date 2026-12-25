--[[ Wargames Medidor - Motor/Auras.lua
     Tiempo activo de beneficios y perjuicios. Varias copias del mismo efecto cuentan una sola vez. ]]
local _, ns = ...
local A = ns.A
local X = { t = {} }
A.Auras = X

local function Anotar(a, ahora)
	local s = ahora - a.ini
	if s <= 0 then return end
	a.ini = ahora
	local veces = a.nueva and 1 or 0
	a.nueva = nil
	if a.p then A.Datos:Suma(a.p, a.med, s, a.id, a.id, nil, nil, nil, nil, veces)
	else A.Datos:SumaE(a.e, a.med, s, a.id, a.id, nil, nil, nil, veces) end
end

--- dueno: ficha del jugador o nombre del enemigo a quien se le apunta; sub distingue las copias
function X:Pon(dueno, med, id, sub)
	local p = type(dueno) == "table" and dueno
	local k = med .. (p and p.g or dueno) .. id
	local a = self.t[k]
	if not a then a = { p = p or nil, e = not p and dueno or nil, med = med, id = id, ini = GetTime(), nueva = true, q = {}, c = 0 }; self.t[k] = a end
	if not a.q[sub] then a.q[sub] = true; a.c = a.c + 1 end
end
function X:Quita(dueno, med, id, sub)
	local k = med .. (type(dueno) == "table" and dueno.g or dueno) .. id
	local a = self.t[k]
	if not a then return end
	if a.q[sub] then a.q[sub] = nil; a.c = a.c - 1 end
	if a.c <= 0 then Anotar(a, GetTime()); self.t[k] = nil end
end
--- Pasa al almacén lo que sigue puesto, para que las listas estén al día
function X:Volcar()
	if not A.Datos.actual then return end
	local ahora = GetTime()
	for _, a in pairs(self.t) do Anotar(a, ahora) end
end
function X:Empezar()
	wipe(self.t)
	for u in A.Grupo:Unidades() do
		local p = A.Grupo.gente[UnitGUID(u) or ""]
		if p then
			for i = 1, 40 do
				local n, _, _, _, _, _, _, c, _, _, id = UnitAura(u, i, "HELPFUL")
				if not n then break end
				if id then self:Pon(p, "benef", id, (c and UnitGUID(c)) or "?") end
			end
		end
	end
end
function X:Terminar() self:Volcar(); wipe(self.t) end
