local T, C, L = unpack(ShestakUI)
if C.skins.blizzard_frames ~= true or C.skins.allthethings ~= true then return end

----------------------------------------------------------------------------------------
--	AllTheThings skin, settings
----------------------------------------------------------------------------------------
-- Cards and previews keep the colors that the addon gives them
local function SkinCard(card)
	local r, g, b, a = card:GetBackdropColor()
	local br, bg, bb, ba = card:GetBackdropBorderColor()
	card:SetTemplate("Default")
	card:SetBackdropColor(r, g, b, a)
	card:SetBackdropBorderColor(br, bg, bb, ba)
end

-- The pages have hundreds of controls without a name, so they are skinned by their kind
local function SkinPage(page)
	for _, child in next, {page:GetChildren()} do
		if child.isSkinned then
			-- done before, only new controls are left
		elseif child:IsObjectType("CheckButton") then
			child.isSkinned = true
			T.SkinCheckBox(child)
		elseif child:IsObjectType("EditBox") then
			child.isSkinned = true
			T.SkinEditBox(child)
		elseif child:IsObjectType("Slider") then
			child.isSkinned = true
			T.SkinSlider(child)
		elseif child:IsObjectType("Button") then
			child.isSkinned = true
			if child.Left then
				child:SkinButton()
			elseif child.OnMouseDown and child.OnMouseDown == DropDownMenuButtonMixin.OnMouseDown then -- menu with the presets
				T.SkinNextPrevButton(child, nil, "Down")
			elseif child.Icon and child.CheckBox then -- group that can be folded
				T.SkinExpandTexture(child.Icon)
			elseif child.backdropInfo then
				SkinCard(child)
			end
		elseif child.Lines and child.backdropInfo then
			child.isSkinned = true
			SkinCard(child)
		elseif child.Track and child.Back then
			child.isSkinned = true
			if not child.thumbbg then
				T.SkinScrollBar(child)
			end
		elseif child.Button and child.Left then
			child.isSkinned = true
			if child.Left:IsShown() then -- hidden if it's only used for a menu
				T.SkinDropDownBox(child, child:GetWidth())
			end
		else
			SkinPage(child)
		end
	end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
	if not C_AddOns.IsAddOnLoaded("AllTheThings") or not ATTSettingsWindow then return end

	local close, skipRefresh = ATTSettingsWindow:GetChildren()
	local _, _, advanced = ATTSettingsWindowSearch:GetParent():GetChildren()
	ATTSettingsWindow:DisableDrawLayer("BACKGROUND")
	ATTSettingsWindow:DisableDrawLayer("BORDER")
	ATTSettingsWindow:CreateBackdrop("Transparent")
	ATTSettingsWindow.backdrop:SetAllPoints()
	T.SkinCloseButton(close)
	T.SkinCheckBox(skipRefresh)
	T.SkinCheckBox(advanced)
	T.SkinEditBox(ATTSettingsWindowSearch)
	T.SkinScrollBar(ATTSettingsWindowResults.ScrollBar)

	-- Some pages add their controls when they are shown
	for _, page in next, {AllTheThings.Settings.PageHost:GetChildren()} do
		page:HookScript("OnShow", SkinPage)
	end

	-- This page also adds check boxes when a group is unfolded
	local scroll = _G["AllTheThings-Settings-InformationScroll"]
	if scroll then
		hooksecurefunc(scroll:GetScrollChild(), "SetHeight", SkinPage)
	end
end)
