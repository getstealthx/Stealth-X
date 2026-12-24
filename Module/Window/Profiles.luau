local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local Storage = require(script.Parent.Parent.Core.Storage)
local HasFS = Storage.HasFS
local SafeIsFile = Storage.SafeIsFile
local SafeReadFile = Storage.SafeReadFile
local SafeWriteFile = Storage.SafeWriteFile
local SafeDelFile = Storage.SafeDelFile
local SafeListFiles = Storage.SafeListFiles
local EnsureFolder = Storage.EnsureFolder

local function profileName(name)
	local trimmed = tostring(name or ""):match("^%s*(.-)%s*$")
	if trimmed:find("[^%w_%-%s]") then
		return ""
	end
	return trimmed
end

return function(WindowAPI, navigation)
	local ConfigFolder = navigation.ConfigFolder
	local Flags = navigation.Flags
	local Sonner = navigation.Sonner
	local ProfilesDir = ConfigFolder .. "/Configs"
	local AutoloadFile = ConfigFolder .. "/Autoload.txt"

	function WindowAPI:ListConfigs(): { string }
		if not HasFS then
			return {}
		end
		EnsureFolder(ProfilesDir)
		local names = {}
		for _, f in ipairs(SafeListFiles(ProfilesDir)) do
			local name = tostring(f):gsub("\\", "/"):match("([^/]+)%.json$")
			if name then
				table.insert(names, name)
			end
		end
		table.sort(names)
		return names
	end

	local PendingConfigValues: { [string]: any } = {}
	local function ApplyPendingConfig()
		if not next(PendingConfigValues) then
			return
		end
		-- Toggle callbacks may read other controls, so restore their values last.
		local deferredToggles = {}
		for flagName, value in pairs(PendingConfigValues) do
			local control = Flags[flagName]
			if control and control.Deserialize then
				PendingConfigValues[flagName] = nil
				if control.Type == "Toggle" or control.Type == "Checkbox" then
					table.insert(deferredToggles, { control = control, value = value })
				else
					pcall(control.Deserialize, control, value)
				end
			end
		end
		for _, item in ipairs(deferredToggles) do
			pcall(item.control.Deserialize, item.control, item.value)
		end
	end

	function WindowAPI:SaveConfig(ProfileName: string): boolean
		if not HasFS then
			Sonner.error("Profiles need file access on this device.")
			return false
		end
		local clean = profileName(ProfileName)
		if clean == "" then
			Sonner.warning("Give your profile a name first.")
			return false
		end
		-- Include default values from unopened visible tabs before serializing a profile.
		for _, tab in pairs(self.Tabs) do
			if tab.Visible ~= false and tab._LazyBuilder and not tab._Loaded then
				if tab._Loading or not tab:EnsureLoaded() then
					Sonner.warning("A tab is still loading or could not open. Try saving again.")
					return false
				end
			end
		end
		EnsureFolder(ProfilesDir)
		local payload = {}
		for flagName, value in pairs(PendingConfigValues) do
			payload[flagName] = value
		end
		for flagName, control in pairs(Flags) do
			if control.Serialize then
				payload[flagName] = control:Serialize()
			end
		end
		local ok =
			SafeWriteFile(ProfilesDir .. "/" .. clean .. ".json", Services.HttpService:JSONEncode(payload))
		if ok then
			Sonner.success("Saved “" .. clean .. "”.")
		else
			Sonner.error("Couldn't save this profile. Check file access and try again.")
		end
		return ok
	end

	function WindowAPI:LoadConfig(ProfileName: string): boolean
		if not HasFS then
			Sonner.error("Profiles need file access on this device.")
			return false
		end
		local clean = profileName(ProfileName)
		if clean == "" then
			return false
		end
		local path = ProfilesDir .. "/" .. clean .. ".json"
		if not SafeIsFile(path) then
			Sonner.warning("Profile “" .. clean .. "” not found.")
			return false
		end
		local readSuccess, raw = SafeReadFile(path)
		local ok, data = pcall(function()
			return Services.HttpService:JSONDecode(raw or "")
		end)
		if not readSuccess or not ok or type(data) ~= "table" then
			Sonner.error("Can't read this profile. Try another one.")
			return false
		end
		table.clear(PendingConfigValues)
		for flagName, value in pairs(data) do
			PendingConfigValues[flagName] = value
		end
		ApplyPendingConfig()
		if next(PendingConfigValues) and navigation.prepareTabs then
			navigation.prepareTabs()
		end
		Sonner.success("Loaded “" .. clean .. "”.")
		return true
	end

	function WindowAPI:DeleteConfig(ProfileName: string): boolean
		if not HasFS then
			return false
		end
		local clean = profileName(ProfileName)
		if clean == "" then
			return false
		end
		local path = ProfilesDir .. "/" .. clean .. ".json"
		if SafeIsFile(path) and SafeDelFile(path) then
			Sonner.info("Deleted “" .. tostring(ProfileName) .. "”.")
			return true
		end
		return false
	end

	function WindowAPI:LoadAutoloadConfig()
		if HasFS and SafeIsFile(AutoloadFile) then
			local ok, name = SafeReadFile(AutoloadFile)
			if ok and type(name) == "string" then
				local clean = name:gsub("^%s+", ""):gsub("%s+$", "")
				if clean ~= "" then
					self:LoadConfig(clean)
				end
			end
		end
	end

	function WindowAPI:BuildConfigSection(TabAPI)
		local settings = TabAPI:AddLeftSection("Interface")
		settings:AddDropdown("_StealthxDPI", {
			Text = "Menu Scale",
			Values = { "75%", "100%", "125%", "150%" },
			Default = "100%",
			Callback = function(v)
				self:SetDPIScale(v)
			end,
		})
		settings:AddKeybind("_StealthxMenuKey", {
			Text = "Menu Key",
			Default = navigation.getToggleKey() or Enum.KeyCode.RightControl,
			Mode = "Toggle",
			ChangedCallback = function(k)
				self:SetToggleKey(k :: Enum.KeyCode?)
			end,
		})
		settings:AddToggle("_StealthxAcrylic", {
			Text = "Glass Effect",
			Default = navigation.isAcrylic(),
			Callback = function(v)
				self:SetAcrylic(v)
			end,
		})
		settings:AddSlider("_StealthxAcrylicTrans", {
			Text = "Menu Transparency",
			Min = 0,
			Max = 0.85,
			Default = navigation.getTransparency(),
			Rounding = 2,
			Callback = function(v)
				self:SetAcrylicTransparency(v)
			end,
		})
		settings:AddDivider()
		settings:AddButton("Unload Menu", function()
			self:Unload()
		end)

		if not HasFS then
			return settings
		end
		local profiles = TabAPI:AddRightSection("Profiles")
		local nameInput =
			profiles:AddInput("_CfgName", { Text = "Profile Name", Placeholder = "e.g. Striker" })
		local selectedProfile = nil
		local profileDropdown = profiles:AddDropdown("_CfgSelect", {
			Text = "Saved Profiles",
			Values = self:ListConfigs(),
			AllowNull = true,
			Callback = function(v)
				selectedProfile = v
			end,
		})
		local function RefreshList()
			profileDropdown:SetValues(self:ListConfigs())
		end
		profiles:AddButton("Save Profile", function()
			local target = if nameInput.Value ~= "" then nameInput.Value else selectedProfile
			if target and self:SaveConfig(target) then
				RefreshList()
			end
		end)
		profiles:AddButton("Load Profile", function()
			if selectedProfile then
				self:LoadConfig(selectedProfile)
			else
				Sonner.warning("Pick a profile first.")
			end
		end)
		profiles:AddButton("Auto Load Profile", function()
			if selectedProfile and HasFS then
				EnsureFolder(ConfigFolder)
				local wrote = SafeWriteFile(AutoloadFile, selectedProfile)
				if wrote then
					Sonner.success("“" .. tostring(selectedProfile) .. "” will load at startup.")
				else
					Sonner.error("Couldn't save your startup profile.")
				end
			elseif not selectedProfile then
				Sonner.warning("Pick a profile first.")
			else
				Sonner.error("Profiles need file access on this device.")
			end
		end)
		profiles:AddButton("Delete Profile", function()
			if selectedProfile and self:DeleteConfig(selectedProfile) then
				selectedProfile = nil
				RefreshList()
			end
		end)
		return settings, profiles
	end

	navigation.pendingValues = PendingConfigValues
	navigation.applyPendingConfig = ApplyPendingConfig
end
