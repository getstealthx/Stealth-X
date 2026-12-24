local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local ConfigStore = context.ConfigStore
	local Flags = context.Flags
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddTabs(IdxOrOptions: any, MaybeOptions: any?)
		local flagName, Options
		if type(IdxOrOptions) == "table" then
			flagName = nil
			Options = IdxOrOptions
		else
			flagName = tostring(IdxOrOptions)
			Options = MaybeOptions or {}
		end

		local flagKey = if flagName then (self.Prefix .. flagName) else nil
		local rawTabs = Options.Tabs or Options.Values or {}
		local function normalizeTabs(list: { any })
			local norm = {}
			for _, item in ipairs(list) do
				if type(item) == "table" then
					local value = tostring(item.Value or item.Title or item.Label or "")
					table.insert(norm, {
						Value = value,
						Label = tostring(item.Label or item.Title or value),
						Icon = item.Icon,
					})
				else
					local value = tostring(item)
					table.insert(norm, { Value = value, Label = value, Icon = nil })
				end
			end
			return norm
		end

		local tabList = normalizeTabs(rawTabs)
		local defaultValue = Options.Default or (tabList[1] and tabList[1].Value) or ""
		local initialValue = if flagKey
			then tostring(ConfigStore:Get(flagKey, defaultValue))
			else tostring(defaultValue)

		local tabs: any = {
			Type = "Tabs",
			Idx = flagKey,
			Default = defaultValue,
			Value = initialValue,
			Callback = Options.Callback,
		}

		local Track = Interface.New("Frame", {
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.52,
			Size = UDim2.new(1, 0, 0, 32),
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.91,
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
			Parent = self.Parent,
		})

		local buttons = {}

		local function updateVisuals()
			for _, entry in ipairs(buttons) do
				local active = entry.Value == tabs.Value
				Services.TweenService
					:Create(entry.Button, DefaultTweenInfo, {
						BackgroundTransparency = if active then 0.86 else 1,
					})
					:Play()
				entry.Stroke.Transparency = if active then 0.84 else 1
				entry.Label.FontFace = if active then SemiBoldInter else MediumInter
				entry.Label.TextTransparency = if active then 0 else 0.45
			end
		end

		local function rebuild()
			for _, child in ipairs(Track:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			table.clear(buttons)
			local count = math.max(1, #tabList)
			for i, item in ipairs(tabList) do
				local button = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 1,
					Size = UDim2.new(1 / count, -(3 * (count - 1)) / count, 1, 0),
					Text = "",
					LayoutOrder = i,
					UICorner = { CornerRadius = UDim.new(0, 7) },
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 5),
					},
					Parent = Track,
				})
				local stroke = Interface.New("UIStroke", {
					Color = Color3.new(1, 1, 1),
					Transparency = 1,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Parent = button,
				})
				if item.Icon then
					Interface.NewIcon(item.Icon, {
						Size = UDim2.fromOffset(13, 13),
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
				table.insert(buttons, { Value = item.Value, Button = button, Label = label, Stroke = stroke })
				button.MouseButton1Click:Connect(function()
					if tabs.Locked or tabs.Value == item.Value then
						return
					end
					tabs:SetValue(item.Value)
				end)
			end
			updateVisuals()
		end

		function tabs:SetValue(newValue: string, silent: boolean?)
			tabs.Value = tostring(newValue or "")
			if flagKey then
				ConfigStore:Set(flagKey, tabs.Value)
			end
			updateVisuals()
			if not silent and tabs.Callback then
				tabs.Callback(tabs.Value)
			end
		end
		function tabs:SetTabs(newList: { any })
			tabList = normalizeTabs(newList or {})
			rebuild()
		end
		function tabs:GetValue(): string
			return tabs.Value
		end
		function tabs:Reset()
			tabs:SetValue(tabs.Default)
		end
		function tabs:Serialize()
			return tabs.Value
		end
		function tabs:Deserialize(v)
			if v ~= nil then
				tabs:SetValue(tostring(v))
			end
		end

		tabs.Instance = Track
		rebuild()
		AttachElementHelpers(tabs, Track, Options)
		if flagKey then
			Flags[flagKey] = tabs
		end
		return tabs
	end
end
