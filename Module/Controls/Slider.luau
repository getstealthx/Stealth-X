local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local TrackConnection = Runtime.TrackConnection
local Interface = require(script.Parent.Parent.Core.Interface)
local Input = require(script.Parent.Parent.Core.Input)
local InputUtils = Input.InputUtils
local DropdownOverlay = require(script.Parent.Parent.Core.DropdownOverlay)
local NormalizeNumberText = DropdownOverlay.NormalizeNumberText

return function(Section, context)
	local ConfigStore = context.ConfigStore
	local Flags = context.Flags
	local ConnectionBucket = context.ConnectionBucket
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddSlider(
		flagName: string,
		Options: {
			Text: string?,
			Title: string?,
			Desc: string?,
			Icon: (string | number)?,
			Min: number,
			Max: number,
			Default: number?,
			Rounding: number?,
			Suffix: string?,
			Callback: ((number) -> ())?,
		}
	)
		local flagKey = self.Prefix .. flagName
		local labelText = Options.Text or Options.Title or "Value"
		local Min = Options.Min or 0
		local Max = Options.Max or 100
		local Rounding = Options.Rounding or 0
		local Suffix = Options.Suffix or ""
		local defaultValue = math.clamp(Options.Default or Min, Min, Max)
		local initialValue =
			math.clamp(tonumber(ConfigStore:Get(flagKey, defaultValue)) or defaultValue, Min, Max)

		local Slider = { Type = "Slider", Idx = flagKey, Default = defaultValue, Value = initialValue }

		local hasDesc = Options.Desc ~= nil and Options.Desc ~= ""
		local Container = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.955,
			Size = if hasDesc then UDim2.fromScale(1, 0) else UDim2.new(1, 0, 0, 40),
			AutomaticSize = if hasDesc then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.91,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = self.Parent,
		})
		local ContainerPad = Interface.New("UIPadding", {
			PaddingLeft = UDim.new(0, 11),
			PaddingRight = UDim.new(0, 12),
			PaddingTop = UDim.new(0, if hasDesc then 9 else 0),
			PaddingBottom = UDim.new(0, if hasDesc then 9 else 0),
			Parent = Container,
		})

		local TopRow = Interface.New("Frame", {
			Name = "SliderTopRow",
			BackgroundTransparency = 1,
			AnchorPoint = if hasDesc then Vector2.new(0, 0) else Vector2.new(0, 0.5),
			Position = if hasDesc then UDim2.fromOffset(0, 0) else UDim2.fromScale(0, 0.5),
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
			Parent = Container,
		})

		local TitleStack = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -174, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
			Parent = TopRow,
		})
		Language.New("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = labelText,
			TextSize = 14,
			FontFace = SemiBoldInter,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = TitleStack,
		})
		if hasDesc then
			Language.New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = Options.Desc,
				TextSize = 12,
				FontFace = MediumInter,
				TextTransparency = 0.45,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = TitleStack,
			})
		end

		local RightControls = Interface.New("Frame", {
			Name = "SliderControls",
			BackgroundTransparency = 1,
			AnchorPoint = if hasDesc then Vector2.new(1, 0) else Vector2.new(1, 0.5),
			Position = if hasDesc then UDim2.new(1, 0, 0, 2) else UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(166, 28),
			LayoutOrder = 2,
			Parent = Container,
		})

		local ValueBox = Interface.New("TextBox", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -118, 0.5, 0),
			Size = UDim2.fromOffset(48, 22),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Text = tostring(initialValue) .. Suffix,
			TextSize = 12,
			FontFace = SemiBoldInter,
			TextColor3 = Color3.fromRGB(235, 235, 238),
			TextXAlignment = Enum.TextXAlignment.Right,
			ClearTextOnFocus = false,
			UICorner = { CornerRadius = UDim.new(0, 5) },
			Parent = RightControls,
		})

		local Track = Interface.New("Frame", {
			Name = "SliderFrame",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -4, 0.5, 0),
			Size = UDim2.fromOffset(104, 3),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.80,
			UICorner = { CornerRadius = Radius.Pill },
			Parent = RightControls,
		})
		local Fill = Interface.New("Frame", {
			Name = "SliderDraggable",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = Color3.fromRGB(240, 240, 240),
			UICorner = { CornerRadius = Radius.Pill },
			Parent = Track,
		})
		local Thumb = Interface.New("Frame", {
			Name = "SliderCircle",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(8, 8),
			BackgroundColor3 = Color3.new(1, 1, 1),
			ZIndex = 2,
			UICorner = { CornerRadius = Radius.Pill },
			UIStroke = { Color = Color3.new(1, 1, 1), Transparency = 0.25, Thickness = 1 },
			Parent = Fill,
		})

		local TrackHitbox = Interface.New("TextButton", {
			Name = "SliderHitbox",
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 1, 0.5, 0),
			Size = UDim2.fromOffset(114, 28),
			Active = true,
			ZIndex = 3,
			Parent = RightControls,
		})

		local sliderStackLayout: UIListLayout? = nil
		local sliderLastCompact: boolean? = nil
		local function UpdateSliderResponsive()
			local availableWidth = Container.AbsoluteSize.X
			if availableWidth <= 0 then
				return
			end
			local isCompact = availableWidth < 255
			if isCompact == sliderLastCompact then
				return
			end
			sliderLastCompact = isCompact
			if isCompact then
				Container.Size = UDim2.fromScale(1, 0)
				Container.AutomaticSize = Enum.AutomaticSize.Y
				ContainerPad.PaddingTop = UDim.new(0, 9)
				ContainerPad.PaddingBottom = UDim.new(0, 8)
				if not sliderStackLayout then
					sliderStackLayout = Interface.New("UIListLayout", {
						FillDirection = Enum.FillDirection.Vertical,
						Padding = UDim.new(0, 4),
						SortOrder = Enum.SortOrder.LayoutOrder,
						Parent = Container,
					})
				end
				TopRow.AnchorPoint = Vector2.new(0, 0)
				TopRow.Position = UDim2.fromOffset(0, 0)
				TitleStack.Size = UDim2.new(1, -56, 0, 0)
				ValueBox.Parent = TopRow
				ValueBox.AnchorPoint = Vector2.new(1, 0)
				ValueBox.Position = UDim2.new(1, 0, 0, -2)
				RightControls.AnchorPoint = Vector2.new(0, 0)
				RightControls.Position = UDim2.fromOffset(0, 0)
				RightControls.Size = UDim2.new(1, 0, 0, 22)
				Track.AnchorPoint = Vector2.new(0, 0.5)
				Track.Position = UDim2.new(0, 4, 0.5, 0)
				Track.Size = UDim2.new(1, -8, 0, 3)
				TrackHitbox.AnchorPoint = Vector2.new(0, 0.5)
				TrackHitbox.Position = UDim2.fromScale(0, 0.5)
				TrackHitbox.Size = UDim2.new(1, 0, 0, 24)
			else
				if sliderStackLayout then
					sliderStackLayout:Destroy()
					sliderStackLayout = nil
				end
				Container.Size = if hasDesc then UDim2.fromScale(1, 0) else UDim2.new(1, 0, 0, 40)
				Container.AutomaticSize = if hasDesc then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
				ContainerPad.PaddingTop = UDim.new(0, if hasDesc then 9 else 0)
				ContainerPad.PaddingBottom = UDim.new(0, if hasDesc then 9 else 0)
				TopRow.AnchorPoint = if hasDesc then Vector2.new(0, 0) else Vector2.new(0, 0.5)
				TopRow.Position = if hasDesc then UDim2.fromOffset(0, 0) else UDim2.fromScale(0, 0.5)
				TitleStack.Size = UDim2.new(1, -174, 0, 0)
				ValueBox.Parent = RightControls
				ValueBox.AnchorPoint = Vector2.new(1, 0.5)
				ValueBox.Position = UDim2.new(1, -118, 0.5, 0)
				RightControls.AnchorPoint = if hasDesc then Vector2.new(1, 0) else Vector2.new(1, 0.5)
				RightControls.Position = if hasDesc then UDim2.new(1, 0, 0, 2) else UDim2.fromScale(1, 0.5)
				RightControls.Size = UDim2.fromOffset(166, 28)
				Track.AnchorPoint = Vector2.new(1, 0.5)
				Track.Position = UDim2.new(1, -4, 0.5, 0)
				Track.Size = UDim2.fromOffset(104, 3)
				TrackHitbox.AnchorPoint = Vector2.new(1, 0.5)
				TrackHitbox.Position = UDim2.new(1, 1, 0.5, 0)
				TrackHitbox.Size = UDim2.fromOffset(114, 28)
			end
		end
		Container:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateSliderResponsive)
		task.defer(UpdateSliderResponsive)

		local SLIDER_FILL_TWEEN = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local SLIDER_CIRCLE_TWEEN = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		local function Round(n: number): number
			local mult = 10 ^ Rounding
			return math.floor(n * mult + 0.5) / mult
		end

		local function Apply(value: number, fire: boolean?, dragging: boolean?)
			value = Round(math.clamp(value, Min, Max))
			local changed = value ~= Slider.Value
			local fraction = if Max == Min then 0 else (value - Min) / (Max - Min)
			Slider.Value = value
			local targetFill = UDim2.fromScale(fraction, 1)
			if dragging then
				Fill.Size = targetFill
			else
				Services.TweenService:Create(Fill, SLIDER_FILL_TWEEN, { Size = targetFill }):Play()
			end
			if not ValueBox:IsFocused() then
				ValueBox.Text = tostring(value) .. Suffix
			end
			if fire ~= false and changed then
				ConfigStore:Set(flagKey, value)
				if Options.Callback then
					Options.Callback(value)
				end
			end
		end

		ValueBox.Focused:Connect(function()
			ValueBox.Text = tostring(Slider.Value)
			ValueBox.TextXAlignment = Enum.TextXAlignment.Center
			Services.TweenService:Create(ValueBox, DefaultTweenInfo, { BackgroundTransparency = 0.90 }):Play()
		end)
		ValueBox.FocusLost:Connect(function()
			ValueBox.TextXAlignment = Enum.TextXAlignment.Right
			Services.TweenService:Create(ValueBox, DefaultTweenInfo, { BackgroundTransparency = 1 }):Play()
			local parsed = tonumber(NormalizeNumberText(ValueBox.Text))
			if parsed then
				Apply(parsed, true, false)
			else
				ValueBox.Text = tostring(Slider.Value) .. Suffix
			end
		end)

		local sliding = false
		local hovering = false
		local activeInput: InputObject? = nil
		local changeConnection: RBXScriptConnection? = nil
		local dragConnection: RBXScriptConnection? = nil
		local releaseConnection: RBXScriptConnection? = nil
		local lockedScroll: ScrollingFrame? = nil

		local function UpdateThumbVisual()
			Services.TweenService
				:Create(Thumb, SLIDER_CIRCLE_TWEEN, {
					Size = if sliding
						then UDim2.fromOffset(14, 14)
						elseif hovering then UDim2.fromOffset(11, 11)
						else UDim2.fromOffset(8, 8),
				})
				:Play()
		end

		local function StopSliding()
			if not sliding then
				return
			end
			sliding = false
			activeInput = nil
			if changeConnection then
				changeConnection:Disconnect()
				changeConnection = nil
			end
			if dragConnection then
				dragConnection:Disconnect()
				dragConnection = nil
			end
			if releaseConnection then
				releaseConnection:Disconnect()
				releaseConnection = nil
			end
			if lockedScroll and lockedScroll.Parent then
				lockedScroll.ScrollingEnabled = true
			end
			lockedScroll = nil
			UpdateThumbVisual()
		end

		local function UpdateFromX(x: number)
			local relativePosition =
				math.clamp((x - Track.AbsolutePosition.X) / math.max(1, Track.AbsoluteSize.X), 0, 1)
			Apply(Min + (Max - Min) * relativePosition, true, true)
		end

		TrackHitbox.MouseEnter:Connect(function()
			hovering = true
			UpdateThumbVisual()
		end)
		TrackHitbox.MouseLeave:Connect(function()
			hovering = false
			UpdateThumbVisual()
		end)

		TrackHitbox.InputBegan:Connect(function(inputObject)
			if not InputUtils.IsClickInput(inputObject) then
				return
			end
			sliding = true
			activeInput = inputObject
			-- Keep touch drags on the slider from scrolling the page.
			if inputObject.UserInputType == Enum.UserInputType.Touch then
				local scrollContainer = Container:FindFirstAncestorOfClass("ScrollingFrame")
				if scrollContainer and scrollContainer.ScrollingEnabled then
					lockedScroll = scrollContainer
					scrollContainer.ScrollingEnabled = false
				end
			end
			if changeConnection then
				changeConnection:Disconnect()
			end
			changeConnection = inputObject.Changed:Connect(function()
				if
					inputObject.UserInputState == Enum.UserInputState.End
					or inputObject.UserInputState == Enum.UserInputState.Cancel
				then
					StopSliding()
				end
			end)
			if not dragConnection then
				dragConnection = TrackConnection(
					Services.UserInputService.InputChanged:Connect(function(moveInp)
						if not sliding then
							return
						end
						if
							moveInp.UserInputType == Enum.UserInputType.MouseMovement
							or (
								moveInp.UserInputType == Enum.UserInputType.Touch
								and (activeInput == nil or moveInp == activeInput)
							)
						then
							UpdateFromX(moveInp.Position.X)
						end
					end),
					ConnectionBucket
				)
			end
			if not releaseConnection then
				releaseConnection = TrackConnection(
					Services.UserInputService.InputEnded:Connect(function(endInp)
						if not sliding then
							return
						end
						if
							endInp == activeInput
							or endInp.UserInputType == Enum.UserInputType.MouseButton1
						then
							StopSliding()
						end
					end),
					ConnectionBucket
				)
			end
			UpdateThumbVisual()
			UpdateFromX(inputObject.Position.X)
		end)

		function Slider:SetValue(v: number)
			Apply(v, true)
		end
		function Slider:Reset()
			Apply(Slider.Default, true)
		end
		function Slider:Serialize()
			return Slider.Value
		end
		function Slider:Deserialize(v)
			if type(v) == "number" then
				Slider:SetValue(v)
			end
		end

		AttachElementHelpers(Slider, Container, Options)
		Slider.Value = math.huge
		Apply(initialValue, false)
		Flags[flagKey] = Slider
		self:_IndexSearch(labelText, Container)
		return Slider
	end
end
