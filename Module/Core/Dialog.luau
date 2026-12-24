local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services
local Radius = Runtime.Radius
local Assets = require(script.Parent.Assets)
local Icons = Assets.Icons
local Interface = require(script.Parent.Interface)

local function CreateDialogFactory(MainFrame: Frame)
	local NextDialogId = 0
	local BackdropTweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
	local DialogTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

	local DialogClass = {}
	DialogClass.__index = DialogClass

	function DialogClass.new(props)
		NextDialogId += 1
		local self = setmetatable({
			DialogId = NextDialogId,
			DismissBehavior = props.DismissBehavior or "Destroy",
			ActiveTweens = {},
			AnimationId = 0,
			IsOpen = false,
			Destroyed = false,
			Buttons = {},
		}, DialogClass)

		local Root = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 30 + NextDialogId,
			Parent = MainFrame,
		})
		local Overlay = Interface.New("TextButton", {
			Text = "",
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			UICorner = { CornerRadius = Radius.Window },
			Parent = Root,
		})
		local Container = Interface.New("CanvasGroup", {
			BackgroundColor3 = Color3.fromRGB(16, 16, 16),
			BackgroundTransparency = 0.18,
			AnchorPoint = Vector2.new(0.5, 0.5),
			AutomaticSize = Enum.AutomaticSize.Y,
			GroupTransparency = 1,
			Size = UDim2.new(0.65, 0, 0, 120),
			Position = UDim2.new(0.5, 0, 0.5, 10),
			ZIndex = 2,
			UICorner = { CornerRadius = Radius.Modal },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Thickness = 1,
			},
			Parent = Root,
		})

		local InputSink = Interface.New("TextButton", {
			Text = "",
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			Parent = Container,
		})
		local Body = Interface.New("Frame", {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,
			Parent = InputSink,
			UIPadding = {
				PaddingTop = UDim.new(0, 16),
				PaddingRight = UDim.new(0, 14),
				PaddingLeft = UDim.new(0, 16),
				PaddingBottom = UDim.new(0, 52),
			},
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6) },
		})

		local Header = Interface.New("Frame", {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,
			Parent = Body,
		})
		local CloseBtn = Interface.NewIconButton("x", {
			IconTransparency = 0.5,
			AnchorPoint = Vector2.new(1, 0),
			Size = UDim2.fromOffset(15, 15),
			Position = UDim2.fromScale(1, 0),
			Parent = Header,
		})
		local TitleWrap = Interface.New("Frame", {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, -20, 0, 0),
			BackgroundTransparency = 1,
			Parent = Header,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
			},
		})
		local HeaderIcon
		if props.Icon then
			HeaderIcon = Interface.NewIcon(
				props.Icon,
				{ Size = UDim2.fromOffset(20, 20), LayoutOrder = 0, Parent = TitleWrap }
			)
		end
		local TitleLabel = Interface.New("TextLabel", {
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, if props.Icon then -26 else 0, 0, 20),
			Text = "<b>" .. tostring(props.Title) .. "</b>",
			LayoutOrder = 1,
			Parent = TitleWrap,
		})
		if props.TitleColor then
			TitleLabel.TextColor3 = props.TitleColor
			if HeaderIcon then
				Icons.SetProperties(HeaderIcon, { IconColor3 = props.TitleColor })
			end
		end

		Interface.New("TextLabel", {
			TextSize = 14,
			TextColor3 = Color3.fromRGB(195, 195, 195),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Text = props.Description,
			Size = UDim2.new(1, 0, 0, 0),
			Position = UDim2.fromOffset(0, 26),
			TextWrapped = true,
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = Header,
		})

		self.MainContent = Interface.New("Frame", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			LayoutOrder = 2,
			Parent = Body,
		})

		local Footer = Interface.New("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Size = UDim2.new(1, 0, 0, 42),
			Position = UDim2.fromScale(0, 1),
			BackgroundTransparency = 1,
			Parent = InputSink,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				Padding = UDim.new(0, 8),
			},
			UIPadding = {
				PaddingRight = UDim.new(0, 14),
				PaddingLeft = UDim.new(0, 14),
				PaddingBottom = UDim.new(0, 12),
			},
		})

		local btnIdx = 0
		for key, data in pairs(props.Footer or {}) do
			btnIdx += 1
			local isPrimary = data.Type == "Primary"
			local baseBg = if isPrimary then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(22, 22, 22)
			local txtCol = if isPrimary then Color3.fromRGB(0, 0, 0) else Color3.fromRGB(255, 255, 255)

			local Btn = Interface.New("ImageButton", {
				BackgroundColor3 = baseBg,
				BackgroundTransparency = 0,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				LayoutOrder = data.LayoutOrder or btnIdx,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.fromRGB(34, 34, 34),
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingTop = UDim.new(0, 6),
					PaddingBottom = UDim.new(0, 6),
					PaddingLeft = UDim.new(0, 12),
					PaddingRight = UDim.new(0, 12),
				},
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 6),
				},
				Parent = Footer,
			})
			local BtnIcon = Interface.NewIcon(data.Icon or "", {
				Visible = data.Icon ~= nil,
				IconColor3 = txtCol,
				Size = UDim2.fromOffset(14, 14),
				Parent = Btn,
			})
			local BtnText = Interface.New("TextLabel", {
				TextSize = 14,
				TextColor3 = txtCol,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				Text = data.Text or "",
				LayoutOrder = 1,
				Parent = Btn,
			})

			local Ctrl = { Instance = Btn, Label = BtnText, Icon = BtnIcon, Disabled = false }
			local HoldGrad, HoldTween, Holding = nil, nil, false
			if data.HoldDuration and data.HoldDuration > 0 then
				Btn.AutoButtonColor = false
				local holdCol = if isPrimary
					then Color3.fromRGB(180, 180, 180)
					else Color3.fromRGB(60, 60, 60)
				Btn.BackgroundColor3 = Color3.new(1, 1, 1)
				HoldGrad = Interface.New("UIGradient", {
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, holdCol),
						ColorSequenceKeypoint.new(0.5, holdCol),
						ColorSequenceKeypoint.new(0.501, baseBg),
						ColorSequenceKeypoint.new(1, baseBg),
					}),
					Offset = Vector2.new(-0.5, 0),
					Parent = Btn,
				})
			end

			local function CancelHold()
				Holding = false
				if HoldTween then
					HoldTween:Cancel()
					HoldTween = nil
				end
				if HoldGrad then
					HoldGrad.Offset = Vector2.new(-0.5, 0)
				end
			end

			function Ctrl:SetDisabled(disabled: boolean)
				self.Disabled = disabled
				pcall(function()
					Btn.Interactable = not disabled
				end)
				Btn.BackgroundTransparency = if disabled then 0.45 else 0
				BtnText.TextTransparency = if disabled then 0.5 else 0
				Icons.SetProperties(BtnIcon, { IconTransparency = if disabled then 0.5 else 0 })
				if disabled then
					CancelHold()
				end
			end

			if type(key) == "string" then
				self.Buttons[key] = Ctrl
			end
			Ctrl:SetDisabled(data.Disabled == true)

			if data.Action then
				local function Run()
					if Ctrl.Disabled or self.Destroyed then
						return
					end
					if data.Action == "Dismiss" then
						self:Dismiss(self.DismissBehavior)
					else
						data.Action(self)
					end
				end
				if data.HoldDuration and data.HoldDuration > 0 then
					Btn.MouseButton1Down:Connect(function()
						if Ctrl.Disabled or Holding then
							return
						end
						Holding = true
						HoldTween = Services.TweenService:Create(
							HoldGrad,
							TweenInfo.new(data.HoldDuration),
							{ Offset = Vector2.new(0.5, 0) }
						)
						local activeTween = HoldTween
						activeTween.Completed:Once(function(state)
							if
								state ~= Enum.PlaybackState.Completed
								or not Holding
								or HoldTween ~= activeTween
							then
								return
							end
							Holding = false
							HoldTween = nil
							HoldGrad.Offset = Vector2.new(-0.5, 0)
							Run()
						end)
						activeTween:Play()
					end)
					Btn.MouseButton1Up:Connect(CancelHold)
					Btn.MouseLeave:Connect(CancelHold)
				else
					Btn.MouseButton1Click:Connect(Run)
				end
			end
		end

		self.Root = Root
		self.Overlay = Overlay
		self.Container = Container
		Overlay.MouseButton1Click:Connect(function()
			self:Dismiss(self.DismissBehavior)
		end)
		CloseBtn.MouseButton1Click:Connect(function()
			self:Dismiss(self.DismissBehavior)
		end)
		if props.AutoShow ~= false then
			self:Show()
		end
		return self
	end

	function DialogClass:_CancelAnim()
		self.AnimationId += 1
		for _, t in ipairs(self.ActiveTweens) do
			t:Cancel()
		end
		table.clear(self.ActiveTweens)
		return self.AnimationId
	end

	function DialogClass:Show()
		if self.Destroyed or self.IsOpen then
			return
		end
		local id = self:_CancelAnim()
		self.IsOpen = true
		self.Root.Visible = true
		self.Overlay.Active = true
		pcall(function()
			self.Container.Interactable = true
		end)

		self.Container.Position = UDim2.new(0.5, 0, 0.5, 10)
		local backdropTween =
			Services.TweenService:Create(self.Overlay, BackdropTweenInfo, { BackgroundTransparency = 0.25 })
		local opacityTween =
			Services.TweenService:Create(self.Container, DialogTweenInfo, { GroupTransparency = 0 })
		local positionTween = Services.TweenService:Create(
			self.Container,
			DialogTweenInfo,
			{ Position = UDim2.fromScale(0.5, 0.5) }
		)
		local stroke = self.Container:FindFirstChildOfClass("UIStroke")
		self.ActiveTweens = { backdropTween, opacityTween, positionTween }
		if stroke then
			local strokeTween = Services.TweenService:Create(stroke, DialogTweenInfo, { Transparency = 0.88 })
			table.insert(self.ActiveTweens, strokeTween)
			strokeTween:Play()
		end
		positionTween.Completed:Once(function()
			if self.AnimationId == id then
				table.clear(self.ActiveTweens)
			end
		end)
		backdropTween:Play()
		opacityTween:Play()
		positionTween:Play()
	end

	function DialogClass:Dismiss(behavior)
		if self.Destroyed or not self.IsOpen then
			return
		end
		local id = self:_CancelAnim()
		local mode = behavior or self.DismissBehavior
		self.IsOpen = false
		pcall(function()
			self.Container.Interactable = false
		end)

		local backdropTween =
			Services.TweenService:Create(self.Overlay, BackdropTweenInfo, { BackgroundTransparency = 1 })
		local opacityTween =
			Services.TweenService:Create(self.Container, DialogTweenInfo, { GroupTransparency = 1 })
		local positionTween = Services.TweenService:Create(
			self.Container,
			DialogTweenInfo,
			{ Position = UDim2.new(0.5, 0, 0.5, 10) }
		)
		local stroke = self.Container:FindFirstChildOfClass("UIStroke")
		self.ActiveTweens = { backdropTween, opacityTween, positionTween }
		if stroke then
			local strokeTween = Services.TweenService:Create(stroke, DialogTweenInfo, { Transparency = 1 })
			table.insert(self.ActiveTweens, strokeTween)
			strokeTween:Play()
		end
		positionTween.Completed:Once(function(state)
			if state ~= Enum.PlaybackState.Completed or self.AnimationId ~= id or self.IsOpen then
				return
			end
			table.clear(self.ActiveTweens)
			if mode == "Destroy" then
				self:Destroy()
			else
				self.Root.Visible = false
				self.Overlay.Active = false
			end
		end)
		backdropTween:Play()
		opacityTween:Play()
		positionTween:Play()
	end

	function DialogClass:Destroy()
		if self.Destroyed then
			return
		end
		self.Destroyed = true
		self:_CancelAnim()
		self.Root:Destroy()
	end

	return DialogClass
end

return CreateDialogFactory
