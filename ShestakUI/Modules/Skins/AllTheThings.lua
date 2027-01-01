local T, C, L = unpack(ShestakUI)
if C.skins.blizzard_frames ~= true or C.skins.allthethings ~= true then return end

----------------------------------------------------------------------------------------
--	AllTheThings skin
----------------------------------------------------------------------------------------
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
	if not C_AddOns.IsAddOnLoaded("AllTheThings") then return end

	-- The addon saves the backdrop of its lists with their position, so it's only hidden
	local function SkinWindow(window)
		window:DisableDrawLayer("BACKGROUND")
		window:DisableDrawLayer("BORDER")
		window:CreateBackdrop("Transparent")
		window.backdrop:SetAllPoints()
	end

	local function SetPoints(window)
		window.CloseButton:SetPoint("TOPRIGHT", -3, -3)
		window.ScrollBar:SetPoint("TOP", window.CloseButton, "BOTTOM", 0, -19)
		window.ScrollBar:SetPoint("BOTTOMRIGHT", -4, 41)
	end

	-- Lists, most of them are created when they are opened for the first time
	local function SkinList(window)
		if window.backdrop then return end
		SkinWindow(window)
		T.SkinCloseButton(window.CloseButton)
		T.SkinScrollBar(window.ScrollBar)
		hooksecurefunc(window, "SetScrollBarPoints", SetPoints)
		SetPoints(window)
	end

	AllTheThings.AddEventHandler("OnWindowCreated", SkinList)
	for _, window in next, AllTheThings.Windows do
		SkinList(window)
	end

	-- Tabs next to the auction house and the profession window, created when these are opened
	local function SkinTab(tab)
		if not tab or tab.backdrop then return end
		T.SkinSideTabs(tab)
		tab.Icon:SetAlpha(0) -- cropped like an icon, that cuts off the logo
		local logo = tab:CreateTexture(nil, "ARTWORK")
		logo:SetTexture("Interface\\AddOns\\AllTheThings\\assets\\logo_32x32")
		logo:SetInside(tab.backdrop, 8, 8)
	end

	hooksecurefunc("CreateFrame", function(_, _, _, template)
		if template ~= "AllTheThings_Tab" then return end
		C_Timer.After(0, function() -- the addon saves its tab first
			SkinTab(AllTheThings.AuctionHouseTab)
			SkinTab(AllTheThings.TradeskillTab)
		end)
	end)

	-- Text to copy
	hooksecurefunc(AllTheThings, "ShowPopupDialogWithMultiLineEditBox", function()
		if ATTEditBox.isSkinned then return end
		ATTEditBox.isSkinned = true
		ATTEditBox:SetTemplate("Transparent")
		ATTEditBoxButton:SkinButton()
		ATTEditBoxButton:SetSize(110, 22)
		T.SkinScrollBar(ATTEditBoxScrollFrame.ScrollBar)
	end)

	-- Settings
	if ATTSettingsWindow then
		local close, skipRefresh = ATTSettingsWindow:GetChildren()
		local _, _, advanced = ATTSettingsWindowSearch:GetParent():GetChildren()
		SkinWindow(ATTSettingsWindow)
		T.SkinCloseButton(close)
		T.SkinCheckBox(skipRefresh)
		T.SkinCheckBox(advanced)
		T.SkinEditBox(ATTSettingsWindowSearch)
		T.SkinScrollBar(ATTSettingsWindowResults.ScrollBar)
	end
end)
