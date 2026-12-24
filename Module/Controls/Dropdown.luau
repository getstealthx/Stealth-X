local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Utilities = require(script.Parent.Parent.Core.Utilities)
local CreateLookupTable = Utilities.CreateLookupTable
local CloneDictionary = Utilities.CloneDictionary
local Assets = require(script.Parent.Parent.Core.Assets)
local Icons = Assets.Icons
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local ContextMenu = context.ContextMenu
	local ConfigStore = context.ConfigStore
	local Flags = context.Flags
	local DropdownOverlay = context.DropdownOverlay
	local DefaultDropdownStyle = context.DefaultDropdownStyle
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local CreateElementCard = context.CreateElementCard
	local BindResponsiveCard = context.BindResponsiveCard

	function Section:AddDropdown(
		flagName: string,
		Options: {
			Text: string?,
			Title: string?,
			Desc: string?,
			Icon: (string | number)?,
			Style: ("Modal" | "Menu")?,
			TranslateValues: boolean?,
			Values: { [any]: any },
			Default: any?,
			Multi: boolean?,
			AllowNull: boolean?,
			Searchable: boolean?,
			SearchPlaceholder: string?,
			Width: number?,
			Callback: ((any) -> ())?,
		}
	)
		local flagKey = self.Prefix .. flagName
		local labelText = Options.Text or Options.Title or "Options"
		local isMulti = Options.Multi == true
		local defaultValue
		if Options.Default ~= nil then
			defaultValue = if isMulti then CreateLookupTable(Options.Default) else Options.Default
		else
			defaultValue = if isMulti then {} else Options.Values[1]
		end

		local Dropdown = {
			Type = "Dropdown",
			Idx = flagKey,
			Values = Options.Values or {},
			Default = defaultValue,
			Value = ConfigStore:Get(flagKey, if isMulti then CloneDictionary(defaultValue) else defaultValue),
			Multi = isMulti,
			Callback = Options.Callback,
		}

		local dropWidth = Options.Width or 116
		local UI, _, _, DropLeftGroup = CreateElementCard(self.Parent, {
			Title = labelText,
			Desc = Options.Desc,
			Icon = Options.Icon,
			Clickable = true,
			RightReserve = dropWidth + 8,
		})

		local Display = Interface.New("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.58,
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(dropWidth, 26),
			UICorner = { CornerRadius = UDim.new(0, 8) },
			UIStroke = {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
			},
			UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
			Parent = UI,
		})
		BindResponsiveCard(UI, DropLeftGroup, Display, {
			Threshold = dropWidth + 110,
			RightReserve = dropWidth + 8,
			WideSize = UDim2.fromOffset(dropWidth, 26),
			CompactSize = UDim2.new(1, 0, 0, 26),
		})

		local ValueLabel = Interface.New("TextLabel", {
			Size = UDim2.new(1, -16, 1, 0),
			Text = "Select…",
			TextSize = 13,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextTransparency = 0.45,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = Display,
		})

		local Chevron = Interface.NewIcon("chevron-down", {
			AnchorPoint = Vector2.new(1, 0.5),
			IconTransparency = 0.25,
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(12, 12),
			Parent = Display,
		})

		local function Iterate(callback)
			for index, obj in pairs(Dropdown.Values) do
				local val = if type(index) == "number" then obj else index
				callback(val, tostring(val))
			end
		end

		local function displayValue(value)
			local raw = tostring(value)
			return if Options.TranslateValues then Language.Translate(raw) else raw
		end
		local function UpdateLabel()
			local text, transparency = "Select…", 0.45
			if Dropdown.Multi then
				local selected = {}
				Iterate(function(v, label)
					if Dropdown.Value[v] then
						table.insert(selected, displayValue(label))
					end
				end)
				if #selected == 0 then
					text = "None"
				else
					table.sort(selected)
					text = if #selected <= 2
						then table.concat(selected, ", ")
						else string.format("%s, +%d", selected[1], #selected - 1)
					transparency = 0
				end
			elseif Dropdown.Value == nil or Dropdown.Value == "" then
				text = "None"
			else
				text = displayValue(Dropdown.Value)
				transparency = 0
			end
			ValueLabel.Text = if transparency == 0 then text else Language.Translate(text)
			ValueLabel.TextTransparency = transparency
		end

		local Menu
		local function ApplyValue(newValue, closeMenu: boolean?)
			ConfigStore:Set(flagKey, newValue)
			if closeMenu ~= false and Menu then
				Menu:Close()
			end
			Dropdown.Value = if Dropdown.Multi then CloneDictionary(newValue) else newValue
			UpdateLabel()
			if Dropdown.Callback then
				Dropdown.Callback(Dropdown.Value)
			end
		end

		local function BuildMenuOptions()
			local items = {}
			for index, obj in pairs(Dropdown.Values) do
				local isArray = type(index) == "number"
				local itemValue = if isArray then obj else index
				table.insert(items, {
					Text = if isArray then tostring(obj) else tostring(index),
					Icon = if not isArray then obj else nil,
					CloseOnClick = not Dropdown.Multi,
					Callback = function()
						if Dropdown.Multi then
							local copy = CloneDictionary(Dropdown.Value)
							copy[itemValue] = not (copy[itemValue] or false)
							ApplyValue(copy, false)
						else
							ApplyValue(itemValue, true)
						end
					end,
					TextProperties = function()
						local selected = if Dropdown.Multi
							then Dropdown.Value[itemValue]
							else Dropdown.Value == itemValue
						return { TextTransparency = if selected then 0 else 0.5 }
					end,
				})
			end
			return items
		end

		function Dropdown:SetValue(newValue)
			ApplyValue(newValue, true)
		end
		function Dropdown:SetValues(newValues)
			Dropdown.Values = newValues
			if Menu then
				Menu:SetOptions(BuildMenuOptions())
			end
			UpdateLabel()
		end
		function Dropdown:Reset()
			Dropdown:SetValue(if Dropdown.Multi then CloneDictionary(Dropdown.Default) else Dropdown.Default)
		end
		function Dropdown:Serialize()
			return Dropdown.Value
		end
		function Dropdown:Deserialize(v)
			if Dropdown.Multi and type(v) == "table" then
				Dropdown:SetValue(v)
			elseif not Dropdown.Multi and v ~= nil then
				Dropdown:SetValue(v)
			end
		end

		UI.MouseEnter:Connect(function()
			Services.TweenService:Create(Display, DefaultTweenInfo, { BackgroundTransparency = 0.42 }):Play()
			Services.TweenService
				:Create(
					Chevron,
					DefaultTweenInfo,
					Icons.ResolveProperties(Chevron.ClassName, { IconTransparency = 0.05 })
				)
				:Play()
		end)
		UI.MouseLeave:Connect(function()
			Services.TweenService:Create(Display, DefaultTweenInfo, { BackgroundTransparency = 0.58 }):Play()
			Services.TweenService
				:Create(
					Chevron,
					DefaultTweenInfo,
					Icons.ResolveProperties(Chevron.ClassName, { IconTransparency = 0.25 })
				)
				:Play()
		end)

		local style = Options.Style or DefaultDropdownStyle or "Modal"
		if style == "Modal" and DropdownOverlay then
			local function BuildOverlayItems()
				local items = {}
				local keys = {}
				local isArray = true
				for k in pairs(Dropdown.Values) do
					if type(k) ~= "number" then
						isArray = false
						break
					end
				end
				if isArray then
					for _, v in ipairs(Dropdown.Values) do
						table.insert(items, { Text = displayValue(v), Value = v, Icon = nil })
					end
				else
					for k in pairs(Dropdown.Values) do
						table.insert(keys, k)
					end
					table.sort(keys, function(a, b)
						return tostring(a) < tostring(b)
					end)
					for _, k in ipairs(keys) do
						table.insert(items, { Text = displayValue(k), Value = k, Icon = Dropdown.Values[k] })
					end
				end
				return items
			end

			UI.MouseButton1Click:Connect(function()
				DropdownOverlay:Open({
					Title = Language.Translate(labelText),
					Multi = Dropdown.Multi,
					Searchable = Options.Searchable ~= false,
					SearchPlaceholder = Options.SearchPlaceholder or Language.Translate("Search…"),
					Items = BuildOverlayItems(),
					IsSelected = function(val)
						return if Dropdown.Multi
							then (Dropdown.Value[val] == true)
							else (Dropdown.Value == val)
					end,
					OnSelect = function(val)
						if Dropdown.Multi then
							local copy = CloneDictionary(Dropdown.Value)
							copy[val] = not (copy[val] or false)
							ApplyValue(copy, false)
						else
							ApplyValue(val, true)
						end
					end,
				})
			end)
		else
			Menu = ContextMenu:Create(Display, BuildMenuOptions(), false, {
				MaxHeight = 220,
				Searchable = Options.Searchable == true,
				SearchPlaceholder = Options.SearchPlaceholder,
			})
			UI.MouseButton1Click:Connect(Menu.Toggle)
		end
		AttachElementHelpers(Dropdown, UI, Options)
		Language.Watch(ValueLabel, UpdateLabel)
		Flags[flagKey] = Dropdown
		self:_IndexSearch(labelText, UI)
		return Dropdown
	end
	Section.CreateDropdown = Section.AddDropdown
end
