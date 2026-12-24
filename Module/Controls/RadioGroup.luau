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

	function Section:AddRadioGroup(
		flagName: string,
		Options: {
			Title: string?,
			Text: string?,
			Desc: string?,
			Items: { any }?,
			Values: { any }?,
			Default: string?,
			Callback: ((string) -> ())?,
		}
	)
		local options = Options or {}
		local flagKey = self.Prefix .. flagName
		local labelText = options.Title or options.Text
		local rawItems = options.Items or options.Values or {}
		local items = {}
		for _, it in ipairs(rawItems) do
			if type(it) == "table" then
				local value = tostring(it.Value or it.Title or it.Label or "")
				table.insert(items, {
					Value = value,
					Label = tostring(it.Label or it.Title or value),
					Desc = if type(it.Desc) == "string" then it.Desc else nil,
				})
			else
				local value = tostring(it)
				table.insert(items, { Value = value, Label = value, Desc = nil })
			end
		end

		local defaultValue = tostring(options.Default or (items[1] and items[1].Value) or "")
		local initialValue = tostring(ConfigStore:Get(flagKey, defaultValue))
		local radioGroup: any = {
			Type = "RadioGroup",
			Idx = flagKey,
			Default = defaultValue,
			Value = initialValue,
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

		local Card = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.96,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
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
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
			Parent = Wrapper,
		})

		local entries = {}
		local function updateVisuals()
			for _, entry in ipairs(entries) do
				local active = entry.Value == radioGroup.Value
				Services.TweenService
					:Create(entry.Row, DefaultTweenInfo, {
						BackgroundTransparency = if active then 0.91 else 1,
					})
					:Play()
				entry.RingStroke.Transparency = if active then 0.15 else 0.72
				entry.Dot.Visible = active
				entry.TitleLabel.TextTransparency = if active then 0 else 0.3
			end
		end

		for i, item in ipairs(items) do
			local row = Interface.New("TextButton", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = i,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIPadding = {
					PaddingLeft = UDim.new(0, 9),
					PaddingRight = UDim.new(0, 9),
					PaddingTop = UDim.new(0, 7),
					PaddingBottom = UDim.new(0, 7),
				},
				Parent = Card,
			})
			local ring = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, 2),
				Size = UDim2.fromOffset(14, 14),
				UICorner = { CornerRadius = Radius.Pill },
				Parent = row,
			})
			local ringStroke = Interface.New("UIStroke", {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.72,
				Thickness = 1.4,
				Parent = ring,
			})
			local dot = Interface.New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(6, 6),
				BackgroundColor3 = Color3.new(1, 1, 1),
				Visible = false,
				UICorner = { CornerRadius = Radius.Pill },
				Parent = ring,
			})
			local textColumn = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(22, 0),
				Size = UDim2.new(1, -22, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = row,
			})
			local titleLabel = Language.New("TextLabel", {
				Text = item.Label,
				TextSize = 13,
				FontFace = MediumInter,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				Parent = textColumn,
			})
			if item.Desc and item.Desc ~= "" then
				Language.New("TextLabel", {
					Text = item.Desc,
					TextSize = 11,
					FontFace = MediumInter,
					TextTransparency = 0.48,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = 2,
					Parent = textColumn,
				})
			end
			row.MouseEnter:Connect(function()
				if item.Value ~= radioGroup.Value then
					Services.TweenService
						:Create(row, DefaultTweenInfo, { BackgroundTransparency = 0.95 })
						:Play()
				end
			end)
			row.MouseLeave:Connect(function()
				if item.Value ~= radioGroup.Value then
					Services.TweenService:Create(row, DefaultTweenInfo, { BackgroundTransparency = 1 }):Play()
				end
			end)
			row.MouseButton1Click:Connect(function()
				if radioGroup.Locked or radioGroup.Value == item.Value then
					return
				end
				radioGroup:SetValue(item.Value)
			end)
			table.insert(
				entries,
				{ Value = item.Value, Row = row, RingStroke = ringStroke, Dot = dot, TitleLabel = titleLabel }
			)
		end

		function radioGroup:SetValue(newValue: string, silent: boolean?)
			radioGroup.Value = tostring(newValue or "")
			ConfigStore:Set(flagKey, radioGroup.Value)
			updateVisuals()
			if not silent and radioGroup.Callback then
				radioGroup.Callback(radioGroup.Value)
			end
		end
		function radioGroup:GetValue(): string
			return radioGroup.Value
		end
		function radioGroup:Reset()
			radioGroup:SetValue(radioGroup.Default)
		end
		function radioGroup:Serialize()
			return radioGroup.Value
		end
		function radioGroup:Deserialize(v)
			if v ~= nil then
				radioGroup:SetValue(tostring(v))
			end
		end

		radioGroup.Instance = Wrapper
		updateVisuals()
		AttachElementHelpers(radioGroup, Wrapper, options)
		Flags[flagKey] = radioGroup
		if labelText then
			self:_IndexSearch(labelText, Wrapper)
		end
		return radioGroup
	end
end
