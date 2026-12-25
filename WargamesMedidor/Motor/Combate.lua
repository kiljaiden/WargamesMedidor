--[[ Wargames Medidor - Motor/Combate.lua
     Empieza y termina los combates, reconoce al jefe, guarda récords y lleva el ensayo en el muñeco. ]]
local _, ns = ...
local A = ns.A
local C = { enemigos = {} }
A.Combate = C

-- Encuentros que no acaban con la muerte del jefe: cuenta como victoria si la banda sigue en pie
local SIN_MUERTE = { [36789] = true, [32845] = true, [32865] = true, [32906] = true, [32871] = true, [36939] = true, [36948] = true }

-- Solo criaturas (F13) y vehículos (F15): las mascotas llevan otro número en ese hueco
local function Npc(guid)
	local t = guid and guid:sub(3, 5)
	if t == "F13" or t == "F15" then return tonumber(guid:sub(9, 12), 16) end
end

function C:Iniciar(p, id, contra)
	local D = A.Datos
	if D.actual then return end
	if D.prueba then A.Prueba:Alternar() end   -- un combate de verdad manda más que la muestra
	D:Nuevo()
	wipe(self.enemigos)
	self.jefe, self.vence = nil, nil
	self.t, self.calma = GetTime(), nil
	if p then D.actual.pull = { n = p.n, id = id, contra = contra } end
	A.Auras:Empezar()
	A.Absorciones:Mirar()
	if A.db.volverActual then A.Medidor:VolverActual() end
	A:Avisar("COMBATE", true)
end

function C:Enemigo(guid, nombre, cant)
	self.enemigos[nombre] = (self.enemigos[nombre] or 0) + cant
	if self.jefe then return end
	local id = Npc(guid)
	local j = id and ns.Jefes[id]
	if j then self:EsJefe(j, id, nombre) end
end
function C:EsJefe(nombre, id, real)
	local a = A.Datos.actual
	if self.jefe or not a then return end
	self.jefe = id
	a.jefe, a.n, a.npc = true, nombre, id
	if A.db.avisoPull and a.pull then
		A:Print(("%s: empezó %s con %s."):format(nombre, a.pull.n, GetSpellInfo(a.pull.id) or "un golpe"))
	end
end

-- Jefes que no están en la lista: los de marco de calavera
local function MirarObjetivos()
	if not IsInInstance() then return end   -- los muñecos de entrenamiento también llevan calavera
	for u in A.Grupo:Unidades() do
		local t = u == "player" and "target" or u .. "target"
		if UnitExists(t) and UnitCanAttack("player", t) and UnitAffectingCombat(t) and not UnitIsPlayer(t)
			and (UnitClassification(t) == "worldboss" or UnitLevel(t) == -1) then
			C:EsJefe(UnitName(t), Npc(UnitGUID(t)) or 0)
			return
		end
	end
end

function C:HaMuerto(guid, nombre)
	local a = A.Datos.actual
	if not a or not a.jefe then return end
	local id = Npc(guid)
	if id and (id == a.npc or ns.Jefes[id] == a.n) then self.vence = true end
end

local function AlguienCombate()
	for u in A.Grupo:Unidades() do if UnitAffectingCombat(u) then return true end end
end
local function Vivos()
	local v, n = 0, 0
	for u in A.Grupo:Unidades() do n = n + 1; if not UnitIsDeadOrGhost(u) then v = v + 1 end end
	return v, n
end

function C:Terminar()
	local D = A.Datos
	local a = D.actual
	if not a then return end
	A.Absorciones:Procesar(true)
	A.Auras:Terminar()
	local dur = GetTime() - a.ini
	if a.jefe then
		local v, n = Vivos()
		a.exito = (self.vence and v > 0) or (SIN_MUERTE[a.npc] and v > n / 2) or false
	else
		local mejor, cual = 0, nil
		for k, t in pairs(self.enemigos) do if t > mejor then mejor, cual = t, k end end
		a.n = cual or "Combate"
	end
	local vale = dur >= A.db.minimo and (a.jefe or not A.db.soloJefes) and next(a.j) ~= nil
	local seg = D:Cerrar(vale)
	if vale and seg.jefe and seg.exito then self:Record(seg) end
	A:Avisar("COMBATE", false, vale and seg or nil)
end

--- Récords personales por jefe
function C:Record(seg)
	local yo = seg.j[UnitGUID("player")]
	if not yo then return end
	local pj = A.PJ()
	A.db.records[pj] = A.db.records[pj] or {}
	local r = A.db.records[pj][seg.n] or {}
	local dps, hps = (yo.m.dano or 0) / seg.dur, ((yo.m.cura or 0) + (yo.m.absor or 0)) / seg.dur
	seg.antes = { dps = r.dps, hps = r.hps }
	if dps > (r.dps or 0) then r.dps, r.fechaD = dps, date("%d/%m/%y"); seg.recordD = seg.antes.dps and true end
	if hps > (r.hps or 0) then r.hps, r.fechaH = hps, date("%d/%m/%y"); seg.recordH = seg.antes.hps and true end
	A.db.records[pj][seg.n] = r
end

-- ---------------------------------------------------------------- vigilancia
A:On("PLAYER_REGEN_DISABLED", function() C:Iniciar() end)
local ac, obj = 0, 0
CreateFrame("Frame"):SetScript("OnUpdate", function(_, el)
	ac = ac + el
	if ac < 0.5 then return end
	local paso = ac
	ac = 0
	if not A.Datos or not A.Datos.actual then return end
	if not C.jefe then
		obj = obj + paso
		if obj > 1 then obj = 0; MirarObjetivos() end
	end
	if AlguienCombate() then C.calma = nil
	else
		C.calma = (C.calma or 0) + paso
		if C.calma >= 1.5 and GetTime() - C.t > 2 then C:Terminar() end
	end
	if C.ensayo then C:MirarEnsayo() end
end)
A:On("PLAYER_LOGOUT", function() if A.Datos.actual then C:Terminar() end end)

-- Al entrar en otra mazmorra o banda: empezar de cero
local ultima
StaticPopupDialogs.WARGAMESMEDIDOR_REINICIAR = {
	text = "|cffd4a017Wargames Medidor|r\n\n¿Empezar de cero en %s?", button1 = YES, button2 = NO,
	OnAccept = function() A.Datos:Reiniciar() end, timeout = 30, whileDead = 1, hideOnEscape = 1,
}
A:On("PLAYER_ENTERING_WORLD", function()
	A:Despues(2, function()
		local dentro, tipo = IsInInstance()
		local aqui = dentro and tipo ~= "none" and GetInstanceInfo() or nil
		local antes = WargamesMedidorPJ.sitio
		if aqui then
			if antes ~= aqui and #A.Datos.historial > 0 and not A.Datos.actual then
				if A.db.reiniciar == "siempre" then A.Datos:Reiniciar()
				elseif A.db.reiniciar == "preguntar" then StaticPopup_Show("WARGAMESMEDIDOR_REINICIAR", aqui) end
			end
			WargamesMedidorPJ.sitio = aqui
		end
	end)
end)

-- ---------------------------------------------------------------- ensayo en el muñeco
function C:Ensayo(seg)
	if A.Datos.actual then A:Print("sal de combate antes de empezar un ensayo.") return end
	self.ensayo = { seg = math.max(10, math.min(seg, 600)) }
	A:Print(("ensayo de %d segundos: empieza a contar con tu primer golpe."):format(self.ensayo.seg))
end
function C:MirarEnsayo()
	local a, e = A.Datos.actual, self.ensayo
	if not a or GetTime() - a.ini < e.seg then return end
	self.ensayo = nil
	local yo = a.j[UnitGUID("player")]
	local dps = yo and (yo.m.dano or 0) / (GetTime() - a.ini) or 0
	local pj = A.PJ()
	local t = A.db.ensayo[pj] or {}
	A.db.ensayo[pj] = t
	local antes = t[e.seg]
	PlaySound("ReadyCheck")
	A:Print(("ensayo terminado: |cffffd100%s|r de daño por segundo."):format(A.Num(dps)))
	if not antes or dps > antes then
		t[e.seg] = dps
		A:Print(antes and ("¡récord! Antes: %s (+%s)."):format(A.Num(antes), A.Pct((dps / antes - 1) * 100)) or "es tu primera marca con esta duración.")
	else A:Print(("tu récord sigue en %s."):format(A.Num(antes))) end
end
