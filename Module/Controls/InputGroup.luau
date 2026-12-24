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

	function Section:AddInputGroup(
		flagName: string,
		Options: {
			Title: string?,
			Text: string?,
			Desc: string?,
			Icon: (string | number)?,
			Prefix: string?,
			Placeholder: string?,
			Default: string?,
			ButtonText: string?,
			ButtonIcon: (string | number)?,
			ClearButton: boolean?,
			Callback: ((string) -> ())?,
			OnSubmit: ((string) -> ())?,
		}
	)
		local options = Options or {}
		local flagKey = self.Prefix .. flagName
		local labelText = options.Title or options.Text
		local defaultValue = tostring(options.Default or "")
		local initialValue = tostring(ConfigStore:Get(flagKey, defaultValue))

		local GroupInput: any = {
			Type = "InputGroup",
			Idx = flagKey,
			Default = defaultValue,
			Value = initialValue,
			Callback = options.Callback,
			OnSubmit = options.OnSubmit,
		}

		local Wrapper = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 5) },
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
		if options.Desc and options.Desc ~= "" then
			Language.New("TextLabel", {
				Text = options.Desc,
				TextSize = 11,
				FontFace = MediumInter,
				TextTransparency = 0.45,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 2,
				Parent = Wrapper,
			})
		end

		local Bar = Interface.New("Frame", {
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.52,
			Size = UDim2.new(1, 0, 0, 34),
			LayoutOrder = 3,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.89,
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
				Padding = UDim.new(0, 4),
			},
			Parent = Wrapper,
		})

		if options.Icon or (options.Prefix and options.Prefix ~= "") then
			local PrefixBox = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.95,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				LayoutOrder = 1,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
				},
				Parent = Bar,
			})
			if options.Icon then
				Interface.NewIcon(options.Icon, {
					Size = UDim2.fromOffset(13, 13),
					IconTransparency = 0.35,
					LayoutOrder = 1,
					Parent = PrefixBox,
				})
			end
			if options.Prefix and options.Prefix ~= "" then
				Interface.New("TextLabel", {
					Text = options.Prefix,
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.4,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 16),
					LayoutOrder = 2,
					Parent = PrefixBox,
				})
			end
		end

		local Box = Interface.New("TextBox", {
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			PlaceholderColor3 = Color3.fromRGB(130, 130, 130),
			PlaceholderText = options.Placeholder or "",
			Size = UDim2.new(0, 40, 1, 0),
			Text = initialValue,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClipsDescendants = true,
			LayoutOrder = 3,
			UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 8) },
			Parent = Bar,
		})
		local flex = Instance.new("UIFlexItem")
		flex.FlexMode = Enum.UIFlexMode.Fill
		flex.Parent = Box
		Language.Watch(Box, function()
			Box.PlaceholderText = Language.Translate(options.Placeholder or "")
		end)

		local ClearBtn = nil
		if options.ClearButton then
			ClearBtn = Interface.New("TextButton", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(24, 32),
				Text = "",
				Visible = initialValue ~= "",
				LayoutOrder = 4,
				Parent = Bar,
			})
			Interface.NewIcon("x", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(12, 12),
				IconTransparency = 0.45,
				Parent = ClearBtn,
			})
			ClearBtn.MouseButton1Click:Connect(function()
				if GroupInput.Locked then
					return
				end
				GroupInput:SetValue("")
			end)
		end

		local ActionButtonLabel = nil
		if options.ButtonText or options.ButtonIcon then
			local ActionButton = Interface.New("TextButton", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.92,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				Text = "",
				LayoutOrder = 6,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
				},
				Parent = Bar,
			})
			if options.ButtonIcon then
				Interface.NewIcon(options.ButtonIcon, {
					Size = UDim2.fromOffset(13, 13),
					IconTransparency = 0.15,
					LayoutOrder = 1,
					Parent = ActionButton,
				})
			end
			if options.ButtonText then
				ActionButtonLabel = Language.New("TextLabel", {
					Text = options.ButtonText,
					TextSize = 12,
					FontFace = SemiBoldInter,
					TextTransparency = 0.1,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 16),
					LayoutOrder = 2,
					Parent = ActionButton,
				})
			end
			ActionButton.MouseEnter:Connect(function()
				Services.TweenService
					:Create(ActionButton, DefaultTweenInfo, { BackgroundTransparency = 0.87 })
					:Play()
			end)
			ActionButton.MouseLeave:Connect(function()
				Services.TweenService
					:Create(ActionButton, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
					:Play()
			end)
			ActionButton.MouseButton1Click:Connect(function()
				if GroupInput.Locked then
					return
				end
				GroupInput.Value = Box.Text
				ConfigStore:Set(flagKey, Box.Text)
				if GroupInput.OnSubmit then
					GroupInput.OnSubmit(Box.Text)
				elseif GroupInput.Callback then
					GroupInput.Callback(Box.Text)
				end
			end)
		end

		function GroupInput:SetValue(newValue: any, silent: boolean?)
			local s = tostring(newValue or "")
			GroupInput.Value = s
			Box.Text = s
			if ClearBtn then
				ClearBtn.Visible = s ~= ""
			end
			ConfigStore:Set(flagKey, s)
			if not silent and GroupInput.Callback then
				GroupInput.Callback(s)
			end
		end
		function GroupInput:GetValue(): string
			return GroupInput.Value
		end
		function GroupInput:SetButtonText(t: string)
			if ActionButtonLabel then
				ActionButtonLabel.Text = tostring(t or "")
			end
		end
		function GroupInput:Reset()
			GroupInput:SetValue(GroupInput.Default)
		end
		function GroupInput:Serialize()
			return GroupInput.Value
		end
		function GroupInput:Deserialize(v)
			if v ~= nil then
				GroupInput:SetValue(tostring(v))
			end
		end

		Box:GetPropertyChangedSignal("Text"):Connect(function()
			GroupInput.Value = Box.Text
			if ClearBtn then
				ClearBtn.Visible = Box.Text ~= ""
			end
		end)
		Box.FocusLost:Connect(function(enterPressed)
			GroupInput:SetValue(Box.Text)
			if enterPressed and GroupInput.OnSubmit then
				GroupInput.OnSubmit(Box.Text)
			end
		end)

		GroupInput.Instance = Wrapper
		AttachElementHelpers(GroupInput, Wrapper, options)
		Flags[flagKey] = GroupInput
		if labelText then
			self:_IndexSearch(labelText, Wrapper)
		end
		return GroupInput
	end
end
