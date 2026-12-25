--[[ Wargames Medidor - UI/Minimapa.lua: botón del minimapa. Clic: ventanas. Clic derecho: ajustes. Mayúsculas: reiniciar. ]]
local _, ns = ...
local A = ns.A
local M = {}
A.Minimapa = M

local function Colocar(b)
	local ang = math.rad(A.db.minimapa.angulo)
	b:ClearAllPoints()
	b:SetPoint("CENTER", Minimap, "CENTER", math.cos(ang) * 80, math.sin(ang) * 80)
end

function M:Crear()
	local b = CreateFrame("Button", "WargamesMedidorMinimapa", Minimap)
	b:SetWidth(31); b:SetHeight(31); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
	b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local ico = b:CreateTexture(nil, "ARTWORK")
	ico:SetTexture(A.MEDIA .. "logo"); ico:SetWidth(30); ico:SetHeight(30); ico:SetPoint("CENTER")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
	b:SetScript("OnClick", function(_, k)
		if IsShiftKeyDown() then A.Datos:Reiniciar(); A:Print("datos borrados.")
		elseif k == "RightButton" then A.Opciones:Abrir() else A.Medidor:Alternar() end
	end)
	b:SetScript("OnDragStart", function(s)
		s:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local cx, cy = GetCursorPosition()
			local es = Minimap:GetEffectiveScale()
			A.db.minimapa.angulo = math.deg(math.atan2(cy / es - my, cx / es - mx))
			Colocar(s)
		end)
	end)
	b:SetScript("OnDragStop", function(s) s:SetScript("OnUpdate", nil) end)
	b:SetScript("OnEnter", function(s)
		GameTooltip:SetOwner(s, "ANCHOR_LEFT")
		GameTooltip:AddLine("Wargames Medidor", 1, 0.82, 0)
		local seg = A.Datos:Segmento("actual")
		local yo = seg and seg.j[UnitGUID("player")]
		if yo then
			local d = A.Datos:Duracion(seg)
			GameTooltip:AddDoubleLine("Tu daño por segundo", A.Num((yo.m.dano or 0) / d), 0.9, 0.9, 0.9, 1, 1, 1)
			GameTooltip:AddDoubleLine("Tu sanación por segundo", A.Num(((yo.m.cura or 0) + (yo.m.absor or 0)) / d), 0.9, 0.9, 0.9, 1, 1, 1)
		end
		GameTooltip:AddLine("Clic: mostrar u ocultar", 1, 1, 1)
		GameTooltip:AddLine("Clic derecho: ajustes", 1, 1, 1)
		GameTooltip:AddLine("Mayúsculas + clic: borrar los datos", 1, 1, 1)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	self.b = b
	self:Actualizar()
end
function M:Actualizar()
	Colocar(self.b)
	if A.db.minimapa.oculto then self.b:Hide() else self.b:Show() end
end
