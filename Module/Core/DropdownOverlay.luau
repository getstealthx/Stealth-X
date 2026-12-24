local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Assets = require(script.Parent.Assets)
local Fonts = Assets.Fonts
local Icons = Assets.Icons
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Interface)

local function NormalizeNumberText(Value: string): string
	if Value == "" then
		return ""
	end
	local chars, hasDigits, hasDecimal, signApplied = {}, false, false, false
	for i = 1, #Value do
		local character = Value:sub(i, i)
		local byte = string.byte(character)
		if character == "-" and not signApplied and not hasDigits and not hasDecimal then
			table.insert(chars, character)
			signApplied = true
		elseif character == "." and not hasDecimal then
			table.insert(chars, character)
			hasDecimal = true
			signApplied = true
		elseif byte and byte >= 48 and byte <= 57 then
			table.insert(chars, character)
			hasDigits = true
			signApplied = true
		end
	end
	local normalized = table.concat(chars)
	if normalized == "-" or normalized == "." or normalized == "-." then
		return ""
	end
	return normalized
end

local function CreateDropdownOverlay(MainFrame: GuiObject, WindowRadius: UDim)
	local SemiBold = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
	local Medium = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

	local Root = Interface.New("Frame", {
		Name = "DropdownOverlay",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 4000,
		Parent = MainFrame,
	})
	local Backdrop = Interface.New("TextButton", {
		Name = "Backdrop",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4000,
		UICorner = { CornerRadius = WindowRadius },
		Parent = Root,
	})
	local Panel = Interface.New("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.58, 0, 0.74, 0),
		BackgroundColor3 = Color3.fromRGB(16, 16, 16),
		BackgroundTransparency = 0.14,
		ZIndex = 4001,
		UISizeConstraint = { MinSize = Vector2.new(250, 210), MaxSize = Vector2.new(420, 360) },
		UICorner = { CornerRadius = Radius.Panel },
		UIStroke = {
			Color = Color3.new(1, 1, 1),
			Transparency = 0.88,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		},
		Parent = Root,
	})
	local PanelScale = Interface.New("UIScale", { Scale = 0.95, Parent = Panel })

	local Header = Interface.New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 38),
		ZIndex = 4002,
		UIPadding = { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 10) },
		Parent = Panel,
	})
	Interface.New("Frame", {
		Position = UDim2.fromOffset(0, 38),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.91,
		ZIndex = 4002,
		Parent = Panel,
	})
	local TitleLabel = Interface.New("TextLabel", {
		Text = "Pick an Option",
		TextSize = 14,
		FontFace = SemiBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, -34, 1, 0),
		ZIndex = 4003,
		Parent = Header,
	})
	local CloseBtn = Interface.New("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.95,
		Text = "",
		ZIndex = 4003,
		UICorner = { CornerRadius = UDim.new(0, 7) },
		Parent = Header,
	})
	Interface.NewIcon("x", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		IconTransparency = 0.25,
		ZIndex = 4004,
		Parent = CloseBtn,
	})

	local SearchWrap = Interface.New("Frame", {
		BackgroundColor3 = Color3.fromRGB(10, 10, 10),
		BackgroundTransparency = 0.2,
		Position = UDim2.fromOffset(10, 46),
		Size = UDim2.new(1, -20, 0, 30),
		ZIndex = 4002,
		UICorner = { CornerRadius = UDim.new(0, 8) },
		UIStroke = {
			Color = Color3.new(1, 1, 1),
			Transparency = 0.89,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		},
		UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
		Parent = Panel,
	})
	Interface.NewIcon("search", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(13, 13),
		IconTransparency = 0.45,
		ZIndex = 4003,
		Parent = SearchWrap,
	})
	local SearchBox = Interface.New("TextBox", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 0),
		Size = UDim2.new(1, -20, 1, 0),
		Text = "",
		PlaceholderText = "Search…",
		PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 4003,
		Parent = SearchWrap,
	})

	local List = Interface.New("ScrollingFrame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 84),
		Size = UDim2.new(1, -13, 1, -94),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.fromScale(0, 0),
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 4002,
		UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 4) },
		UIPadding = { PaddingRight = UDim.new(0, 7), PaddingBottom = UDim.new(0, 4) },
		Parent = Panel,
	})

	local Overlay = { IsOpen = false, Panel = Panel }
	local ActiveRefresh: (() -> ())? = nil
	local ActiveRows: { { Frame: TextButton, Label: string, Refresh: () -> () } } = {}

	function Overlay:Close()
		if not self.IsOpen then
			return
		end
		self.IsOpen = false
		ActiveRefresh = nil
		Services.TweenService
			:Create(Backdrop, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
			:Play()
		Services.TweenService
			:Create(PanelScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { Scale = 0.95 })
			:Play()
		task.delay(0.16, function()
			if not self.IsOpen then
				Root.Visible = false
			end
		end)
	end

	Backdrop.MouseButton1Click:Connect(function()
		Overlay:Close()
	end)
	CloseBtn.MouseButton1Click:Connect(function()
		Overlay:Close()
	end)

	SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		local query = SearchBox.Text:lower()
		for _, row in ipairs(ActiveRows) do
			row.Frame.Visible = (query == "" or row.Label:lower():find(query, 1, true) ~= nil)
		end
	end)

	function Overlay:Open(cfg: {
		Title: string,
		Multi: boolean,
		Searchable: boolean,
		SearchPlaceholder: string?,
		Items: { { Text: string, Value: any, Icon: string? } },
		IsSelected: (any) -> boolean,
		OnSelect: (any) -> (),
	})
		for _, child in ipairs(List:GetChildren()) do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(ActiveRows)

		TitleLabel.Text = cfg.Title
		local showSearch = cfg.Searchable ~= false
		SearchWrap.Visible = showSearch
		SearchBox.PlaceholderText = cfg.SearchPlaceholder or "Search…"
		SearchBox.Text = ""
		List.Position = if showSearch then UDim2.fromOffset(10, 84) else UDim2.fromOffset(10, 46)
		List.Size = if showSearch then UDim2.new(1, -13, 1, -94) else UDim2.new(1, -13, 1, -56)
		List.CanvasPosition = Vector2.zero

		local function RefreshAll()
			for _, row in ipairs(ActiveRows) do
				row.Refresh()
			end
		end
		ActiveRefresh = RefreshAll

		for idx, item in ipairs(cfg.Items) do
			local RowBtn = Interface.New("TextButton", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.96,
				Size = UDim2.new(1, 0, 0, 32),
				Text = "",
				LayoutOrder = idx,
				ZIndex = 4003,
				UICorner = { CornerRadius = UDim.new(0, 8) },
				UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
				Parent = List,
			})
			local leftOffset = 0
			if item.Icon and item.Icon ~= "" then
				Interface.NewIcon(NormalizeIcon(item.Icon), {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = UDim2.fromOffset(14, 14),
					IconTransparency = 0.2,
					ZIndex = 4004,
					Parent = RowBtn,
				})
				leftOffset = 22
			end
			local RowLbl = Interface.New("TextLabel", {
				Text = item.Text,
				TextSize = 13,
				FontFace = Medium,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(leftOffset, 0),
				Size = UDim2.new(1, -(leftOffset + 22), 1, 0),
				ZIndex = 4004,
				Parent = RowBtn,
			})
			local Check = Interface.NewIcon("check", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(14, 14),
				IconTransparency = 1,
				ZIndex = 4004,
				Parent = RowBtn,
			})

			local function Refresh()
				local selected = cfg.IsSelected(item.Value)
				RowBtn.BackgroundTransparency = if selected then 0.9 else 0.965
				RowLbl.TextTransparency = if selected then 0 else 0.35
				Icons.SetProperties(Check, { IconTransparency = if selected then 0.05 else 1 })
			end
			Refresh()

			RowBtn.MouseEnter:Connect(function()
				Services.TweenService
					:Create(RowBtn, DefaultTweenInfo, { BackgroundTransparency = 0.87 })
					:Play()
			end)
			RowBtn.MouseLeave:Connect(function()
				local selected = cfg.IsSelected(item.Value)
				Services.TweenService
					:Create(
						RowBtn,
						DefaultTweenInfo,
						{ BackgroundTransparency = if selected then 0.9 else 0.965 }
					)
					:Play()
			end)
			RowBtn.MouseButton1Click:Connect(function()
				if not cfg.Multi then
					Overlay:Close()
				end
				local ok, err = pcall(cfg.OnSelect, item.Value)
				if not ok then
					warn("[StealthxUI Dropdown] Callback error:", err)
				end
				if cfg.Multi then
					RefreshAll()
				end
			end)

			table.insert(ActiveRows, { Frame = RowBtn, Label = item.Text, Refresh = Refresh })
		end

		self.IsOpen = true
		Root.Visible = true
		Backdrop.BackgroundTransparency = 1
		PanelScale.Scale = 0.95
		Services.TweenService
			:Create(Backdrop, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.45 })
			:Play()
		Services.TweenService
			:Create(
				PanelScale,
				TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1 }
			)
			:Play()
	end

	return Overlay
end

return {
	NormalizeNumberText = NormalizeNumberText,
	CreateDropdownOverlay = CreateDropdownOverlay,
}
