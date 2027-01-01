local T, C, L = unpack(ShestakUI)
if C.skins.blizzard_frames ~= true or C.skins.zmap ~= true then return end

----------------------------------------------------------------------------------------
--	Zmap skin
----------------------------------------------------------------------------------------
-- Options in the game's settings, two lists of check boxes and buttons
local function SkinOptions(list)
	for _, control in next, {list:GetChildren()} do
		if control:IsObjectType("CheckButton") then
			T.SkinCheckBox(control)
		elseif control:IsObjectType("Button") then
			control:SkinButton()
		else -- the second list
			SkinOptions(control)
		end
	end
end

hooksecurefunc(Settings, "RegisterCanvasLayoutCategory", function(page, name)
	if name == "Zmap" then
		local scroll = page:GetChildren()
		T.SkinScrollBar(scroll.ScrollBar)
		SkinOptions(scroll:GetScrollChild())
	end
end)

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
	if not C_AddOns.IsAddOnLoaded("Zmap") then return end

	-- Many objects have no name and are created when they are needed
	local created = {}
	local function SkinCreated(parent, skin, first)
		for i = first or 1, parent:GetNumChildren() do
			skin((select(i, parent:GetChildren())))
		end
		created[parent] = skin
	end

	-- The addon colors its panels, how much you can see through them is one of its options
	local function SkinPanel(panel)
		local r, g, b, a = panel:GetBackdropColor()
		panel:SetTemplate("Transparent")
		panel:SetBackdropColor(r, g, b, a)
	end

	local function SkinButton(button)
		button:SetTemplate("Overlay")
		button:HookScript("OnEnter", T.SetModifiedBackdrop)
		button:HookScript("OnLeave", T.SetOriginalBackdrop)
	end

	-- List of the quests
	local function SkinQuest(row)
		if row.fold then -- zone
			T.SkinExpandTexture(row.fold)
		elseif row.check then -- quest, the box is below the symbol of its zone
			local check = row.check
			check:CreateBackdrop("Overlay")
			check.backdrop:ClearAllPoints()
			check.backdrop:SetPoint("TOPLEFT", 6, -3)
			check.backdrop:SetSize(13, 13)
			check.box:SetTexture(nil)
			check.mark:SetColorTexture(1, 0.82, 0, 0.8)
			check.mark:SetInside(check.backdrop)
		end
	end

	-- Panels on the map
	local function SkinSidePanel(panel)
		SkinPanel(panel)
		SkinPanel(panel.tab)
		T.SkinNextPrevButton(panel.foldButton, panel == ZmapFrame.layersPanel)
	end

	local function SkinLayers(panel)
		SkinSidePanel(panel)
		for _, row in next, panel.rows do
			if row.fold then
				T.SkinExpandTexture(row.fold)
			end
		end
	end

	local function SkinQuests(panel)
		local _, bar, view, back, go, track, share, abandon = panel:GetChildren()
		SkinSidePanel(panel)
		T.SkinEditBox(bar.search)
		SkinButton(bar.fold)
		SkinButton(bar.sort)
		SkinCreated(view:GetChildren(), SkinQuest)
		SkinButton(back)
		SkinButton(go)
		SkinButton(track)
		SkinButton(share)
		SkinButton(abandon)
	end

	local function SkinMapPanel(panel)
		if panel == ZmapFrame.layersPanel then
			SkinLayers(panel)
		elseif panel == ZmapFrame.questsPanel then
			SkinQuests(panel)
		elseif panel.journal then -- map of a dungeon, a button for each floor comes after its list
			local _, back = panel:GetChildren()
			SkinButton(back)
			SkinButton(panel.journal)
			SkinCreated(panel, SkinButton, 5)
		elseif panel.close then -- route for herbs and ore
			SkinPanel(panel)
			T.SkinCloseButton(panel.close)
			panel.close:ClearAllPoints()
			panel.close:SetPoint("RIGHT", -2, 0)
		elseif panel.rows then -- way to a place
			local close = panel:GetChildren()
			SkinPanel(panel)
			T.SkinCloseButton(close)
		elseif not panel.backdropInfo then -- a button for each floor of a cave
			SkinCreated(panel, SkinButton)
		end
	end

	-- Loot of a rare, the only window that the map gets later
	local function SkinLoot(window)
		local go, close = window:GetChildren()
		SkinPanel(window)
		SkinButton(go)
		T.SkinCloseButton(close)
	end

	-- Right-click menus, their boxes look like the ones in the menus of the game
	local function SkinMenuRow(row)
		local box = CreateFrame("Frame", nil, row)
		box:SetPoint("CENTER", row.mark)
		box:SetTemplate("Overlay")
		box.fill = box:CreateTexture(nil, "OVERLAY")
		box.fill:SetInside()
		row.mark:SetAlpha(0)
		row.on:SetAlpha(0)

		local function Update()
			local isRadio = row.mark:GetAtlas() == "common-dropdown-tickradial"
			box:SetSize(isRadio and 10 or 13, isRadio and 10 or 13)
			box:SetShown(row.mark:IsShown())
			box.fill:SetColorTexture(1, 0.82, isRadio and 1 or 0, 0.8)
			box.fill:SetShown(row.on:IsShown())
		end
		hooksecurefunc(row.mark, "SetAtlas", Update)
		hooksecurefunc(row.mark, "SetShown", Update)
		hooksecurefunc(row.on, "SetShown", Update)
		Update()
	end

	local function SkinMenu(menu)
		SkinPanel(menu)
		SkinCreated(menu, function(object)
			if object.mark then
				SkinMenuRow(object)
			elseif object.rows then -- submenu
				SkinMenu(object)
			end
		end)
	end

	local skins = {
		ZmapFrame = function(window)
			local _, close, _, _, results = window:GetChildren()
			local full, blizzardMap, center, pins, search = window.header:GetChildren()
			SkinPanel(window)
			T.SkinCloseButton(close)
			SkinButton(full)
			SkinButton(blizzardMap)
			SkinButton(center)
			SkinButton(pins)
			T.SkinEditBox(search)
			SkinPanel(results)
			created[window] = SkinLoot
			SkinCreated(window.viewport, SkinMapPanel, 2) -- the first one is the map with its icons
		end,
		ZmapDiag = function(window)
			local close, scroll = window:GetChildren()
			SkinPanel(window)
			T.SkinCloseButton(close)
			T.SkinScrollBar(scroll.ScrollBar)
		end,
		ZmapFlightAdvice = function(window)
			SkinPanel(window)
			window.fly:SkinButton()
		end,
		ZmapFlightBar = function(bar)
			bar:SetBackdrop(nil)
			bar:CreateBackdrop("Overlay")
			bar:SetStatusBarTexture(C.media.texture)
		end,
		ZmapHardcoreAsk = function(window)
			local close = window:GetChildren()
			SkinPanel(window)
			T.SkinCloseButton(close)
		end,
		ZmapMenu = SkinMenu,
		ZmapPrompt = function(window)
			local edit, okay, cancel = window:GetChildren()
			SkinPanel(window)
			T.SkinEditBox(edit)
			okay:SkinButton()
			cancel:SkinButton()
		end
	}

	hooksecurefunc("CreateFrame", function(_, name, parent)
		local skin = name and skins[name] or parent and created[parent]
		if skin then
			local object = name and _G[name] or select(-1, parent:GetChildren()) -- the newest one
			C_Timer.After(0, function() skin(object) end) -- the addon adds its parts first
		end
	end)
end)
