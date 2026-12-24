local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local Radius = Runtime.Radius
local TrackConnection = Runtime.TrackConnection
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local Interface = require(script.Parent.Parent.Core.Interface)
local Input = require(script.Parent.Parent.Core.Input)
local InputUtils = Input.InputUtils

return function(Section, context)
	local ColorPickerPopup = context.ColorPickerPopup
	local ConfigStore = context.ConfigStore
	local Flags = context.Flags

	local AttachElementHelpers = context.AttachElementHelpers
	local CreateElementCard = context.CreateElementCard

	local function CreateColorPickerPopup(
		ScreenGui: ScreenGui,
		GetDPIScale,
		ConnectionBucket: { RBXScriptConnection }
	)
		local State = {
			ActiveAnchor = nil,
			OnChanged = nil,
			H = 0,
			S = 1,
			V = 1,
			DraggingSV = false,
			DraggingHue = false,
		}

		local Popup = Interface.New("Frame", {
			BackgroundColor3 = Color3.fromRGB(14, 14, 14),
			BackgroundTransparency = 0.16,
			Size = UDim2.fromOffset(214, 188),
			Visible = false,
			ZIndex = 9500,
			UICorner = { CornerRadius = Radius.Panel },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 10),
			},
			Parent = ScreenGui,
		})
		local PopupScale = Interface.New("UIScale", {
			Scale = 1,
			Parent = Popup,
		})

		local SVBox = Interface.New("TextButton", {
			Text = "",
			BackgroundColor3 = Color3.fromHSV(0, 1, 1),
			Size = UDim2.fromOffset(162, 132),
			Position = UDim2.fromOffset(0, 0),
			ZIndex = 9501,
			ClipsDescendants = true,
			UICorner = { CornerRadius = Radius.Control },
			Parent = Popup,
		})
		Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 9502,
			UICorner = { CornerRadius = Radius.Control },
			UIGradient = { Transparency = NumberSequence.new(0, 1), Rotation = 0 },
			Parent = SVBox,
		})
		Interface.New("Frame", {
			BackgroundColor3 = Color3.new(0, 0, 0),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 9503,
			UICorner = { CornerRadius = Radius.Control },
			UIGradient = { Transparency = NumberSequence.new(1, 0), Rotation = 90 },
			Parent = SVBox,
		})
		local SVCursor = Interface.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Size = UDim2.fromOffset(10, 10),
			Position = UDim2.fromScale(1, 0),
			ZIndex = 9505,
			UICorner = { CornerRadius = Radius.Pill },
			UIStroke = { Color = Color3.new(0, 0, 0), Thickness = 1.5 },
			Parent = SVBox,
		})

		local HueBar = Interface.New("TextButton", {
			Text = "",
			BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(22, 132),
			ZIndex = 9501,
			UICorner = { CornerRadius = Radius.Control },
			UIGradient = {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0.000, Color3.fromRGB(255, 0, 0)),
					ColorSequenceKeypoint.new(0.167, Color3.fromRGB(255, 255, 0)),
					ColorSequenceKeypoint.new(0.333, Color3.fromRGB(0, 255, 0)),
					ColorSequenceKeypoint.new(0.500, Color3.fromRGB(0, 255, 255)),
					ColorSequenceKeypoint.new(0.667, Color3.fromRGB(0, 0, 255)),
					ColorSequenceKeypoint.new(0.833, Color3.fromRGB(255, 0, 255)),
					ColorSequenceKeypoint.new(1.000, Color3.fromRGB(255, 0, 0)),
				}),
			},
			Parent = Popup,
		})
		local HueCursor = Interface.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Size = UDim2.new(1, 2, 0, 5),
			Position = UDim2.fromScale(0.5, 0),
			ZIndex = 9505,
			UICorner = { CornerRadius = Radius.Pill },
			UIStroke = { Color = Color3.new(0, 0, 0), Thickness = 1 },
			Parent = HueBar,
		})

		local BottomRow = Interface.New("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 26),
			ZIndex = 9501,
			Parent = Popup,
		})
		local Preview = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			Size = UDim2.fromOffset(26, 26),
			ZIndex = 9502,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = { Color = Color3.fromRGB(35, 35, 35), Thickness = 1 },
			Parent = BottomRow,
		})
		local HexBox = Interface.New("TextBox", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(1, -34, 1, 0),
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.55,
			Text = "#FFFFFF",
			PlaceholderText = "#RRGGBB",
			PlaceholderColor3 = Color3.fromRGB(110, 110, 110),
			TextSize = 13,
			FontFace = Fonts.Mono,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 9502,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
			Parent = BottomRow,
		})

		local function RefreshVisual(fireCallback: boolean)
			local color = Color3.fromHSV(State.H, State.S, State.V)
			SVBox.BackgroundColor3 = Color3.fromHSV(State.H, 1, 1)
			SVCursor.Position = UDim2.fromScale(State.S, 1 - State.V)
			HueCursor.Position = UDim2.fromScale(0.5, State.H)
			Preview.BackgroundColor3 = color
			if not HexBox:IsFocused() then
				HexBox.Text = "#" .. color:ToHex():upper()
			end
			if fireCallback and State.OnChanged then
				State.OnChanged(color)
			end
		end

		local function UpdateSV(position: Vector3)
			local relX =
				math.clamp((position.X - SVBox.AbsolutePosition.X) / math.max(1, SVBox.AbsoluteSize.X), 0, 1)
			local relY =
				math.clamp((position.Y - SVBox.AbsolutePosition.Y) / math.max(1, SVBox.AbsoluteSize.Y), 0, 1)
			State.S = relX
			State.V = 1 - relY
			RefreshVisual(true)
		end

		local function UpdateHue(position: Vector3)
			local relY = math.clamp(
				(position.Y - HueBar.AbsolutePosition.Y) / math.max(1, HueBar.AbsoluteSize.Y),
				0,
				1
			)
			State.H = relY
			RefreshVisual(true)
		end

		local dragConnection: RBXScriptConnection? = nil
		local releaseConnection: RBXScriptConnection? = nil

		local function StopColorDrag()
			State.DraggingSV = false
			State.DraggingHue = false
			if dragConnection then
				dragConnection:Disconnect()
				dragConnection = nil
			end
			if releaseConnection then
				releaseConnection:Disconnect()
				releaseConnection = nil
			end
		end

		local function StartColorDrag()
			if not dragConnection then
				dragConnection = TrackConnection(
					Services.UserInputService.InputChanged:Connect(function(inputObject)
						if not InputUtils.IsMoveInput(inputObject) then
							return
						end
						if State.DraggingSV then
							UpdateSV(inputObject.Position)
						elseif State.DraggingHue then
							UpdateHue(inputObject.Position)
						end
					end),
					ConnectionBucket
				)
			end
			if not releaseConnection then
				releaseConnection = TrackConnection(
					Services.UserInputService.InputEnded:Connect(function(inputObject)
						if
							inputObject.UserInputType == Enum.UserInputType.MouseButton1
							or inputObject.UserInputType == Enum.UserInputType.Touch
						then
							StopColorDrag()
						end
					end),
					ConnectionBucket
				)
			end
		end

		SVBox.InputBegan:Connect(function(inputObject)
			if InputUtils.IsClickInput(inputObject) then
				State.DraggingSV = true
				StartColorDrag()
				UpdateSV(inputObject.Position)
			end
		end)
		HueBar.InputBegan:Connect(function(inputObject)
			if InputUtils.IsClickInput(inputObject) then
				State.DraggingHue = true
				StartColorDrag()
				UpdateHue(inputObject.Position)
			end
		end)

		HexBox.FocusLost:Connect(function()
			local cleaned = HexBox.Text:gsub("#", ""):gsub("%s+", "")
			if #cleaned == 6 then
				local ok, color = pcall(Color3.fromHex, cleaned)
				if ok and color then
					State.H, State.S, State.V = color:ToHSV()
					RefreshVisual(true)
					return
				end
			end
			RefreshVisual(false)
		end)

		local Controller = {}
		function Controller:Close()
			StopColorDrag()
			Popup.Visible = false
			State.ActiveAnchor = nil
			State.OnChanged = nil
		end

		function Controller:Toggle(Anchor: GuiObject, CurrentColor: Color3, OnChanged: (Color3) -> ())
			if Popup.Visible and State.ActiveAnchor == Anchor then
				self:Close()
				return
			end
			State.ActiveAnchor = Anchor
			State.OnChanged = OnChanged
			State.H, State.S, State.V = CurrentColor:ToHSV()
			RefreshVisual(false)

			local dpi = math.max(0.1, GetDPIScale())
			PopupScale.Scale = dpi
			local viewSize = ScreenGui.AbsoluteSize
			local popupW = 214 * dpi
			local popupH = 188 * dpi
			local anchorPos = Anchor.AbsolutePosition - InputUtils.GetLocalOrigin(ScreenGui)
			local posX = anchorPos.X + Anchor.AbsoluteSize.X - popupW
			local posY = anchorPos.Y + Anchor.AbsoluteSize.Y + 6
			if posY + popupH > viewSize.Y - 8 and (anchorPos.Y - popupH - 6) >= 8 then
				posY = anchorPos.Y - popupH - 6
			end
			posX = math.clamp(posX, 8, math.max(8, viewSize.X - popupW - 8))
			posY = math.clamp(posY, 8, math.max(8, viewSize.Y - popupH - 8))
			Popup.Position = UDim2.fromOffset(posX, posY)
			Popup.Visible = true
		end

		TrackConnection(
			Services.UserInputService.InputBegan:Connect(function(inputObject)
				if not Popup.Visible or not InputUtils.IsClickInput(inputObject) then
					return
				end
				local overPopup = InputUtils.IsMouseOverFrame(Popup, inputObject.Position)
				local overAnchor = State.ActiveAnchor
					and State.ActiveAnchor.Parent ~= nil
					and InputUtils.IsMouseOverFrame(State.ActiveAnchor, inputObject.Position)
				if not overPopup and not overAnchor then
					Controller:Close()
				end
			end),
			ConnectionBucket
		)

		Controller.Popup = Popup
		return Controller
	end

	function Section:AddColorPicker(
		flagName: string,
		Options: {
			Text: string?,
			Title: string?,
			Desc: string?,
			Icon: (string | number)?,
			Default: Color3?,
			Callback: ((Color3) -> ())?,
		}
	)
		local flagKey = self.Prefix .. flagName
		local labelText = Options.Text or Options.Title or "Color"
		local defaultColor = Options.Default or Color3.fromRGB(255, 255, 255)
		local saved = ConfigStore:Get(flagKey, nil)
		local initialColor = defaultColor
		if type(saved) == "string" then
			local ok, c = pcall(Color3.fromHex, saved)
			if ok and c then
				initialColor = c
			end
		end

		local Picker = {
			Type = "ColorPicker",
			Idx = flagKey,
			Default = defaultColor,
			Value = initialColor,
			Callback = Options.Callback,
		}

		local Row = CreateElementCard(self.Parent, {
			Title = labelText,
			Desc = Options.Desc,
			Icon = Options.Icon,
			Clickable = true,
			RightReserve = 46,
		})
		local Swatch = Interface.New("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(38, 22),
			BackgroundColor3 = initialColor,
			UICorner = { CornerRadius = UDim.new(0, 7) },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.82,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = Row,
		})

		function Picker:SetValue(newCol: Color3)
			Picker.Value = newCol
			Swatch.BackgroundColor3 = newCol
			ConfigStore:Set(flagKey, newCol:ToHex())
			if Picker.Callback then
				Picker.Callback(newCol)
			end
		end
		function Picker:Reset()
			Picker:SetValue(Picker.Default)
		end
		function Picker:Serialize()
			return Picker.Value:ToHex()
		end
		function Picker:Deserialize(v)
			if type(v) == "string" then
				local ok, c = pcall(Color3.fromHex, v)
				if ok and c then
					Picker:SetValue(c)
				end
			end
		end

		Row.MouseButton1Click:Connect(function()
			ColorPickerPopup:Get(CreateColorPickerPopup):Toggle(Swatch, Picker.Value, function(color)
				Picker:SetValue(color)
			end)
		end)

		AttachElementHelpers(Picker, Row, Options)
		Flags[flagKey] = Picker
		self:_IndexSearch(labelText, Row)
		return Picker
	end
end
