--[[ Wargames Medidor - Motor/Modos.lua
     Todas las listas. Un modo normal solo dice qué medida usa; los especiales traen su función.
       med    medida principal          extra  medida que se suma y se pinta más clara (absorciones)
       det    medidas del desglose      tasa   se puede leer por segundo
       valor  function(j, seg, dur)     grupo  function(seg, dur) -> filas que no son jugadores
       f      "num" | "pct" | "seg"     enem   lista de enemigos                                                  ]]
local _, ns = ...
local A = ns.A
local M = { lista = {}, por = {}, cats = { "Daño", "Defensa", "Sanación", "Utilidad", "Control y auras", "Enemigos", "Mis modos" } }
A.Modos = M

local I = "Interface\\Icons\\"
local function Modo(cat, id, n, ico, t)
	t = t or {}
	t.id, t.n, t.ico, t.cat = id, n, I .. ico, cat
	t.med = t.med or (not t.valor and not t.grupo and id) or nil
	t.det = t.det or (t.med and { t.med, t.extra })
	t.f = t.f or "num"
	M.lista[#M.lista + 1] = t
	M.por[id] = t
end

-- ---------------------------------------------------------------- nombres
function M.Hechizo(h, clave)
	if type(h.id) == "number" and h.id > 0 then
		local n, _, ico = GetSpellInfo(h.id)
		n = n or ("Hechizo " .. h.id)
		if h.id == 6603 then n, ico = "Cuerpo a cuerpo", I .. "INV_Sword_04" end
		if h.p then n = n .. " |cff9a9a9a(" .. h.p .. ")|r" end
		return n, ico or I .. "INV_Misc_QuestionMark"
	end
	local k = h.id or clave or 0
	return ns.Ambiente[k] or ns.TipoFallo[k] or (k == 0 and "Desconocido") or tostring(k), I .. "Ability_Creature_Cursed_02"
end

local function Dur(j, dur) return A.db.tiempoActivo and j.act and j.act > 1 and j.act or dur end
M.DurDe = Dur

-- Filas por hechizo de toda la banda
local function PorHechizo(meds, filtro)
	return function(seg)
		local t, out = {}, {}
		for _, j in pairs(seg.j) do
			if not filtro or filtro(j) then
				for _, med in ipairs(meds) do
					for k, h in pairs(j.d[med] or {}) do
						if h.t > 0 then
							local n, ico = M.Hechizo({ id = h.id }, k)
							local r = t[n]
							if not r then
								local _, cr, cg, cb = ns.InfoEscuela(h.e or 1)
								r = { k = n, n = n, ico = ico, v = 0, id = h.id, col = { cr, cg, cb }, de = {} }
								t[n] = r; out[#out + 1] = r
							end
							r.v = r.v + h.t
							r.de[j] = (r.de[j] or 0) + h.t
						end
					end
				end
			end
		end
		return out
	end
end
local function SoyYo(j) return j.g == UnitGUID("player") or j.yo end

local function PorEscuela(seg)
	local t, out = {}, {}
	for _, j in pairs(seg.j) do
		for _, h in pairs(j.d.dano or {}) do
			local n, cr, cg, cb = ns.InfoEscuela(h.e or 1)
			local r = t[n]
			if not r then r = { k = n, n = n, v = 0, col = { cr, cg, cb }, ico = I .. "Spell_Nature_WispSplode", de = {} }; t[n] = r; out[#out + 1] = r end
			r.v = r.v + h.t
			r.de[j] = (r.de[j] or 0) + h.t
		end
	end
	return out
end
local function Mascotas(seg)
	local out = {}
	for _, j in pairs(seg.j) do
		local t = {}
		for _, h in pairs(j.d.dano or {}) do
			if h.p then
				local r = t[h.p]
				if not r then
					r = { k = j.n .. h.p, n = h.p .. " |cff9a9a9a(" .. A.Apodo(j.n) .. ")|r", c = j.c, v = 0, ico = I .. "Ability_Hunter_BeastCall", de = {} }
					t[h.p] = r; out[#out + 1] = r
				end
				r.v = r.v + h.t
				r.de[j] = r.v
			end
		end
	end
	return out
end
local function Amenaza()
	local out = {}
	if A.Datos.prueba then
		for _, j in pairs(A.Datos.prueba.j) do out[#out + 1] = { k = j.n, n = A.Apodo(j.n), c = j.c, v = (j.m.dano or 0) * 0.7 + (j.m.cura or 0) * 0.4, j = j } end
		return out
	end
	local obj = UnitCanAttack("player", "target") and "target" or "targettarget"
	if not UnitExists(obj) or not UnitCanAttack("player", obj) then return out end
	for u, pet in A.Grupo:Unidades() do
		for _, x in ipairs({ u, pet }) do
			if UnitExists(x) then
				local tanque, _, pct, _, val = UnitDetailedThreatSituation(x, obj)
				if val and val > 0 then
					local _, c = UnitClass(u)
					out[#out + 1] = { k = UnitName(x), n = A.Apodo((UnitName(x))) .. (tanque and " |cffffd100(tanque)|r" or ""), c = c, v = val / 100,
						t = ("%s  |cffb0a890%s|r"):format(A.Num(val / 100), A.Pct(pct)) }
				end
			end
		end
	end
	return out
end

-- Media de tiempo activo de las auras de alguien
local function Media(med)
	return function(j, _, dur)
		local s, n = 0, 0
		for _, h in pairs(j.d[med] or {}) do s = s + math.min(h.t / dur, 1); n = n + 1 end
		return n > 0 and s / n * 100 or 0
	end
end
local function Mas(...)
	local l = { ... }
	return function(j) local s = 0; for _, k in ipairs(l) do s = s + (j.m[k] or 0) end return s end
end
local function PorSeg(...)
	local f = Mas(...)
	return function(j, _, dur) return f(j) / Dur(j, dur) end
end

-- ---------------------------------------------------------------- daño
Modo("Daño", "dano", "Daño hecho", "Ability_Warrior_SavageBlow", { tasa = true })
Modo("Daño", "dps", "Daño por segundo", "Ability_Rogue_Sprint", { valor = PorSeg("dano"), det = { "dano" } })
Modo("Daño", "util", "Daño útil", "Ability_Hunter_MasterMarksman", { tasa = true, det = { "dano" }, ayuda = "Sin el daño de más del golpe final." })
Modo("Daño", "porHechizo", "Daño por hechizo", "Spell_Fire_FlameBolt", { grupo = PorHechizo({ "dano" }), tasa = true })
Modo("Daño", "porEscuela", "Daño por escuela", "Spell_Arcane_Blast", { grupo = PorEscuela, tasa = true })
Modo("Daño", "mios", "Mis hechizos", "Spell_Nature_Lightning", { grupo = PorHechizo({ "dano", "cura", "absor" }, SoyYo), tasa = true })
Modo("Daño", "mascotas", "Mascotas", "Ability_Physical_Taunt", { grupo = Mascotas, tasa = true })
Modo("Daño", "danoAbs", "Daño absorbido por el enemigo", "Spell_Shadow_AntiMagicShell", { tasa = true })
Modo("Daño", "sobra", "Daño de más", "Spell_Fire_SelfDestruct")
Modo("Daño", "final", "Golpes finales", "Ability_Rogue_Ambush")
Modo("Daño", "amigo", "Fuego amigo", "INV_Misc_Bomb_08")
Modo("Daño", "pvp", "Jugador contra jugador", "Ability_DualWield", { tasa = true })
-- ---------------------------------------------------------------- defensa
Modo("Defensa", "recibido", "Daño recibido", "Ability_Defend", { tasa = true })
Modo("Defensa", "dtps", "Daño recibido por segundo", "Ability_Warrior_ShieldWall", { valor = function(j, _, d) return (j.m.recibido or 0) / d end, det = { "recibido" } })
Modo("Defensa", "recHechizo", "Daño recibido por hechizo", "Spell_Shadow_DeathCoil", { grupo = PorHechizo({ "recibido" }), tasa = true })
Modo("Defensa", "evitado", "Golpes evitados", "Ability_Parry", { f = "pct", det = { "evitado" }, ayuda = "Esquivas, paradas y fallos sobre todos los golpes que le lanzaron.",
	valor = function(j) local e = j.m.evitado or 0; return e > 0 and e / (e + (j.m.golpes or 0)) * 100 or 0 end })
Modo("Defensa", "mitigado", "Bloqueado y resistido", "Ability_Warrior_DefensiveStance", { valor = Mas("bloqueado", "resistido"), det = { "bloqueado", "resistido" } })
Modo("Defensa", "absorRec", "Absorciones recibidas", "Spell_Holy_SealOfSacrifice", { tasa = true })
Modo("Defensa", "absorSin", "Absorbido sin escudo conocido", "INV_Misc_QuestionMark", { ayuda = "Talentos pasivos como Defensor candente: no es mérito de ningún sanador." })
Modo("Defensa", "defensiva", "Defensivas usadas", "Spell_Holy_ArdentDefender")
Modo("Defensa", "muertes", "Muertes", "Ability_Creature_Cursed_02")
Modo("Defensa", "fallos", "Errores en jefes", "Spell_Shadow_MindSteal", { ayuda = "Golpes evitables de Corona de Hielo, Cruzado y Halion." })
-- ---------------------------------------------------------------- sanación
Modo("Sanación", "curacion", "Sanación y absorciones", "Spell_Holy_FlashHeal", { med = "cura", extra = "absor", tasa = true,
	ayuda = "Cura efectiva más lo que pararon sus escudos. La parte clara de la barra son las absorciones." })
Modo("Sanación", "hps", "Sanación por segundo", "Spell_Holy_Renew", { valor = PorSeg("cura", "absor"), det = { "cura", "absor" } })
Modo("Sanación", "absor", "Absorciones", "Spell_Holy_PowerWordShield", { tasa = true })
Modo("Sanación", "escudos", "Eficacia de escudos", "Spell_Holy_BorrowedTime", { f = "pct", det = { "absor", "escPerdido" },
	ayuda = "De todo lo que podían parar sus escudos, cuánto se aprovechó. El resto caducó o se pisó con otro.",
	valor = function(j) local a = j.m.absor or 0; return a > 0 and a / (a + (j.m.escPerdido or 0)) * 100 or 0 end,
	texto = function(j, v) return ("%s  |cffb0a890%s · %d escudos|r"):format(A.Pct(v), A.Num(j.m.absor), j.m.escudos or 0) end })
Modo("Sanación", "cura", "Solo sanación", "Spell_Holy_Heal02", { tasa = true })
Modo("Sanación", "exceso", "Sanación sobrante", "Spell_Holy_GreaterHeal", { texto = function(j, v)
	local t = v + (j.m.cura or 0)
	return ("%s  |cffb0a890%s|r"):format(A.Num(v), A.Pct(t > 0 and v / t * 100 or 0))
end })
Modo("Sanación", "curaTotal", "Sanación bruta", "Spell_Holy_PrayerOfHealing02", { med = "cura", extra = "exceso", tasa = true, ayuda = "Cura efectiva más la sobrante." })
Modo("Sanación", "curaHechizo", "Sanación por hechizo", "Spell_Nature_HealingTouch", { grupo = PorHechizo({ "cura", "absor" }), tasa = true })
Modo("Sanación", "curaRec", "Sanación recibida", "Spell_Holy_LayOnHands", { extra = "absorRec", tasa = true })
-- ---------------------------------------------------------------- utilidad
Modo("Utilidad", "interr", "Interrupciones", "Ability_Kick")
Modo("Utilidad", "disip", "Disipaciones", "Spell_Holy_DispelMagic")
Modo("Utilidad", "resu", "Resurrecciones", "Spell_Holy_Resurrection")
Modo("Utilidad", "lanz", "Hechizos lanzados", "Spell_Arcane_ArcanePotency")
Modo("Utilidad", "actividad", "Actividad", "INV_Misc_PocketWatch_01", { f = "pct", det = { "lanz" }, valor = function(j, _, d) return math.min((j.act or 0) / d * 100, 100) end })
Modo("Utilidad", "amenaza", "Amenaza del objetivo", "Ability_Warrior_BattleShout", { grupo = Amenaza, vivo = true })
Modo("Utilidad", "pocion", "Pociones", "INV_Potion_54")
Modo("Utilidad", "piedra", "Piedras de salud", "INV_Stone_04")
Modo("Utilidad", "recMana", "Maná recuperado", "Spell_Magic_ManaGain", { tasa = true })
Modo("Utilidad", "recIra", "Ira generada", "Ability_Warrior_BloodFrenzy")
Modo("Utilidad", "recEnergia", "Energía generada", "Spell_Shadow_ShadowWordDominate")
Modo("Utilidad", "recRunico", "Poder rúnico generado", "Spell_Shadow_RaiseDead")
Modo("Utilidad", "hender", "Hender armadura", "Ability_Warrior_Sunder")
-- ---------------------------------------------------------------- control y auras
Modo("Control y auras", "control", "Control hecho", "Spell_Nature_Polymorph")
Modo("Control y auras", "controlRec", "Control recibido", "Spell_Frost_Stun")
Modo("Control y auras", "roto", "Controles rotos", "Ability_Vanish")
Modo("Control y auras", "benef", "Beneficios activos", "Spell_Holy_WordFortitude", { f = "pct", aura = true, valor = Media("benef"), det = { "benef" }, ayuda = "Tiempo medio con cada beneficio puesto." })
Modo("Control y auras", "perj", "Perjuicios puestos", "Spell_Shadow_CurseOfTounges", { f = "pct", aura = true, valor = Media("perj"), det = { "perj" }, ayuda = "Tiempo medio que mantuvo sus perjuicios en los enemigos." })
Modo("Control y auras", "perjRec", "Perjuicios sufridos", "Ability_Creature_Disease_02", { f = "pct", aura = true, valor = Media("perjRec"), det = { "perjRec" } })
Modo("Control y auras", "errados", "Golpes fallados", "Ability_Hunter_SniperShot")
Modo("Control y auras", "parada", "Paradas provocadas al jefe", "Ability_Warrior_Challange", { ayuda = "Cada parada acelera el siguiente golpe del jefe: pegad por detrás." })
-- ---------------------------------------------------------------- enemigos
Modo("Enemigos", "eRecibido", "Daño recibido por enemigos", "Ability_Hunter_SniperShot", { med = "recibido", enem = true, tasa = true })
Modo("Enemigos", "eDano", "Daño hecho por enemigos", "INV_Misc_Head_Dragon_01", { med = "dano", enem = true, tasa = true })
Modo("Enemigos", "eCura", "Sanación de enemigos", "Spell_Shadow_LifeDrain", { med = "cura", enem = true, tasa = true })
Modo("Enemigos", "eBenef", "Beneficios de enemigos", "Spell_Holy_PowerInfusion", { enem = true, f = "pct", aura = true, valor = Media("benef"), det = { "benef" } })
Modo("Enemigos", "ePerj", "Perjuicios en enemigos", "Spell_Shadow_CurseOfSargeras", { enem = true, f = "pct", aura = true, valor = Media("perj"), det = { "perj" } })

--- Modos creados por el jugador: una medida más (o menos) otra
M.medidas = { { "dano", "Daño" }, { "util", "Daño útil" }, { "cura", "Sanación" }, { "absor", "Absorciones" }, { "exceso", "Sanación sobrante" },
	{ "recibido", "Daño recibido" }, { "amigo", "Fuego amigo" }, { "interr", "Interrupciones" }, { "disip", "Disipaciones" }, { "muertes", "Muertes" },
	{ "fallos", "Errores" }, { "pvp", "Daño JcJ" }, { "lanz", "Lanzamientos" }, { "recMana", "Maná recuperado" } }
function M:Propios()
	for i = #self.lista, 1, -1 do if self.lista[i].propio then self.por[self.lista[i].id] = nil; table.remove(self.lista, i) end end
	for i, p in ipairs(A.db.propios) do
		Modo("Mis modos", "propio" .. i, p.n, "INV_Misc_Note_01", { propio = i, tasa = true, det = { p.a, p.b },
			valor = function(j) return math.max((j.m[p.a] or 0) + (p.resta and -1 or 1) * (j.m[p.b] or 0), 0) end })
	end
end
function M:De(id) return self.por[id] or self.por.dano end

-- ---------------------------------------------------------------- filas
local function Ordenar(a, b) if a.v ~= b.v then return a.v > b.v end return tostring(a.n) < tostring(b.n) end

--- Filas de un modo, ordenadas. Devuelve filas, suma y máximo
function M:Filas(modo, seg)
	local out = {}
	if not seg and not modo.vivo then return out, 0, 1 end
	local dur = A.Datos:Duracion(seg)
	if modo.aura then A.Auras:Volcar() end
	if modo.grupo then out = modo.grupo(seg, dur)
	else
		for k, j in pairs(modo.enem and seg.e or seg.j) do
			local v, x
			if modo.valor then v = modo.valor(j, seg, dur)
			else
				v = j.m[modo.med] or 0
				x = modo.extra and j.m[modo.extra]
				if x then v = v + x end
			end
			if v > 0 then
				out[#out + 1] = { k = k, n = A.Apodo(j.n), c = j.c, v = v, x = x, j = j, t = modo.texto and modo.texto(j, v),
					ico = modo.enem and I .. "INV_Misc_Head_Dragon_01" or nil }
			end
		end
	end
	table.sort(out, Ordenar)
	local suma = 0
	for _, r in ipairs(out) do suma = suma + r.v end
	return out, suma, modo.f == "pct" and 100 or (out[1] and out[1].v or 1)
end

--- Desglose de un jugador por hechizo
function M:Detalle(modo, seg, j, meds)
	local out, dur = {}, A.Datos:Duracion(seg)
	for _, med in ipairs(meds or modo.det or {}) do
		for k, h in pairs(j.d[med] or {}) do
			if h.t > 0 then
				local n, ico = self.Hechizo(h, k)
				local _, cr, cg, cb = ns.InfoEscuela(h.e or 1)
				if med == "escPerdido" then n = n .. " |cffd06050(perdido)|r" end
				local r = { k = med .. k, n = n, ico = ico, v = h.t, h = h, med = med, id = h.id, col = { cr, cg, cb } }
				if med == "absor" or med == "absorRec" then r.col = { 1, 0.86, 0.45 }; r.abs = true end
				if modo and modo.aura then r.v = math.min(h.t / dur, 1) * 100; r.t = ("%s  |cffb0a890%dx|r"):format(A.Pct(r.v), h.n) end
				out[#out + 1] = r
			end
		end
	end
	table.sort(out, Ordenar)
	local suma = 0
	for _, r in ipairs(out) do suma = suma + r.v end
	return out, suma, modo and modo.aura and 100 or (out[1] and out[1].v or 1)
end

--- Reparto por objetivo u origen
function M:Objetivos(modo, seg, j, meds)
	local t, out = {}, {}
	for _, med in ipairs(meds or modo.det or {}) do
		for n, v in pairs(j.o[med] or {}) do t[n] = (t[n] or 0) + v end
	end
	for n, v in pairs(t) do
		local c
		for _, q in pairs(seg.j) do if q.n == n then c = q.c break end end
		out[#out + 1] = { k = n, n = type(n) == "number" and (GetSpellInfo(n)) or A.Apodo(n), c = c, v = v, ico = not c and I .. "INV_Misc_Head_Dragon_01" or nil }
	end
	table.sort(out, Ordenar)
	local suma = 0
	for _, r in ipairs(out) do suma = suma + r.v end
	return out, suma, out[1] and out[1].v or 1
end

--- Quién hizo una fila de grupo
function M:Quienes(fila)
	local out, suma = {}, 0
	for j, v in pairs(fila.de or {}) do out[#out + 1] = { k = j.g or j.n, n = A.Apodo(j.n), c = j.c, v = v, j = j }; suma = suma + v end
	table.sort(out, Ordenar)
	return out, suma, out[1] and out[1].v or 1
end

function M.Valor(modo, v) return modo.f == "pct" and A.Pct(v) or A.Num(v) end
