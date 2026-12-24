local Runtime = require(script.Parent.Parent.Core.Runtime)
local Radius = Runtime.Radius
local Utilities = require(script.Parent.Parent.Core.Utilities)
local CloneDictionary = Utilities.CloneDictionary
local Interface = require(script.Parent.Parent.Core.Interface)
local DropdownOverlay = require(script.Parent.Parent.Core.DropdownOverlay)
local NormalizeNumberText = DropdownOverlay.NormalizeNumberText

return function(Section, context)
	local ConfigStore = context.ConfigStore
	local Flags = context.Flags
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local CreateElementCard = context.CreateElementCard
	local BindResponsiveCard = context.BindResponsiveCard
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddInput(
		flagName: string,
		Options: {
			Text: string?,
			Title: string?,
			Desc: string?,
			Icon: (string | number)?,
			Type: ("Input" | "Textarea")?,
			MultiLine: boolean?,
			Height: number?,
			Default: any?,
			Placeholder: string?,
			Width: number?,
			NumericOnly: boolean?,
			ClearTextOnFocus: boolean?,
			Callback: ((any) -> ())?,
		}
	)
		local flagKey = self.Prefix .. flagName
		local labelText = Options.Text or Options.Title or "Input"
		local NumericOnly = Options.NumericOnly == true
		local isTextarea = Options.Type == "Textarea" or Options.MultiLine == true

		local function Normalize(v: any): string
			local text = tostring(v or "")
			return if NumericOnly then NormalizeNumberText(text) else text
		end

		local defaultValue = Normalize(Options.Default)
		local initialValue = Normalize(ConfigStore:Get(flagKey, defaultValue))

		local inputControl = {
			Type = "Input",
			Idx = flagKey,
			Default = defaultValue,
			Value = initialValue,
			Callback = Options.Callback,
		}

		local Container, Box
		if isTextarea then
			Container = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.955,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 11),
					PaddingRight = UDim.new(0, 11),
					PaddingTop = UDim.new(0, 9),
					PaddingBottom = UDim.new(0, 10),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 7) },
				Parent = self.Parent,
			})
			local Header = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = Container,
			})
			Language.New("TextLabel", {
				Text = labelText,
				TextSize = 14,
				FontFace = SemiBoldInter,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Parent = Header,
			})
			if Options.Desc and Options.Desc ~= "" then
				Language.New("TextLabel", {
					Text = Options.Desc,
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.45,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Parent = Header,
				})
			end
			Box = Interface.New("TextBox", {
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.58,
				ClearTextOnFocus = Options.ClearTextOnFocus or false,
				MultiLine = true,
				TextWrapped = true,
				PlaceholderColor3 = Color3.fromRGB(130, 130, 130),
				PlaceholderText = Options.Placeholder or "",
				Size = UDim2.new(1, 0, 0, Options.Height or 76),
				Text = initialValue,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				LayoutOrder = 2,
				UICorner = { CornerRadius = UDim.new(0, 8) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 9),
					PaddingRight = UDim.new(0, 9),
					PaddingTop = UDim.new(0, 7),
					PaddingBottom = UDim.new(0, 7),
				},
				Parent = Container,
			})
		else
			local boxWidth = Options.Width or 116
			local InputLeftGroup, _
			Container, _, _, InputLeftGroup = CreateElementCard(self.Parent, {
				Title = labelText,
				Desc = Options.Desc,
				Icon = Options.Icon,
				Clickable = false,
				RightReserve = boxWidth + 8,
			})
			Box = Interface.New("TextBox", {
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.58,
				ClearTextOnFocus = Options.ClearTextOnFocus or false,
				PlaceholderColor3 = Color3.fromRGB(130, 130, 130),
				PlaceholderText = Options.Placeholder or "",
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(boxWidth, 26),
				Text = initialValue,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				UICorner = { CornerRadius = UDim.new(0, 8) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
				Parent = Container,
			})
			BindResponsiveCard(Container, InputLeftGroup, Box, {
				Threshold = boxWidth + 110,
				RightReserve = boxWidth + 8,
				WideSize = UDim2.fromOffset(boxWidth, 26),
				CompactSize = UDim2.new(1, 0, 0, 26),
			})
		end

		local function Sync(value: string, fire: boolean?)
			inputControl.Value = value
			Box.Text = value
			if fire ~= false and inputControl.Callback then
				inputControl.Callback(if NumericOnly then tonumber(value) else value)
			end
		end

		function inputControl:SetValue(newValue: any)
			local prepared = Normalize(newValue)
			ConfigStore:Set(flagKey, prepared)
			Sync(prepared, true)
		end
		function inputControl:Reset()
			inputControl:SetValue(inputControl.Default)
		end
		function inputControl:Serialize()
			return inputControl.Value
		end
		function inputControl:Deserialize(v)
			if v ~= nil then
				inputControl:SetValue(v)
			end
		end

		AttachElementHelpers(inputControl, Container, Options)
		Box.FocusLost:Connect(function()
			inputControl:SetValue(Box.Text)
		end)
		Flags[flagKey] = inputControl
		self:_IndexSearch(labelText, Container)
		return inputControl
	end
	Section.CreateTextBox = Section.AddInput
	function Section:AddTextarea(flagName: string, Options: { [string]: any })
		local copy = CloneDictionary(Options or {})
		copy.Type = "Textarea"
		return self:AddInput(flagName, copy)
	end
end
