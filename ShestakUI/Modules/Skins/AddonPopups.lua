local T, C, L = unpack(ShestakUI)
if C.skins.blizzard_frames ~= true then return end

----------------------------------------------------------------------------------------
--	Dialogs and menus that other addons create when they are needed
----------------------------------------------------------------------------------------
-- They open on top of other windows, so they are solid
local function SkinPopup(popup)
	popup:SetTemplate("Transparent")
	popup:SetBackdropColor(unpack(C.media.backdrop_color))
end

local skins = {}

if C.skins.global_ignore_list then
	skins.GIL_ContextMenu = SkinPopup
end

if C.skins.forever_appearance_browser then
	skins.ForeverAppearanceBrowserWowheadBox = function(box)
		SkinPopup(box)
		T.SkinCloseButton(box.Close)
		T.SkinEditBox(box.Edit)
	end
end

local function SkinDialog(dialog) -- Global Ignore List
	SkinPopup(dialog)
	T.SkinEditBox(dialog.edit)
	dialog.button1:SkinButton()
	dialog.button2:SkinButton()
end

hooksecurefunc("CreateFrame", function(_, name)
	if type(name) ~= "string" then return end
	local skin = skins[name] or C.skins.global_ignore_list and name:find("^GIL_Dialog") and SkinDialog
	if skin then
		C_Timer.After(0, function() skin(_G[name]) end) -- the addon adds its parts first
	end
end)
