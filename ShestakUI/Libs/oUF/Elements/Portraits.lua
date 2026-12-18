local _, ns = ...
local oUF = ns.oUF
local Private = oUF.Private

local STATE = {}

local unitIsUnit = Private.unitIsUnit

-- ShestakUI: no portraits are drawn during loading screens or while the game restarts its
-- graphics device. They are released first and set again once when that's over.
local RESTART_DELAY = 5
local active = {}
local isLoading, isRestarting = false, false
local restartCount = 0

-- These fire in bursts for the same unit, so they are merged into one update per frame
local burstEvents = {
	UNIT_MODEL_CHANGED = true,
	UNIT_PORTRAIT_UPDATE = true,
	UNIT_CONNECTION = true,
	PARTY_MEMBER_ENABLE = true,
	PARTY_MEMBER_DISABLE = true,
}

local function ReleaseAll()
	for element in next, active do
		-- class icons are plain textures, nothing to release
		if(not element.classIcons) then
			if(element:IsObjectType('PlayerModel')) then
				element:ClearModel()
			end
			element.Icon:SetTexture(nil)
			STATE[element].released = true
		end
	end
end

local function RestoreAll()
	if(isLoading or isRestarting) then return end
	for element in next, active do
		-- hidden portraits are set by their OnShow
		if(STATE[element].released and element:IsVisible()) then
			element:ForceUpdate()
		end
	end
end

local watcher = CreateFrame('Frame')
watcher:SetScript('OnEvent', function(_, event)
	if(event == 'LOADING_SCREEN_ENABLED') then
		isLoading = true
		ReleaseAll()
	elseif(event == 'LOADING_SCREEN_DISABLED') then
		isLoading = false
		RestoreAll()
	elseif(event == 'GX_RESTARTED') then
		isRestarting = true
		ReleaseAll()
		restartCount = restartCount + 1
		local count = restartCount
		C_Timer.After(RESTART_DELAY, function()
			-- wait until the last restart is RESTART_DELAY seconds ago
			if(count == restartCount) then
				isRestarting = false
				RestoreAll()
			end
		end)
	end
end)

local function CropPortrait(element)
	local width, height = element:GetSize()
	local x, y = 0.35, 0.35
	if(not issecretvalue(width) and not issecretvalue(height) and width > 0 and height > 0) then
		local scale = 0.35 * math.sqrt(2) / math.sqrt(width * width + height * height)
		x, y = width * scale, height * scale
	end
	element.Icon:SetTexCoord(0.5 - x, 0.5 + x, 0.5 - y, 0.5 + y)
end

local function Update(self, event, unit)
	if(not unit or not unitIsUnit(self.__unit, unit)) then return end

	local element = self.Portrait
	local state = STATE[element]

	if((isLoading or isRestarting) and not element.classIcons) then
		state.released = true
		return
	end

	if(burstEvents[event]) then
		if(not state.pending) then
			state.pending = true
			C_Timer.After(0, state.runPending)
		end
		return
	end
	state.pending = nil
	state.released = nil

	--[[ Callback: Portrait:PreUpdate(unit)
	Called before the element has been updated.

	* self - the Portrait element
	* unit - the unit for which the update has been triggered (string)
	--]]
	if(element.PreUpdate) then element:PreUpdate(unit) end

	local guid = UnitGUID(unit)
	local isAvailable = UnitIsConnected(unit) and UnitIsVisible(unit)

	local hasStateChanged
	if(event ~= 'OnUpdate') then
		hasStateChanged = true
	elseif(STATE[element].available ~= isAvailable) then
		hasStateChanged = true
	elseif(not issecretvalue(guid) and not issecretvalue(STATE[element].guid)) then
		hasStateChanged = STATE[element].guid ~= guid
	end

	if(hasStateChanged) then
		if(element:IsObjectType('PlayerModel')) then
			element:ClearModel()
			if(not isAvailable) then
				element:SetCamDistanceScale(0.25)
				element:SetPortraitZoom(0)
				element:SetPosition(0, 0, 0.25)
				element:SetModel([[Interface\Buttons\TalkToMeQuestionMark.m2]])
			else
				if C_Secrets.ShouldUnitIdentityBeSecret(unit) and not element.Icon.ignored then
					SetPortraitTexture(element.Icon, unit)
					CropPortrait(element)
					element.Icon:Show()
				else
					element.Icon:Hide()
					element:SetCamDistanceScale(1)
					element:SetPortraitZoom(1)
					element:SetPosition(0, 0, 0)
					element:SetUnit(unit)
				end
			end
		else
			-- SheatakUI
			if element.classIcons then
				local _, class = UnitClass(unit)
				element.Icon:SetAtlas("classicon-"..class)
			else
				SetPortraitTexture(element.Icon, unit)
				CropPortrait(element)
			end
		end

		STATE[element].guid = guid
		STATE[element].available = isAvailable
	end

	--[[ Callback: Portrait:PostUpdate(unit)
	Called after the element has been updated.

	* self            - the Portrait element
	* unit            - the unit for which the update has been triggered (string)
	* hasStateChanged - indicates whether the state has changed since the last update (boolean)
	--]]
	if(element.PostUpdate) then
		return element:PostUpdate(unit, hasStateChanged)
	end
end

local function Path(self, ...)
	--[[ Override: Portrait.Override(self, event, unit)
	Used to completely override the internal update function.

	* self  - the parent object
	* event - the event triggering the update (string)
	* unit  - the unit accompanying the event (string)
	--]]
	return (self.Portrait.Override or Update) (self, ...)
end

local function ForceUpdate(element)
	return Path(element.__owner, 'ForceUpdate', element.__owner.__unit)
end

local function Enable(self, unit)
	local element = self.Portrait
	if(element) then
		element.__owner = self
		element.ForceUpdate = ForceUpdate

		if(not STATE[element]) then
			local state = {}
			state.runPending = function()
				if(state.pending and active[element] and element:IsVisible()) then
					element:ForceUpdate()
				end
				state.pending = nil
			end
			STATE[element] = state

			element:HookScript('OnShow', function()
				if(active[element] and state.released) then
					element:ForceUpdate()
				end
			end)
		end

		active[element] = true
		watcher:RegisterEvent('LOADING_SCREEN_ENABLED')
		watcher:RegisterEvent('LOADING_SCREEN_DISABLED')
		watcher:RegisterEvent('GX_RESTARTED')

		self:RegisterEvent('UNIT_MODEL_CHANGED', Path)
		self:RegisterEvent('UNIT_PORTRAIT_UPDATE', Path)
		self:RegisterEvent('PORTRAITS_UPDATED', Path, true)
		self:RegisterEvent('UNIT_CONNECTION', Path)

		-- The quest log uses PARTY_MEMBER_{ENABLE,DISABLE} to handle updating of
		-- party members overlapping quests. This will probably be enough to handle
		-- model updating.
		if(unit == 'party' or unit == 'target') then
			self:RegisterEvent('PARTY_MEMBER_ENABLE', Path)
			self:RegisterEvent('PARTY_MEMBER_DISABLE', Path)
		end

		element:Show()

		return true
	end
end

local function Disable(self)
	local element = self.Portrait
	if(element) then
		element:Hide()
		active[element] = nil

		self:UnregisterEvent('UNIT_MODEL_CHANGED', Path)
		self:UnregisterEvent('UNIT_PORTRAIT_UPDATE', Path)
		self:UnregisterEvent('PORTRAITS_UPDATED', Path)
		self:UnregisterEvent('PARTY_MEMBER_ENABLE', Path)
		self:UnregisterEvent('PARTY_MEMBER_DISABLE', Path)
		self:UnregisterEvent('UNIT_CONNECTION', Path)
	end
end

oUF:AddElement('Portrait', Path, Enable, Disable)
