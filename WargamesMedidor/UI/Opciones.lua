--[[ Wargames Medidor - UI/Opciones.lua: el centro de mando.
     Carril de secciones a la izquierda, ventanas arriba, vista previa en vivo a la derecha. Todo tiene efecto inmediato.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local O = { v = 1, tab = "Rápido" }
A.Opciones = O

local SECC = { { "Rápido", "v_rayo" }, { "Vistas", "v_vistas" }, { "Datos", "v_ojo" }, { "Combate", "v_espadas" }, { "Mis modos", "v_mezcla" }, { "Récords", "g_corona" }, { "Perfiles", "g_ficha" } }
local CON_VISTA = { ["Rápido"] = true, Vistas = true, Datos = true }   -- secciones con vista previa al lado
local X0, AN, AL = 92, 872, 572

-- ---------------------------------------------------------------- controles. t es una tabla o una función que la devuelve
local leer = {}
local function Tb(t) if type(t) == "function" then return t() end return t end
local function Leer(p, fn) leer[#leer + 1] = { p, fn } end

local function Titulo(p, x, y, t) local f = T:Texto(p, 13, "acento"); f:SetPoint("TOPLEFT", x, y); f:SetText(t) return f end
local function Nota(p, x, y, w, t)
	local f = T:Texto(p, 10, "tenue"); f:SetPoint("TOPLEFT", x, y); f:SetWidth(w); f:SetJustifyV("TOP"); f:SetText(t) return f
end
-- Interruptor deslizante
local function Casilla(p, x, y, texto, t, k, fn, ayuda, w)
	local b = CreateFrame("Button", nil, p); b:SetWidth(w or 230); b:SetHeight(20); b:SetPoint("TOPLEFT", x, y)
	local c = CreateFrame("Frame", nil, b); c:SetWidth(30); c:SetHeight(14); c:SetPoint("LEFT"); T:Panel(c, "panel")
	local luz = T:Textura(c, "ARTWORK", nil, "acento", 0.45); luz:SetPoint("TOPLEFT", 1, -1); luz:SetPoint("BOTTOMRIGHT", -1, 1)
	local m = T:Textura(c, "OVERLAY", "disco", "texto"); m:SetWidth(12); m:SetHeight(12)
	local s = T:Texto(b, 11, "texto"); s:SetPoint("LEFT", 37, 0); s:SetPoint("RIGHT"); s:SetHeight(14); s:SetText(texto)
	local function Ver()
		m:ClearAllPoints()
		if Tb(t)[k] then luz:Show(); m:SetPoint("RIGHT", -1, 0); m:SetAlpha(1) else luz:Hide(); m:SetPoint("LEFT", 1, 0); m:SetAlpha(0.5) end
	end
	b:SetScript("OnClick", function() PlaySound("igMainMenuOptionCheckBoxOn"); Tb(t)[k] = not Tb(t)[k]; Ver(); if fn then fn() end end)
	if ayuda then T:Ayuda(b, texto, ayuda) end
	Leer(p, Ver)
end
local function Desliza(p, x, y, texto, t, k, mi, ma, paso, fn, fmt, w)
	w = w or 230
	local n = T:Texto(p, 11, "texto"); n:SetPoint("TOPLEFT", x, y); n:SetText(texto)
	local v = T:Texto(p, 11, "acento", "RIGHT"); v:SetPoint("TOPRIGHT", p, "TOPLEFT", x + w, y)
	local s = CreateFrame("Slider", nil, p); s:SetOrientation("HORIZONTAL"); s:SetWidth(w); s:SetHeight(14); s:SetPoint("TOPLEFT", x, y - 15)
	local r = T:Textura(s, "BACKGROUND", nil, "borde", 0.7); r:SetHeight(4); r:SetPoint("LEFT"); r:SetPoint("RIGHT")
	local lleno = T:Textura(s, "BORDER", nil, "acento", 0.8); lleno:SetHeight(4); lleno:SetPoint("LEFT")
	s:SetThumbTexture(A.MEDIA .. "disco")
	local th = s:GetThumbTexture(); th:SetWidth(13); th:SetHeight(13)
	T:Vestir(function() th:SetVertexColor(T:C("acento")) end)
	s:SetMinMaxValues(mi, ma); s:SetValueStep(paso)
	local leyendo
	local function Ver(q)
		local tx = fmt and fmt(q) or tostring(q)
		v:SetText((tx:gsub("%.", ",")))
		lleno:SetWidth(math.max((q - mi) / (ma - mi) * w, 0.1))
	end
	s:SetScript("OnValueChanged", function(_, q)
		q = math.floor(q / paso + 0.5) * paso
		q = math.floor(q * 100 + 0.5) / 100
		Ver(q)
		if leyendo or Tb(t)[k] == q then return end
		Tb(t)[k] = q
		if fn then fn() end
	end)
	s:EnableMouseWheel(true)
	s:SetScript("OnMouseWheel", function(_, d) s:SetValue(s:GetValue() + d * paso) end)
	Leer(p, function() leyendo = true; s:SetValue(Tb(t)[k]); leyendo = nil; Ver(Tb(t)[k]) end)
end
local function Elige(p, x, y, texto, t, k, lista, fn, w)
	w = w or 230
	local n = T:Texto(p, 11, "texto"); n:SetPoint("TOPLEFT", x, y); n:SetText(texto)
	local b, Ver
	local function L() return type(lista) == "function" and lista() or lista end
	b = T:Boton(p, "", w, 24, function()
		local it = {}
		for _, o in ipairs(L()) do it[#it + 1] = { n = o[2], ico = o[3], marca = Tb(t)[k] == o[1], fn = function() Tb(t)[k] = o[1]; Ver(); if fn then fn() end end } end
		T:Menu(b, it, w)
	end)
	b:SetPoint("TOPLEFT", x, y - 16)
	Ver = function()
		local z = tostring(Tb(t)[k])
		for _, o in ipairs(L()) do if o[1] == Tb(t)[k] then z = o[2] end end
		b:Poner(z)
	end
	Leer(p, Ver)
end
-- Tarjeta con dibujo
local function Tarjeta(p, x, y, w, h, ico, tit, fn)
	local b = T:Boton(p, tit, w, h, fn)
	b:SetPoint("TOPLEFT", x, y)
	b.ico = T:Textura(b, "OVERLAY", ico, "acento")
	return b
end

local function Todo() A.Medidor:Aplicar(); O:Previa() end
local function Pinta() A.Medidor:Refrescar(); O:Previa() end
local function DB() return A.db end
local function V() return A.db.ventanas[O.v] or A.db.ventanas[1] end
local function Cien(x) return ("%d%%"):format(x * 100 + 0.5) end
local C1, C2 = 4, 250

-- ---------------------------------------------------------------- configuraciones de un clic
local function Ven(modo, estilo, ancho, alto, x, y, mas)
	local v = A.Copiar(A.VENTANA)
	v.modo, v.estilo, v.ancho, v.alto, v.pos = modo, estilo, ancho, alto, { "BOTTOMRIGHT", "BOTTOMRIGHT", x, y }
	for k, q in pairs(mas or {}) do v[k] = q end
	return v
end
local SIN = { marco = false, pie = false }
local LISTAS = {
	{ "Daño", "v_termometro", "Termómetros de daño, del más frío al que hierve.", function() return { Ven("dano", "termometro", 330, 220, -20, 130) } end },
	{ "Sanador", "v_orbes", "Orbes con cura y absorciones, y debajo cuánto aprovechas tus escudos.", function()
		return { Ven("curacion", "orbes", 330, 220, -20, 240), Ven("escudos", "flotante", 330, 100, -20, 130, { pie = false }) } end },
	{ "Tanque", "v_velocimetro", "Tu amenaza en velocímetro y el daño que encajáis.", function()
		return { Ven("amenaza", "velocimetro", 210, 220, -20, 130, SIN), Ven("recibido", "barras", 280, 220, -234, 130) } end },
	{ "Líder de banda", "v_carrera", "Carrera de daño, orbes de sanación y quién ha muerto.", function()
		return { Ven("dano", "carrera", 330, 250, -20, 130), Ven("curacion", "orbes", 280, 250, -354, 130), Ven("muertes", "lista", 330, 100, -20, 384, { pie = false }) } end },
	{ "Competitivo", "v_podio", "El podio de la banda y tu aguja al lado.", function()
		return { Ven("dano", "podio", 330, 240, -20, 130), Ven("dano", "velocimetro", 210, 220, -354, 130, SIN) } end },
	{ "Limpio", "v_cifras", "Tu número en el aire y una lista flotante. Sin fondos.", function()
		return { Ven("dano", "cifras", 260, 90, -20, 340, SIN), Ven("dano", "flotante", 260, 200, -20, 130, SIN) } end },
}

local P = {}
P["Rápido"] = function(p)
	Titulo(p, C1, 0, "Elige cómo juegas")
	for i, l in ipairs(LISTAS) do
		local b = Tarjeta(p, C1 + ((i - 1) % 2) * 242, -22 - math.floor((i - 1) / 2) * 72, 236, 66, l[2], l[1], function()
			A.db.antes = A.Copiar(A.db.ventanas)
			A.Medidor:Cambiar(l[4]())
			O.v = 1; O:Pintar()
		end)
		b.ico:SetWidth(40); b.ico:SetHeight(40); b.ico:SetPoint("LEFT", 8, 0)
		b.fs:ClearAllPoints(); b.fs:SetPoint("TOPLEFT", 56, -8); b.fs:SetPoint("RIGHT", -6, 0); b.fs:SetJustifyH("LEFT"); b.fs:SetHeight(14)
		local d = T:Texto(b, 10, "tenue"); d:SetPoint("TOPLEFT", 56, -24); d:SetPoint("BOTTOMRIGHT", -6, 4); d:SetJustifyV("TOP"); d:SetText(l[3])
	end
	local des = T:Boton(p, "Volver a como estaba", 160, 22, function()
		if not A.db.antes then return end
		local x = A.db.antes; A.db.antes = A.Copiar(A.db.ventanas)
		A.Medidor:Cambiar(x); O.v = 1; O:Pintar()
	end)
	des:SetPoint("TOPLEFT", C1 + 318, 4)
	Leer(p, function() if A.db.antes then des:Show() else des:Hide() end end)

	Titulo(p, C1, -246, "Piel")
	p.s = {}
	for i, k in ipairs(T.ordenPieles) do
		local piel = T.pieles[k]
		local b = T:Boton(p, piel.n, 92, 48, function() A.db.skin = k; Todo(); O:Pintar() end)
		b:SetPoint("TOPLEFT", C1 + (i - 1) * 96.5, -266)
		b.fs:ClearAllPoints(); b.fs:SetPoint("BOTTOMLEFT", 2, 6); b.fs:SetPoint("BOTTOMRIGHT", -2, 6); b.fs:SetHeight(13)
		for q, c in ipairs({ piel.fondo, piel.panel, piel.borde, piel.acento or { A.Color(select(2, UnitClass("player"))) } }) do
			local t = b:CreateTexture(nil, "OVERLAY"); t:SetTexture(T.BLANCO); t:SetWidth(19); t:SetHeight(14); t:SetPoint("TOPLEFT", 8 + (q - 1) * 19, -7)
			t:SetVertexColor(c[1], c[2], c[3])
		end
		p.s[k] = b
	end
	Leer(p, function() for k, b in pairs(p.s) do b:Marcar(A.db.skin == k) end end)

	Titulo(p, C1, -330, "La ventana elegida")
	local con, sin
	con = T:Boton(p, "Con fondo", 113, 30, function() V().marco = true; Todo(); O:Pintar() end); con:SetPoint("TOPLEFT", C1, -350)
	sin = T:Boton(p, "Sin fondo", 113, 30, function() V().marco = false; Todo(); O:Pintar() end); sin:SetPoint("TOPLEFT", C1 + 117, -350)
	T:Ayuda(sin, "Sin fondo", "Solo flotan los datos. La cabecera y los botones aparecen al pasar el ratón.")
	Leer(p, function() con:Marcar(V().marco); sin:Marcar(not V().marco) end)
	Desliza(p, C1, -392, "Tamaño", V, "escala", 0.6, 1.8, 0.05, Todo, Cien)
	Desliza(p, C2, -346, "Opacidad del fondo", V, "alfa", 0, 1, 0.05, Todo, Cien)
	Desliza(p, C2, -392, "Tamaño de la letra", DB, "tamTexto", 8, 16, 1, Todo)
	Nota(p, C1, -436, 480, "Arrastra las ventanas por la cabecera: se pegan entre ellas. El tamaño también se cambia desde su esquina inferior derecha.")
end

function P.Vistas(p)
	Titulo(p, C1, 0, "Galería")
	p.c = {}
	for i, e in ipairs(A.Estilos.lista) do
		local b = Tarjeta(p, C1 + ((i - 1) % 4) * 120.5, -22 - math.floor((i - 1) / 4) * 74, 115, 68, (e.ico:gsub("^.*\\", "")), e.n, function() V().estilo = e.id; Todo(); O:Pintar() end)
		b.ico:SetWidth(36); b.ico:SetHeight(36); b.ico:SetPoint("TOP", 0, -7)
		b.fs:ClearAllPoints(); b.fs:SetPoint("BOTTOMLEFT", 2, 7); b.fs:SetPoint("BOTTOMRIGHT", -2, 7); b.fs:SetHeight(14)
		b:HookScript("OnEnter", function() O.mira = e.id; O:Previa() end)
		b:HookScript("OnLeave", function() O.mira = nil; O:Previa() end)
		p.c[e.id] = b
	end
	Leer(p, function() for id, b in pairs(p.c) do b:Marcar(V().estilo == id) end end)
	Titulo(p, C1, -250, "Medidas")
	Desliza(p, C1, -274, "Ancho", V, "ancho", 170, 700, 1, Todo)
	Desliza(p, C2, -274, "Alto", V, "alto", 60, 900, 1, Todo)
	Desliza(p, C1, -314, "Alto de cada fila", V, "altoBarra", 12, 40, 1, Todo)
	Desliza(p, C2, -314, "Separación entre filas", V, "sep", 0, 12, 1, Todo)
	Casilla(p, C1, -360, "Fondo y cabecera", V, "marco", function() Todo(); O:Pintar() end)
	Casilla(p, C2, -360, "Pie con el pulso de la banda", V, "pie", Todo)
	Casilla(p, C1, -384, "Fijar posición y tamaño", V, "fijada", Todo)
	Casilla(p, C2, -384, "Esconder esta ventana", V, "oculta", Todo)
	Nota(p, C1, -414, 480, "Pasa el ratón por una tarjeta para verla a la derecha antes de elegirla. La altura de fila vale para carrera, flotante, barras y lista.")
end

function P.Datos(p)
	Titulo(p, C1, 0, "Qué se ve")
	local y = -24
	for i, c in ipairs({
		{ "Mi fila siempre a la vista", "propiaVisible", "Si no cabes, ocupas el último hueco." }, { "Movimiento suave", "animar" },
		{ "Color de la clase", "colorClase" }, { "Número de puesto", "puesto" }, { "Iconos en las barras", "iconos" },
		{ "Valor por segundo en las barras", "colPorSegundo" }, { "Porcentaje en las barras", "colPorcentaje" },
	}) do
		Casilla(p, (i % 2 == 1) and C1 or C2, y, c[1], DB, c[2], Pinta, c[3])
		if i % 2 == 0 then y = y - 26 end
	end
	Casilla(p, C2, y, "Ocultar el botón del minimapa", function() return A.db.minimapa end, "oculto", function() A.Minimapa:Actualizar() end)
	Titulo(p, C1, -142, "Barras y letra")
	Elige(p, C1, -166, "Textura de las barras", DB, "textura", function() return T:Medios("statusbar") end, Todo)
	Elige(p, C2, -166, "Letra", DB, "fuente", function() return T:Medios("font") end, Todo)
	Titulo(p, C1, -226, "Cómo se cuenta")
	Casilla(p, C1, -250, "Por segundo sobre tiempo activo", DB, "tiempoActivo", Pinta, "Apagado, se divide por la duración del combate, que es lo habitual para comparar.")
	Casilla(p, C2, -250, "Sumar lo que absorbe el enemigo", DB, "sumarAbsorbido")
	Desliza(p, C1, -284, "Actualizar cada", DB, "intervalo", 0.1, 2, 0.1, nil, function(x) return ("%.1f s"):format(x) end)
	Nota(p, C1, -336, 480, "Absorciones: el juego no dice de quién es cada escudo. El medidor sigue todos los escudos de la banda y reparte cada golpe entre ellos. Si alguien lleva varios a la vez, el reparto es una estimación. En todas las vistas, lo dorado son absorciones.")
end

function P.Combate(p)
	Titulo(p, C1, 0, "Combates")
	Casilla(p, C1, -24, "Guardar solo los que tienen jefe", DB, "soloJefes", nil, nil, 320)
	Desliza(p, C1, -56, "Ignorar los de menos de", DB, "minimo", 1, 60, 1, nil, function(x) return x .. " s" end, 330)
	Desliza(p, C1, -98, "Cuántos se guardan", DB, "guardar", 3, 40, 1, nil, nil, 330)
	Elige(p, C1, -142, "Al entrar en otra mazmorra o banda", DB, "reiniciar", { { "preguntar", "Preguntar si borrar" }, { "siempre", "Borrar sin preguntar" }, { "nunca", "No borrar" } }, nil, 330)
	local X = 390
	Titulo(p, X, 0, "Automático")
	Casilla(p, X, -24, "Volver al combate actual al empezar", DB, "volverActual", nil, nil, 330)
	Casilla(p, X, -50, "Cambiar de modo según mis talentos", DB, "autoModo", function() A.Medidor:PorRol() end, "Sanador: sanación y absorciones. Los demás: daño. Afecta a la primera ventana.", 330)
	Elige(p, X, -84, "Esconder las ventanas", DB, "ocultar", { { "nunca", "Nunca" }, { "combate", "Durante el combate" }, { "fuera", "Fuera de combate" }, { "solo", "Cuando voy sin grupo" } },
		function() A.Medidor:Visibilidad(); Pinta() end, 330)
	Titulo(p, X, -148, "Al caer un jefe")
	Casilla(p, X, -172, "Enseñar el informe con medallas", DB, "informe", nil, nil, 330)
	Desliza(p, X, -204, "Cerrarlo después de", DB, "informeSegundos", 5, 120, 5, nil, function(x) return x .. " s" end, 330)
	Casilla(p, X, -246, "Decirme quién empezó el combate", DB, "avisoPull", nil, "Solo lo ves tú.", 330)
	Titulo(p, C1, -200, "Medidor único")
	Casilla(p, C1, -224, "Ocultar los demás medidores de daño", DB, "unico", function() A.Exclusivo:Cambiar() end,
		"Details, Skada, Centinela Damage Meter, EllesmereUI Damage Meters, Recount y TinyDPS se quedan ocultos: solo se ve Wargames Medidor.", 330)
	Nota(p, C1, -252, 330, A.Exclusivo:Texto())
end

P["Mis modos"] = function(p)
	local nuevo = { n = "", a = "dano", b = "cura", resta = false }
	local function N() return nuevo end
	Titulo(p, C1, 0, "Crear un modo")
	local t = T:Texto(p, 11, "texto"); t:SetPoint("TOPLEFT", C1, -24); t:SetText("Nombre")
	local c = T:Caja(p, 330, 24); c:SetPoint("TOPLEFT", C1, -40)
	Elige(p, C1, -74, "Primera medida", N, "a", A.Modos.medidas, nil, 330)
	Elige(p, C1, -122, "Segunda medida", N, "b", A.Modos.medidas, nil, 330)
	Casilla(p, C1, -172, "Restar la segunda en vez de sumarla", N, "resta", nil, nil, 330)
	local b = T:Boton(p, "Crear", 120, 26, function()
		local n = A.Trim(c:GetText())
		if n == "" then A:Print("ponle un nombre al modo.") return end
		if #A.db.propios >= 10 then A:Print("diez modos propios son el máximo.") return end
		table.insert(A.db.propios, { n = n, a = nuevo.a, b = nuevo.b, resta = nuevo.resta })
		A.Modos:Propios(); A.db.favoritos["propio" .. #A.db.propios] = true
		c:SetText(""); c:ClearFocus(); O:Pintar()
		A:Print("modo «" .. n .. "» creado. Está en tus favoritos.")
	end)
	b:SetPoint("TOPLEFT", C1, -202)
	local X = 390
	Titulo(p, X, 0, "Los que ya tienes")
	p.f = {}
	for i = 1, 10 do
		local f = CreateFrame("Frame", nil, p); f:SetWidth(360); f:SetHeight(26); f:SetPoint("TOPLEFT", X, -22 - (i - 1) * 30); T:Panel(f, "panel")
		f.t = T:Texto(f, 11, "texto"); f.t:SetPoint("LEFT", 8, 0); f.t:SetPoint("RIGHT", -26, 0); f.t:SetHeight(14)
		local x = T:Glifo(f, "cerrar", 18, "Borrar", function()
			for k = i, 10 do A.db.favoritos["propio" .. k] = A.db.favoritos["propio" .. (k + 1)] end
			table.remove(A.db.propios, i)
			A.Modos:Propios(); A.Medidor:Refrescar(); O:Pintar()
		end)
		x:SetPoint("RIGHT", -3, 0); p.f[i] = f
	end
	p.nada = Nota(p, X, -24, 350, "Todavía ninguno. Por ejemplo: daño más sanación para ver quién aporta más en total.")
	Leer(p, function()
		if #A.db.propios == 0 then p.nada:Show() else p.nada:Hide() end
		for i, f in ipairs(p.f) do
			local m = A.db.propios[i]
			if m then
				local na, nb
				for _, q in ipairs(A.Modos.medidas) do if q[1] == m.a then na = q[2] end; if q[1] == m.b then nb = q[2] end end
				f.t:SetText(("%s  |cffb0a890%s %s %s|r"):format(m.n, na or "?", m.resta and "-" or "+", nb or "?")); f:Show()
			else f:Hide() end
		end
	end)
end

P["Récords"] = function(p)
	p.tit = Titulo(p, C1, 0, "")
	p.ens = T:Texto(p, 11, "tenue"); p.ens:SetPoint("TOPLEFT", C1, -20); p.ens:SetWidth(740); p.ens:SetHeight(14)
	p.l = T:Lista(p, { alto = 24, sep = 3, texto = function(r)
		return ("%s daño  |cffb0a890%s|r    %s sanación  |cffb0a890%s|r"):format(A.Num(r.r.dps), r.r.fechaD or "", A.Num(r.r.hps), r.r.fechaH or "")
	end })
	p.l:SetPoint("TOPLEFT", C1, -44); p.l:SetPoint("BOTTOMRIGHT", -4, 4)
	Leer(p, function()
		local l, mx = {}, 1
		for n, r in pairs(A.db.records[A.PJ()] or {}) do
			l[#l + 1] = { k = n, n = n, r = r, v = math.max(r.dps or 0, r.hps or 0) }
			mx = math.max(mx, l[#l].v)
		end
		table.sort(l, function(a, b) return a.v > b.v end)
		p.tit:SetText(#l > 0 and "Tus mejores marcas por jefe" or "Aún no hay marcas: gana a un jefe y aparecerá aquí")
		local e = {}
		for s, d in pairs(A.db.ensayo[A.PJ()] or {}) do e[#e + 1] = ("%d s: %s"):format(s, A.Num(d)) end
		p.ens:SetText(#e > 0 and "Ensayos en el muñeco   " .. table.concat(e, "   ·   ") or "Mídete en el muñeco con /wmed ensayo 60")
		p.l:Poner(l, 0, mx)
	end)
end

P.Perfiles = function(p)
	local Pf = A.Perfiles
	Titulo(p, C1, 0, "Tus perfiles")
	Nota(p, C1, -20, 340, "Cada personaje usa el suyo. Guardan ventanas, piel, letra y ajustes; tus récords y apodos no cambian.")
	p.f, p.salto = {}, 0
	for i = 1, 10 do
		local f = T:Boton(p, "", 300, 28, function(s) if s.n then Pf:Usar(s.n); O:Pintar() end end)
		f:SetPoint("TOPLEFT", C1, -54 - (i - 1) * 32)
		f.fs:SetJustifyH("LEFT"); f.fs:ClearAllPoints(); f.fs:SetPoint("LEFT", 10, 0); f.fs:SetPoint("RIGHT", -8, 0)
		f.x = T:Glifo(p, "cerrar", 18, "Borrar este perfil", function()
			local ok, e = Pf:Borrar(f.n); if not ok then A:Print(e .. ".") end; O:Pintar()
		end)
		f.x:SetPoint("LEFT", f, "RIGHT", 6, 0)
		f:EnableMouseWheel(true)
		f:SetScript("OnMouseWheel", function(_, d) p.salto = math.max(0, math.min(p.salto - d, math.max(#Pf:Lista() - 10, 0))); p.Ver() end)
		p.f[i] = f
	end
	p.Ver = function()
		local l = Pf:Lista()
		for i, f in ipairs(p.f) do
			local n = l[i + p.salto]
			f.n = n
			if n then
				local c = Pf:Cuantos(n)
				f:Poner(n .. (n == Pf:Actual() and "  |cff55dd55en uso|r" or c > 0 and ("  |cffb0a890" .. c .. (c == 1 and " personaje|r" or " personajes|r")) or ""))
				f:Marcar(n == Pf:Actual()); f:Show()
				if n == Pf:Actual() or n == Pf.GENERAL then f.x:Hide() else f.x:Show() end
			else f:Hide(); f.x:Hide() end
		end
	end
	Leer(p, p.Ver)
	local X = 390
	Titulo(p, X, 0, "Perfil nuevo")
	local c = T:Caja(p, 220, 24); c:SetPoint("TOPLEFT", X, -22)
	local b = T:Boton(p, "Crear con lo que tengo", 150, 24, function()
		local ok, e = Pf:Crear(c:GetText())
		if ok then c:SetText(""); c:ClearFocus() else A:Print(e .. ".") end
		O:Pintar()
	end); b:SetPoint("TOPLEFT", X + 226, -22)
	Titulo(p, X, -72, "Compartir")
	local s = T:Caja(p, 376, 24); s:SetPoint("TOPLEFT", X, -94)
	local ex = T:Boton(p, "Exportar", 185, 26, function() s:SetText(Pf:Exportar()); s:SetFocus(); s:HighlightText(); A:Print("pulsa Ctrl+C para copiar el perfil «" .. Pf:Actual() .. "».") end)
	ex:SetPoint("TOPLEFT", X, -124)
	local im = T:Boton(p, "Importar lo pegado", 185, 26, function()
		local n, e = Pf:Importar(s:GetText())
		if n then s:SetText(""); s:ClearFocus(); Pf:Usar(n); A:Print("perfil «" .. n .. "» importado y puesto.") else A:Print(e .. ".") end
		O:Pintar()
	end); im:SetPoint("TOPLEFT", X + 191, -124)
	Nota(p, X, -158, 376, "Exportar escribe el texto en la caja; cópialo con Ctrl+C. Para importar, pégalo con Ctrl+V. Entra como perfil nuevo y no pisa los tuyos.")
	Titulo(p, X, -218, "Empezar de cero")
	local d = T:Boton(p, "Dejar este perfil de serie", 220, 26, function() Pf:DeSerie(); O.v = 1; O:Pintar() end); d:SetPoint("TOPLEFT", X, -240)
end

-- ---------------------------------------------------------------- vista previa en vivo, con una banda de muestra
local function HacerPrevia(f)
	local c = CreateFrame("Frame", nil, f); O.prev = c
	c:SetPoint("TOPRIGHT", -12, -72); c:SetWidth(264); c:SetHeight(446)
	T:Panel(c, "panel", "borde", 0.6)
	c.tit = T:Texto(c, 13, "acento"); c.tit:SetPoint("TOPLEFT", 10, -10)
	local z = CreateFrame("Frame", nil, c); c.z = z
	z:SetPoint("TOPLEFT", 10, -32); z:SetPoint("TOPRIGHT", -10, -32); z:SetHeight(236)
	c.fondo = z:CreateTexture(nil, "BACKGROUND"); c.fondo:SetTexture(A.MEDIA .. "fondo"); c.fondo:SetAllPoints()
	local w = { v = {}, o = {}, vivo = true }; c.w = w
	c.lista = T:Lista(z, { alto = function() return w.v.altoBarra or 20 end, sep = function() return w.v.sep or 2 end, numero = true, propia = A.Medidor.EsMia,
		delgada = function() return w.v.estilo == "lista" end, texto = function(r, s) return c.der and c.der(r, s) or A.Num(r.v) end })
	c.lista:SetPoint("TOPLEFT", 6, -6); c.lista:SetPoint("BOTTOMRIGHT", -6, 6)
	c.linea = T:Texto(z, 11, "texto"); c.linea:SetPoint("LEFT", 8, 0); c.linea:SetPoint("RIGHT", -8, 0); c.linea:SetHeight(15)
	c.ay = T:Texto(c, 11, "texto"); c.ay:SetPoint("TOPLEFT", 10, -276); c.ay:SetWidth(244); c.ay:SetHeight(58); c.ay:SetJustifyV("TOP")
	Elige(c, 10, -342, "Qué mide esta ventana", V, "modo", function()
		local l = {}
		for _, m in ipairs(A.Modos.lista) do l[#l + 1] = { m.id, m.n, m.ico } end
		return l
	end, function() Todo(); O:Pintar() end, 244)
	local s = T:Boton(c, "Buscar en todos los modos", 244, 24, function() local q = A.Medidor.lista[O.v]; if q then A.Selector:Abrir(q) end end)
	s:SetPoint("TOPLEFT", 10, -408)
	local ac = 0
	c:SetScript("OnUpdate", function(_, el)
		ac = ac + el
		if ac < 1 then return end
		ac = 0
		if O.muestra.dur < 240 then A.Prueba.Paso(O.muestra) else O.muestra = A.Prueba:Muestra(20) end
		O:Previa()
	end)
end
function O:Previa()
	local c = self.prev
	if not c or not c:IsVisible() then return end
	local v = V()
	local w = c.w
	for k, q in pairs(v) do w.v[k] = q end
	w.v.estilo = self.mira or v.estilo
	local e
	for _, x in ipairs(A.Estilos.lista) do if x.id == w.v.estilo then e = x end end
	c.tit:SetText(e.n); c.ay:SetText(e.ayuda)
	local r, g, b = T:C("fondo"); c.fondo:SetVertexColor(r * 1.5, g * 1.5, b * 1.5, v.marco and v.alfa or 0)
	local modo = A.Modos:De(v.modo)
	if modo.grupo then modo = A.Modos:De("dano") end
	local filas, suma, mx = A.Modos:Filas(modo, self.muestra)
	if #filas < 3 then modo = A.Modos:De("dano"); filas, suma, mx = A.Modos:Filas(modo, self.muestra) end
	for _, m in pairs(w.vistas or {}) do m:Hide() end
	c.lista:Hide(); c.linea:Hide()
	if A.Estilos.por[w.v.estilo] then
		local m = A.Estilos:Marco(w, c.z, w.v.estilo)
		m:SetPoint("TOPLEFT", 6, -6); m:SetPoint("BOTTOMRIGHT", -6, 6); m:Show()
		A.Estilos:Poner(m, filas, mx, modo, self.muestra.dur)
	elseif w.v.estilo == "linea" then
		local t = {}
		for i = 1, math.min(#filas, 2) do t[i] = A.Hex(A.Color(filas[i].c)) .. filas[i].n .. "|r " .. A.Num(filas[i].v / self.muestra.dur) end
		c.linea:SetText(table.concat(t, "  ·  ")); c.linea:Show()
	else c.der = A.Medidor.Derecha(modo, self.muestra); c.lista:Show(); c.lista:Poner(filas, suma, mx) end
end

-- ---------------------------------------------------------------- marco
local function Hacer()
	local f = T:Ventana("WargamesMedidorOpciones", AN, AL, "Wargames Medidor  |cffb0a890centro de mando|r")
	O.f, O.p, O.b, O.muestra = f, {}, {}, A.Prueba:Muestra(30)
	local car = CreateFrame("Frame", nil, f); car:SetPoint("TOPLEFT", 1, -32); car:SetPoint("BOTTOMLEFT", 1, 1); car:SetWidth(78)
	local fo = T:Textura(car, "BACKGROUND", nil, "panel", 0.8); fo:SetAllPoints()
	for i, s in ipairs(SECC) do
		local b = CreateFrame("Button", nil, car); b:SetWidth(78); b:SetHeight(70); b:SetPoint("TOP", 0, -8 - (i - 1) * 76)
		b.halo = T:Textura(b, "BACKGROUND", "halo", "acento", 0.55); b.halo:SetWidth(74); b.halo:SetHeight(74); b.halo:SetPoint("CENTER", 0, 8); b.halo:SetBlendMode("ADD")
		b.aro = T:Textura(b, "BORDER", "bulbo", "borde"); b.aro:SetWidth(46); b.aro:SetHeight(46); b.aro:SetPoint("CENTER", 0, 8)
		b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetTexture(A.MEDIA .. s[2]); b.ico:SetWidth(26); b.ico:SetHeight(26); b.ico:SetPoint("CENTER", b.aro)
		b.raya = T:Textura(b, "ARTWORK", nil, "acento"); b.raya:SetWidth(3); b.raya:SetPoint("TOPLEFT", 0, -8); b.raya:SetPoint("BOTTOMLEFT", 0, 8)
		b.fs = T:Texto(b, 10, "texto", "CENTER"); b.fs:SetPoint("BOTTOM", 0, 0); b.fs:SetText(s[1])
		b:SetScript("OnEnter", function(x) x.ico:SetVertexColor(T:C("acento")) end)
		b:SetScript("OnLeave", function() O:Carril() end)
		b:SetScript("OnClick", function() PlaySound("igMainMenuOptionCheckBoxOn"); O.tab = s[1]; O:Pintar() end)
		O.b[s[1]] = b
		local p = CreateFrame("Frame", nil, f); p:SetPoint("TOPLEFT", X0, -76); p:SetPoint("BOTTOMRIGHT", -12, 42); p:Hide()
		O.p[s[1]] = p
		P[s[1]](p)
	end
	-- tira de ventanas
	local tira = CreateFrame("Frame", nil, f); tira:SetPoint("TOPLEFT", X0, -38); tira:SetPoint("TOPRIGHT", -12, -38); tira:SetHeight(26)
	O.tira, O.vb = tira, {}
	for i = 1, 8 do
		local b = T:Boton(tira, "", 84, 24, function() O.v = i; O:Pintar() end)
		T:Ayuda(b, function() return "Ventana " .. i end, "Lo que cambies se aplica a la ventana marcada.")
		O.vb[i] = b
	end
	O.mas = T:Glifo(tira, "mas", 22, "Abrir otra ventana", function() O.v = A.Medidor:Nueva() or O.v; O:Pintar() end)
	O.menos = T:Glifo(tira, "cerrar", 22, "Quitar la ventana marcada", function() A.Medidor:Eliminar(O.v); O.v = 1; O:Pintar() end)
	HacerPrevia(f)
	local pr = T:Boton(f, "", 200, 24, function() A.Prueba:Alternar(); O:Pintar() end); pr:SetPoint("BOTTOMRIGHT", -12, 10); O.pr = pr
	T:Ayuda(pr, "Datos de prueba", "Llena tus ventanas con una banda de muestra para colocarlas sin estar en combate.")
	local d = T:Texto(f, 10, "tenue"); d:SetPoint("BOTTOMLEFT", X0, 16); d:SetText(A.DEDICATORIA .. "  ·  " .. A.VERSION)
end
function O:Carril()
	for n, b in pairs(self.b) do
		if n == self.tab then b.halo:Show(); b.raya:Show(); b.ico:SetVertexColor(T:C("acento")); b.fs:SetTextColor(T:C("acento"))
		else b.halo:Hide(); b.raya:Hide(); b.ico:SetVertexColor(T:C("tenue")); b.fs:SetTextColor(T:C("tenue")) end
	end
end
function O:Pintar()
	if not self.f then return end
	if not A.db.ventanas[self.v] then self.v = 1 end
	self:Carril()
	for n, p in pairs(self.p) do if n == self.tab then p:Show() else p:Hide() end end
	if CON_VISTA[self.tab] then self.tira:Show(); self.prev:Show() else self.tira:Hide(); self.prev:Hide() end
	local n = #A.db.ventanas
	local w = math.min(710 / n - 4, 150)
	for i, b in ipairs(self.vb) do
		local v = A.db.ventanas[i]
		if v then
			b:ClearAllPoints(); b:SetPoint("LEFT", (i - 1) * (w + 4), 0); b:SetWidth(w)
			b:Poner(i .. "  " .. A.Modos:De(v.modo).n); b:Marcar(i == self.v); b:SetAlpha(v.oculta and 0.5 or 1); b:Show()
		else b:Hide() end
	end
	self.mas:ClearAllPoints(); self.mas:SetPoint("LEFT", n * (w + 4) + 2, 0)
	self.menos:ClearAllPoints(); self.menos:SetPoint("LEFT", n * (w + 4) + 26, 0)
	for _, l in ipairs(leer) do if l[1] == self.p[self.tab] or l[1] == self.prev then l[2]() end end
	self.pr:Poner(A.Datos.prueba and "Salir de la prueba" or "Llenar con datos de prueba")
	self:Previa()
end
function O:Abrir(ventana)
	if not self.f then Hacer() end
	if self.f:IsShown() and not ventana then self.f:Hide() return end
	if ventana then self.v, self.tab = ventana, "Vistas" end
	self.f:Show(); self.f:Raise()
	self:Pintar()
end
