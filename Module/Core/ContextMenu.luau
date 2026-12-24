local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local TrackConnection = Runtime.TrackConnection
local Interface = require(script.Parent.Interface)
local Input = require(script.Parent.Input)
local InputUtils = Input.InputUtils

local function CreateContextMenuController(
	Parent: Instance,
	Options: {
		GetDPIScale: (() -> number)?,
		Connections: { RBXScriptConnection },
	}
)
	local Controller = {
		CurrentContext = nil,
		GetDPIScale = Options.GetDPIScale or function()
			return 1
		end,
		TweenInfo = DefaultTweenInfo,
	}

	Controller.Frame = Interface.New("ScrollingFrame", {
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(14, 14, 14),
		BackgroundTransparency = 0.16,
		CanvasSize = UDim2.fromScale(0, 0),
		ScrollBarThickness = 0,
		ScrollBarImageTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollingEnabled = false,
		Size = UDim2.fromOffset(170, 0),
		ZIndex = 10000,
		Visible = false,
		UICorner = { CornerRadius = Radius.Panel },
		UIListLayout = {
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			Padding = UDim.new(0, 2),
		},
		UIPadding = {
			PaddingLeft = UDim.new(0, 4),
			PaddingRight = UDim.new(0, 7),
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 4),
		},
		UIStroke = {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Color3.new(1, 1, 1),
			Transparency = 0.88,
			Thickness = 1,
		},
		UISizeConstraint = { MaxSize = Vector2.new(100000, 100000) },
		Parent = Parent,
	})
	local MenuScale = Interface.New("UIScale", {
		Scale = 1,
		Parent = Controller.Frame,
	})

	TrackConnection(
		Services.UserInputService.InputBegan:Connect(function(InputObject: InputObject)
			if not InputUtils.IsClickInput(InputObject) then
				return
			end
			local Current = Controller.CurrentContext
			if not Current then
				return
			end
			local Anchor = Current.Anchor or Current.Parent
			local OverAnchor = Anchor.Parent ~= nil
				and InputUtils.IsMouseOverFrame(Anchor, InputObject.Position)
			if not (InputUtils.IsMouseOverFrame(Controller.Frame, InputObject.Position) or OverAnchor) then
				Current:Close()
			end
		end),
		Options.Connections
	)

	function Controller:Create(
		AnchorParent: GuiObject,
		MenuOptions: { any },
		MouseAtCursor: boolean?,
		DisplayOpts: {
			MaxHeight: number?,
			Searchable: boolean?,
			SearchPlaceholder: string?,
			MinWidth: number?,
			CompactWidth: number?,
		}?
	)
		local ContextData = {
			Parent = AnchorParent,
			Anchor = AnchorParent,
			Options = {},
			Owner = self,
			MouseOnCursorPosition = MouseAtCursor,
			DisplayOptions = DisplayOpts or {},
		}

		local SearchBox: TextBox? = nil
		if ContextData.DisplayOptions.Searchable then
			SearchBox = Interface.New("TextBox", {
				Name = "DropdownSearch",
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.35,
				PlaceholderColor3 = Color3.fromRGB(125, 125, 130),
				PlaceholderText = ContextData.DisplayOptions.SearchPlaceholder or "Search…",
				Text = "",
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, 0, 0, 26),
				LayoutOrder = -100,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.89,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
			})
			SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
				local q = (SearchBox :: TextBox).Text:lower()
				for Object, Data in pairs(ContextData.Options) do
					local rawText =
						tostring(if type(Data.Text) == "function" then Data.Text() else (Data.Text or ""))
					Object.Visible = (q == "" or rawText:lower():find(q, 1, true) ~= nil)
				end
			end)
		end

		local compact = ContextData.DisplayOptions.CompactWidth ~= nil
		local function Build(Items)
			for Order, Data in pairs(Items) do
				local Btn = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 1,
					LayoutOrder = Order,
					Size = UDim2.new(1, 0, 0, 30),
					Text = "",
					UICorner = { CornerRadius = Radius.Control },
					UIPadding = {
						PaddingBottom = UDim.new(0, if compact then 7 else 6),
						PaddingTop = UDim.new(0, if compact then 7 else 6),
						PaddingLeft = UDim.new(0, 8),
						PaddingRight = UDim.new(0, if compact then 8 else 10),
					},
				})

				local iconVal = if type(Data.Icon) == "function" then Data.Icon() else Data.Icon
				local ItemIcon = Interface.NewIcon(iconVal or "", {
					Size = UDim2.fromScale(1, 1),
					SizeConstraint = Enum.SizeConstraint.RelativeYY,
					Visible = Data.Icon ~= nil,
					Parent = Btn,
				})

				local textVal = if type(Data.Text) == "function" then Data.Text() else Data.Text
				local ItemText = Interface.New("TextLabel", {
					Position = UDim2.fromOffset(if Data.Icon == nil then 0 else 24, 0),
					Size = UDim2.new(1, if Data.Icon == nil then 0 else -24, 1, 0),
					Text = tostring(textVal or ""),
					TextSize = 14,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = Btn,
				})

				local function ApplyTextProps()
					if Data.TextProperties then
						local p = if type(Data.TextProperties) == "function"
							then Data.TextProperties()
							else Data.TextProperties
						for k, v in pairs(p) do
							(ItemText :: any)[k] = v
						end
					end
				end
				ApplyTextProps()

				Btn.MouseEnter:Connect(function()
					Services.TweenService:Create(Btn, self.TweenInfo, { BackgroundTransparency = 0.9 }):Play()
				end)
				Btn.MouseLeave:Connect(function()
					Services.TweenService:Create(Btn, self.TweenInfo, { BackgroundTransparency = 1 }):Play()
				end)
				Btn.MouseButton1Click:Connect(function()
					Btn.BackgroundTransparency = 1
					if Data.Callback then
						Data.Callback()
					end
					if Data.CloseOnClick ~= false then
						ContextData.Close()
					else
						for _, opt in pairs(ContextData.Options) do
							opt:Display()
						end
					end
				end)

				function Data:Display()
					if type(Data.Text) == "function" then
						ItemText.Text = tostring(Data.Text())
					end
					if type(Data.Icon) == "function" then
						ItemIcon = Interface.SetIcon(ItemIcon, Data.Icon())
					end
					ApplyTextProps()
				end

				ContextData.Options[Btn] = Data
			end
		end

		function ContextData.Open(InputPos: Vector2?, Anchor: GuiObject?)
			local Owner = ContextData.Owner
			if Owner.CurrentContext then
				Owner.CurrentContext.Close()
			end
			Owner.CurrentContext = ContextData
			ContextData.Anchor = Anchor or AnchorParent
			Owner.Frame.CanvasPosition = Vector2.zero

			local MaxHeight = ContextData.DisplayOptions.MaxHeight
			local dpi = math.max(0.1, Owner.GetDPIScale())
			MenuScale.Scale = dpi
			local anchorUnscaledW = if ContextData.Anchor
				then (ContextData.Anchor.AbsoluteSize.X / dpi)
				else 170
			local minMenuW = ContextData.DisplayOptions.MinWidth or 170
			local fixedWidth = math.clamp(math.floor(math.max(anchorUnscaledW, minMenuW)), minMenuW, 260)
			-- The shared frame must restore standard dropdown insets on the next open.
			local padding = Owner.Frame.UIPadding
			padding.PaddingRight = if compact then padding.PaddingLeft else UDim.new(0, 7)
			if compact then
				local available = math.max(1, math.floor((Parent.AbsoluteSize.X - 16) / dpi))
				fixedWidth = math.clamp(ContextData.DisplayOptions.CompactWidth, 1, available)
			end
			Owner.Frame.AutomaticSize = if MaxHeight then Enum.AutomaticSize.None else Enum.AutomaticSize.Y
			Owner.Frame.Size = UDim2.fromOffset(fixedWidth, 0)

			local ContentHeight = Owner.Frame.UIPadding.PaddingTop.Offset
				+ Owner.Frame.UIPadding.PaddingBottom.Offset
			local visibleCount = 0
			if SearchBox then
				SearchBox.Text = ""
				SearchBox.Size = UDim2.new(1, 0, 0, 26)
				SearchBox.Parent = Owner.Frame
				ContentHeight += SearchBox.Size.Y.Offset
				visibleCount += 1
			end
			for Object, Data in pairs(ContextData.Options) do
				if Data.Condition and not Data.Condition() then
					continue
				end
				Object.Visible = true
				Object.Parent = Owner.Frame
				ContentHeight += Object.Size.Y.Offset
				visibleCount += 1
				Data:Display()
			end
			if visibleCount > 1 then
				ContentHeight += (visibleCount - 1) * 2
			end

			local menuHeight = if MaxHeight then math.min(ContentHeight, MaxHeight) else ContentHeight
			if MaxHeight then
				Owner.Frame.ScrollingEnabled = ContentHeight > MaxHeight
				Owner.Frame.Size = UDim2.fromOffset(fixedWidth, menuHeight)
			else
				Owner.Frame.ScrollingEnabled = false
				Owner.Frame.Size = UDim2.fromOffset(fixedWidth, 0)
			end

			local renderedW = fixedWidth * dpi
			local renderedH = menuHeight * dpi
			local viewSize = if Parent:IsA("GuiBase2d") then Parent.AbsoluteSize else Vector2.new(1920, 1080)
			local posX: number
			local posY: number
			local origin = InputUtils.GetLocalOrigin(Parent)
			if ContextData.MouseOnCursorPosition then
				local cursor = InputPos
				if not cursor then
					local inset = Services.GuiService:GetGuiInset()
					cursor = Services.UserInputService:GetMouseLocation() - inset
				end
				posX = cursor.X - origin.X
				posY = cursor.Y - origin.Y
			else
				local anchorPos = ContextData.Anchor.AbsolutePosition - origin
				local anchorSize = ContextData.Anchor.AbsoluteSize
				posX = anchorPos.X + anchorSize.X - renderedW
				posY = anchorPos.Y + anchorSize.Y + 4
				if posY + renderedH > viewSize.Y - 8 and (anchorPos.Y - renderedH - 4) >= 8 then
					posY = anchorPos.Y - renderedH - 4
				end
			end
			posX = math.clamp(posX, 8, math.max(8, viewSize.X - renderedW - 8))
			posY = math.clamp(posY, 8, math.max(8, viewSize.Y - renderedH - 8))
			Owner.Frame.Position = UDim2.fromOffset(posX, posY)
			Owner.Frame.Visible = true
		end

		function ContextData.Close()
			if ContextData.Owner.CurrentContext ~= ContextData then
				return
			end
			ContextData.Owner.Frame.Visible = false
			if SearchBox then
				SearchBox.Parent = nil
			end
			for Object in pairs(ContextData.Options) do
				Object.Parent = nil
			end
			ContextData.Anchor = AnchorParent
			ContextData.Owner.CurrentContext = nil
		end

		function ContextData.Toggle()
			if ContextData.Owner.CurrentContext == ContextData then
				ContextData.Close()
			else
				ContextData.Open()
			end
		end

		function ContextData:SetOptions(NewOptions)
			for Object in pairs(self.Options) do
				Object:Destroy()
			end
			table.clear(self.Options)
			Build(NewOptions)
		end

		Build(MenuOptions)
		return ContextData
	end

	return Controller
end

return CreateContextMenuController
