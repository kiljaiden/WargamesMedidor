--[[ Wargames Medidor - Core.lua (WoW 3.3.5a)
     Base de datos, ajustes por defecto, eventos, temporizadores, formato de números y órdenes.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local ADDON, ns = ...
local A = {}
ns.A = A
_G.WargamesMedidor = A

A.ADDON = ADDON
A.VERSION = GetAddOnMetadata(ADDON, "Version") or "1.0.0"
A.NOMBRE = "Wargames Medidor"
A.DEDICATORIA = "Creado por Don Arequipa - Líder de la Comunidad Wargames"
A.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

-- Aspecto de una ventana nueva
A.VENTANA = {
	modo = "dano", segmento = "actual", ancho = 290, alto = 214, pos = { "CENTER", "CENTER", 420, -120 },
	altoBarra = 21, sep = 2, estilo = "termometro", escala = 1, alfa = 0.9, fijada = false, pie = true, oculta = false,
	marco = true,   -- false: sin fondo ni cabecera hasta pasar el ratón
}

A.DEFAULTS = {
	skin = "forja", textura = "seda", fuente = "Fonts\\FRIZQT__.TTF", tamTexto = 11,
	iconos = true, puesto = true, colorClase = true, animar = true, propiaVisible = true,
	colPorSegundo = true, colPorcentaje = true, tiempoActivo = false, sumarAbsorbido = false, intervalo = 0.3,
	ocultar = "nunca",            -- nunca | combate (esconder en combate) | fuera (esconder fuera de combate) | solo
	autoModo = false,             -- sanador: sanación; los demás: daño
	volverActual = true,          -- al empezar un combate, todas las ventanas pasan al actual
	unico = true,                 -- medidor único: oculta los demás medidores de daño (Motor/Exclusivo.lua)
	minimo = 6, guardar = 15, soloJefes = false, reiniciar = "preguntar",
	informe = true, informeSegundos = 25, avisoPull = false,
	anuncio = { canal = "RAID", lineas = 10, susurro = "" },
	favoritos = { dano = true, curacion = true, recibido = true, muertes = true, interr = true, escudos = true },
	propios = {},                 -- modos creados por el jugador
	apodos = {},                  -- [nombre] = apodo
	records = {},                 -- [personaje][jefe] = { dps, hps, fecha }
	ensayo = {},                  -- [personaje][segundos] = dps
	minimapa = { angulo = 135, oculto = false },
	ventanas = {},
}

-- ---------------------------------------------------------------- utilidades
function A:Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cffd4a017Wargames Medidor|r: " .. tostring(msg)) end
function A.Trim(s) return ((s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function A.Copiar(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = A.Copiar(v) end
	return c
end
function A.Rellenar(t, def)
	for k, v in pairs(def) do
		if t[k] == nil then t[k] = A.Copiar(v)
		elseif type(v) == "table" and type(t[k]) == "table" and next(v) and not v[1] then A.Rellenar(t[k], v) end
	end
	return t
end

local pend = {}
local reloj = CreateFrame("Frame")
reloj:SetScript("OnUpdate", function()
	if #pend == 0 then return end
	local now = GetTime()
	for i = #pend, 1, -1 do
		local t = pend[i]
		if t and now >= t.at then table.remove(pend, i); t.fn() end
	end
end)
function A:Despues(seg, fn) pend[#pend + 1] = { at = GetTime() + seg, fn = fn } end

-- Números al estilo español: 1,23 M · 45,2 k · 812
function A.Num(n)
	n = n or 0
	local s
	if n >= 1e6 then s = ("%.2f M"):format(n / 1e6)
	elseif n >= 1e4 then s = ("%.1f k"):format(n / 1e3)
	elseif n >= 1e3 then s = ("%.2f k"):format(n / 1e3)
	else return ("%d"):format(n + 0.5) end
	return (s:gsub("%.", ","))
end
function A.Pct(n) return (("%.1f%%"):format(n or 0):gsub("%.", ",")) end
function A.Tiempo(s)
	s = math.floor((s or 0) + 0.5)
	if s >= 3600 then return ("%d:%02d:%02d"):format(math.floor(s / 3600), math.floor(s / 60) % 60, s % 60) end
	return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

function A.Color(clase)
	local c = clase and RAID_CLASS_COLORS[clase]
	if c then return c.r, c.g, c.b end
	return 0.62, 0.58, 0.50
end
function A.Hex(r, g, b) return ("|cff%02x%02x%02x"):format(r * 255, g * 255, b * 255) end
function A.Apodo(n) return n and (A.db.apodos[n] or n) or "?" end
function A.PJ() return UnitName("player") .. " - " .. GetRealmName() end

function A.Colocar(f, p) f:ClearAllPoints(); f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) end
function A.GuardarPunto(f, p)
	local a, _, b, x, y = f:GetPoint()
	p[1], p[2], p[3], p[4] = a, b, math.floor(x + 0.5), math.floor(y + 0.5)
end

-- ---------------------------------------------------------------- eventos del juego y avisos internos
local oyentes = {}
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, e, ...) for _, fn in ipairs(oyentes[e]) do fn(...) end end)
function A:On(e, fn)
	if not oyentes[e] then oyentes[e] = {}; ev:RegisterEvent(e) end
	table.insert(oyentes[e], fn)
end
local internos = {}
function A:Escuchar(e, fn) internos[e] = internos[e] or {}; table.insert(internos[e], fn) end
function A:Avisar(e, ...) for _, fn in ipairs(internos[e] or {}) do fn(...) end end

A:On("ADDON_LOADED", function(n)
	if n ~= ADDON then return end
	WargamesMedidorDB = WargamesMedidorDB or {}
	WargamesMedidorPJ = WargamesMedidorPJ or {}
	A.db = A.Rellenar(WargamesMedidorDB, A.DEFAULTS)
	if #A.db.ventanas == 0 then A.db.ventanas[1] = A.Copiar(A.VENTANA) end
	for _, v in ipairs(A.db.ventanas) do A.Rellenar(v, A.VENTANA) end
	-- perfiles: todo el aspecto y los ajustes; nunca récords, ensayos, apodos ni a quién susurras
	ns.Perfiles:Init({ addon = ADDON, db = A.db, serie = A.DEFAULTS,
		fuera = { records = true, ensayo = true, apodos = true, anuncio = true, minimapa = true, propios = true },
		extra = function(k, v, Limpiar)
			if k ~= "ventanas" or type(v) ~= "table" then return end
			local l = {}
			for i = 1, 8 do if type(v[i]) == "table" then l[#l + 1] = Limpiar(v[i], A.VENTANA) end end
			return l
		end,
		aplicar = function()
			local l = A.db.ventanas
			if #l == 0 then l[1] = A.Copiar(A.VENTANA) end
			for _, v in ipairs(l) do A.Rellenar(v, A.VENTANA) end
			A.db.antes = nil
			if not A.listo then return end
			A.Medidor:Cambiar(l)
			if A.Exclusivo and A.Exclusivo.Cambiar then A.Exclusivo:Cambiar() end
			if A.Opciones.f and A.Opciones.f:IsShown() then A.Opciones.v = 1; A.Opciones:Pintar() end
		end })
	A.Perfiles = ns.Perfiles
	A.Datos:Cargar()
end)

A:On("PLAYER_LOGIN", function()
	A.Grupo:Actualizar()
	A.Modos:Propios()
	A.Medidor:Iniciar()
	A.Minimapa:Crear()
	A.listo = true
	A:Avisar("LISTO")
end)

-- ---------------------------------------------------------------- órdenes
local AYUDA = {
	"/wmed: muestra u oculta las ventanas", "/wmed opciones: ajustes", "/wmed prueba: datos de muestra para ver el diseño",
	"/wmed nueva: otra ventana", "/wmed reiniciar: borra los datos", "/wmed informe: medallas del último combate",
	"/wmed anunciar: manda la lista al chat", "/wmed ensayo 60: mide tu daño 60 segundos en el muñeco y guarda tu récord",
	"/wmed perfil Nombre: cambia de perfil (sin nombre, enseña los que tienes)", "/wmed apodo Nombre Apodo: cambia cómo ves a alguien (sin apodo, lo quita)", "/wmed fijar: bloquea o libera las ventanas",
}
SLASH_WARGAMESMEDIDOR1 = "/wmed"
SLASH_WARGAMESMEDIDOR2 = "/medidor"
SlashCmdList["WARGAMESMEDIDOR"] = function(msg)
	msg = A.Trim(msg)
	local o, resto = msg:match("^(%S*)%s*(.*)$")
	o = o:lower()
	if o == "" then A.Medidor:Alternar()
	elseif o == "opciones" or o == "ajustes" or o == "config" then A.Opciones:Abrir()
	elseif o == "prueba" then A.Prueba:Alternar()
	elseif o == "nueva" then A.Medidor:Nueva()
	elseif o == "reiniciar" or o == "reset" then A.Datos:Reiniciar(); A:Print("datos borrados.")
	elseif o == "informe" then A.Informe:Abrir()
	elseif o == "anunciar" then A.Anuncio:Abrir(A.Medidor.lista[1])
	elseif o == "ensayo" then A.Combate:Ensayo(tonumber(resto) or 60)
	elseif o == "fijar" then
		local f = not A.db.ventanas[1].fijada
		for _, v in ipairs(A.db.ventanas) do v.fijada = f end
		A.Medidor:Aplicar(); A:Print(f and "ventanas fijadas." or "ventanas libres.")
	elseif o == "perfil" then
		if resto == "" then A:Print("perfil «" .. A.Perfiles:Actual() .. "». Tienes: " .. table.concat(A.Perfiles:Lista(), ", ") .. ".")
		else local ok, e = A.Perfiles:Usar(resto); A:Print(ok and ("perfil «" .. resto .. "» puesto.") or (e .. ".")) end
	elseif o == "apodo" then
		local n, ap = resto:match("^(%S+)%s*(.*)$")
		if not n then A:Print("escribe /wmed apodo Nombre Apodo") return end
		A.db.apodos[n] = ap ~= "" and ap or nil
		A:Print(ap ~= "" and (n .. " se verá como " .. ap .. ".") or ("apodo de " .. n .. " quitado."))
		A.Medidor:Refrescar()
	else for _, l in ipairs(AYUDA) do A:Print(l) end end
end
