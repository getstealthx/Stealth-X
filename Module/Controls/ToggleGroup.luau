local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Utilities = require(script.Parent.Parent.Core.Utilities)
local CloneDictionary = Utilities.CloneDictionary
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local ConfigStore = context.ConfigStore
	local Flags = context.Flags
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddToggleGroup(
		flagName: string,
		Options: {
			Title: string?,
			Text: string?,
			Desc: string?,
			Items: { any }?,
			Values: { any }?,
			Multi: boolean?,
			Default: any?,
			Callback: ((any) -> ())?,
		}
	)
		local options = Options or {}
		local flagKey = self.Prefix .. flagName
		local labelText = options.Title or options.Text
		local isMulti = options.Multi == true
		local rawItems = options.Items or options.Values or {}

		local items = {}
		for _, it in ipairs(rawItems) do
			if type(it) == "table" then
				local value = tostring(it.Value or it.Label or it.Title or "")
				table.insert(
					items,
					{ Value = value, Label = tostring(it.Label or it.Title or value), Icon = it.Icon }
				)
			else
				local value = tostring(it)
				table.insert(items, { Value = value, Label = value, Icon = nil })
			end
		end

		local function makeInitial(defVal: any)
			if isMulti then
				local map = {}
				if type(defVal) == "table" then
					for k, v in pairs(defVal) do
						if type(k) == "number" then
							map[tostring(v)] = true
						elseif v then
							map[tostring(k)] = true
						end
					end
				end
				return map
			end
			return if defVal ~= nil then tostring(defVal) else (items[1] and items[1].Value or "")
		end

		local defaultValue = makeInitial(options.Default)
		local stored = ConfigStore:Get(flagKey, defaultValue)
		local toggleGroup: any = {
			Type = "ToggleGroup",
			Idx = flagKey,
			Multi = isMulti,
			Default = defaultValue,
			Value = if isMulti then makeInitial(stored) else tostring(stored or ""),
			Callback = options.Callback,
		}

		local Wrapper = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6) },
			Parent = self.Parent,
		})

		if labelText and labelText ~= "" then
			Language.New("TextLabel", {
				Text = labelText,
				TextSize = 13,
				FontFace = SemiBoldInter,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				Parent = Wrapper,
			})
		end

		local Bar = Interface.New("Frame", {
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.55,
			Size = UDim2.new(1, 0, 0, 32),
			LayoutOrder = 2,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.9,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = {
				PaddingLeft = UDim.new(0, 3),
				PaddingRight = UDim.new(0, 3),
				PaddingTop = UDim.new(0, 3),
				PaddingBottom = UDim.new(0, 3),
			},
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 3),
			},
			Parent = Wrapper,
		})

		local buttons = {}
		local count = math.max(1, #items)

		local function isSelected(value: string): boolean
			if isMulti then
				return toggleGroup.Value[value] == true
			end
			return toggleGroup.Value == value
		end

		local function updateVisuals()
			for _, entry in ipairs(buttons) do
				local active = isSelected(entry.Value)
				Services.TweenService
					:Create(entry.Button, DefaultTweenInfo, {
						BackgroundTransparency = if active then 0.85 else 1,
					})
					:Play()
				if entry.Stroke then
					entry.Stroke.Transparency = if active then 0.86 else 1
				end
				entry.Label.FontFace = if active then SemiBoldInter else MediumInter
				entry.Label.TextTransparency = if active then 0 else 0.45
			end
		end

		for i, item in ipairs(items) do
			local button = Interface.New("TextButton", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				Size = UDim2.new(1 / count, -(3 * (count - 1)) / count, 1, 0),
				Text = "",
				LayoutOrder = i,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				},
				Parent = Bar,
			})
			local buttonStroke = Interface.New("UIStroke", {
				Color = Color3.new(1, 1, 1),
				Transparency = 1,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = button,
			})
			if item.Icon then
				Interface.NewIcon(item.Icon, {
					Size = UDim2.fromOffset(12, 12),
					IconTransparency = 0.25,
					LayoutOrder = 1,
					Parent = button,
				})
			end
			local label = Language.New("TextLabel", {
				Text = item.Label,
				TextSize = 12,
				FontFace = MediumInter,
				TextTransparency = 0.45,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 16),
				LayoutOrder = 2,
				Parent = button,
			})
			table.insert(
				buttons,
				{ Value = item.Value, Button = button, Label = label, Stroke = buttonStroke }
			)
			button.MouseButton1Click:Connect(function()
				if toggleGroup.Locked then
					return
				end
				if isMulti then
					local copy = CloneDictionary(toggleGroup.Value)
					copy[item.Value] = not copy[item.Value]
					if not copy[item.Value] then
						copy[item.Value] = nil
					end
					toggleGroup:SetValue(copy)
				else
					toggleGroup:SetValue(item.Value)
				end
			end)
		end

		function toggleGroup:SetValue(newValue: any, silent: boolean?)
			toggleGroup.Value = if isMulti then makeInitial(newValue) else tostring(newValue or "")
			ConfigStore:Set(flagKey, toggleGroup.Value)
			updateVisuals()
			if not silent and toggleGroup.Callback then
				toggleGroup.Callback(toggleGroup.Value)
			end
		end
		function toggleGroup:GetValue()
			return toggleGroup.Value
		end
		function toggleGroup:Reset()
			toggleGroup:SetValue(toggleGroup.Default)
		end
		function toggleGroup:Serialize()
			return toggleGroup.Value
		end
		function toggleGroup:Deserialize(v)
			if v ~= nil then
				toggleGroup:SetValue(v)
			end
		end

		toggleGroup.Instance = Wrapper
		updateVisuals()
		AttachElementHelpers(toggleGroup, Wrapper, options)
		Flags[flagKey] = toggleGroup
		if labelText then
			self:_IndexSearch(labelText, Wrapper)
		end
		return toggleGroup
	end
end
