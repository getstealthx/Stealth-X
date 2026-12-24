local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Signal = require(script.Parent.Signal)
local Assets = require(script.Parent.Assets)
local Icons = Assets.Icons
local Interface = require(script.Parent.Interface)
local Input = require(script.Parent.Input)
local AttachResize = Input.AttachResize

local function CreateModalController(Parent: Frame, ContextMenu, DragController, GetDPIScale)
	local Controller = {
		OpenedModal = nil,
		Frames = {},
		DefaultTransparency = 0.14,
		TweenInfo = DefaultTweenInfo,
	}

	Controller.Background = Interface.New("TextButton", {
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.5,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		Visible = false,
		ZIndex = 20,
		UICorner = { CornerRadius = Radius.Window },
		Parent = Parent,
	})

	Controller.Background.MouseButton1Click:Connect(function()
		Controller:Close()
	end)

	function Controller:Open(Frame: GuiObject)
		if self.OpenedModal and self.OpenedModal ~= Frame then
			self.OpenedModal.Visible = false
		end
		self.OpenedModal = Frame
		Frame.Visible = true
		self.Background.Visible = true
	end

	function Controller:Close()
		if self.OpenedModal then
			self.OpenedModal.Visible = false
			self.OpenedModal = nil
		end
		self.Background.Visible = false
	end

	function Controller:CreateTop(Title: string, Icon: string?, ModalFrame: GuiObject)
		local ModalTop = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 38),
			Parent = ModalFrame,
			UIPadding = {
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 8),
				PaddingTop = UDim.new(0, 6),
				PaddingBottom = UDim.new(0, 6),
			},
		})

		local ModalTitle = Interface.New("TextLabel", {
			Text = Title,
			TextSize = 16,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, -64, 1, 0),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Parent = ModalTop,
		})

		local ModalIcon = Interface.NewIcon(Icon or "app-window", {
			IconTransparency = if Icon and Icons.GetIconData(Icon) == "Image" then 0 else 0.5,
			Size = UDim2.fromOffset(18, 18),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 4, 0.5, 0),
			Parent = ModalTop,
		})

		local CloseBtn = Interface.New("ImageButton", {
			Size = UDim2.fromScale(1, 1),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Parent = ModalTop,
		})

		local CloseIcon = Interface.NewIcon("x", {
			IconTransparency = 0.5,
			Size = UDim2.fromOffset(18, 18),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Parent = CloseBtn,
		})

		CloseBtn.MouseEnter:Connect(function()
			Services.TweenService
				:Create(
					CloseIcon,
					self.TweenInfo,
					Icons.ResolveProperties(CloseIcon.ClassName, { IconTransparency = 0.15 })
				)
				:Play()
		end)
		CloseBtn.MouseLeave:Connect(function()
			Services.TweenService
				:Create(
					CloseIcon,
					self.TweenInfo,
					Icons.ResolveProperties(CloseIcon.ClassName, { IconTransparency = 0.5 })
				)
				:Play()
		end)
		CloseBtn.MouseButton1Click:Connect(function()
			self:Close()
		end)

		Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.91,
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.fromOffset(0, 38),
			Parent = ModalFrame,
		})

		return ModalTitle, ModalIcon
	end

	function Controller:CreateModal(Title: string, Icon: string?)
		local ModalFrame = Interface.New("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(15, 15, 15),
			BackgroundTransparency = self.DefaultTransparency or 0.14,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.7, 0.76),
			Text = "",
			Visible = false,
			Parent = self.Background,
			UICorner = { CornerRadius = Radius.Modal },
			UIStroke = {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
			},
		})
		table.insert(self.Frames, ModalFrame)

		AttachResize(DragController, {
			MainFrame = ModalFrame,
			MaximumSize = UDim2.new(1, -12, 1, -12),
			MinimumSize = UDim2.fromScale(0.55, 0.55),
			Mirrored = true,
			LockedPosition = true,
			GetDPIScale = GetDPIScale,
		})

		self:CreateTop(Title, Icon, ModalFrame)

		local ContentScroll = Interface.New("ScrollingFrame", {
			AnchorPoint = Vector2.new(0, 1),
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 1, -39),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollBarThickness = 0,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Parent = ModalFrame,
			UIPadding = {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 10),
			},
			UIListLayout = { Padding = UDim.new(0, 10) },
		})

		local OnClose = Signal.new()
		local ClosedInternal = false
		ModalFrame:GetPropertyChangedSignal("Visible"):Connect(function()
			if not ModalFrame.Visible and not ClosedInternal then
				OnClose:Fire()
			end
			ClosedInternal = false
		end)

		local TabsState =
			{ Scroller = nil, Container = nil, Footer = nil, CurrentTab = nil, Buttons = {}, Contents = {} }
		local ModalAPI = { Frame = ModalFrame, Container = ContentScroll, OnClose = OnClose }

		function ModalAPI:Open()
			Controller:Open(ModalFrame)
		end
		function ModalAPI:Close()
			ClosedInternal = true
			Controller:Close()
			OnClose:Fire()
		end

		function ModalAPI:SelectTab(TabName: string)
			if not TabsState.Buttons[TabName] then
				return
			end
			for name, btn in pairs(TabsState.Buttons) do
				local active = name == TabName
				Services.TweenService
					:Create(btn, DefaultTweenInfo, {
						BackgroundTransparency = if active then 0.88 else 0.96,
					})
					:Play()
				TabsState.Contents[name].Visible = active
			end
			TabsState.CurrentTab = TabName
		end

		function ModalAPI:AddTab(TabName: string, TabIcon: string?)
			if not TabsState.Container then
				ContentScroll.Visible = false
				TabsState.Scroller = Interface.New("ScrollingFrame", {
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 8, 0, 44),
					Size = UDim2.new(1, -16, 0, 30),
					CanvasSize = UDim2.fromScale(0, 0),
					AutomaticCanvasSize = Enum.AutomaticSize.X,
					ScrollBarThickness = 0,
					ScrollingDirection = Enum.ScrollingDirection.X,
					Parent = ModalFrame,
				})
				TabsState.Container = Interface.New("Frame", {
					BackgroundTransparency = 1,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromScale(0, 1),
					Parent = TabsState.Scroller,
					UIListLayout = {
						Padding = UDim.new(0, 6),
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
					},
					UIPadding = { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 10) },
				})
			end

			local TabContainer = Interface.New("Frame", {
				Position = UDim2.fromOffset(8, 78),
				Size = if TabsState.Footer then UDim2.new(1, -16, 1, -126) else UDim2.new(1, -16, 1, -86),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.96,
				ClipsDescendants = true,
				Visible = false,
				Parent = ModalFrame,
				UICorner = { CornerRadius = Radius.Panel },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
			})

			local TabScroll = Interface.New("ScrollingFrame", {
				Position = UDim2.fromOffset(0, 6),
				Size = UDim2.new(1, -3, 1, -12),
				BackgroundTransparency = 1,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.fromScale(0, 0),
				ScrollBarThickness = 0,
				ScrollBarImageTransparency = 1,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				Parent = TabContainer,
				UIPadding = {
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					PaddingTop = UDim.new(0, 2),
					PaddingBottom = UDim.new(0, 2),
				},
				UIListLayout = { Padding = UDim.new(0, 8) },
			})

			local TabBtn = Interface.New("TextButton", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.96,
				Size = UDim2.fromOffset(0, 26),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = "",
				Parent = TabsState.Container,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.9,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
			})
			local Wrapper = Interface.New("Frame", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromScale(0, 1),
				ZIndex = 2,
				Parent = TabBtn,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
				},
				UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
			})
			if TabIcon then
				Interface.NewIcon(
					TabIcon,
					{ Size = UDim2.fromOffset(14, 14), LayoutOrder = 1, ZIndex = 2, Parent = Wrapper }
				)
			end
			Interface.New("TextLabel", {
				Text = TabName,
				TextSize = 14,
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.X,
				LayoutOrder = 2,
				ZIndex = 2,
				Parent = Wrapper,
			})

			TabsState.Buttons[TabName] = TabBtn
			TabsState.Contents[TabName] = TabContainer
			TabBtn.MouseButton1Click:Connect(function()
				ModalAPI:SelectTab(TabName)
			end)
			if not TabsState.CurrentTab then
				ModalAPI:SelectTab(TabName)
			end
			return TabScroll
		end

		function ModalAPI:AddFooterDropdown(BtnIcon: string, BtnTitle: string, Options: { any })
			if not TabsState.Footer then
				TabsState.Footer = Interface.New("Frame", {
					AnchorPoint = Vector2.new(0, 1),
					BackgroundTransparency = 1,
					Position = UDim2.new(0, 8, 1, -8),
					Size = UDim2.new(1, -16, 0, 32),
					Parent = ModalFrame,
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						Padding = UDim.new(0, 6),
					},
				})
				ContentScroll.Size = UDim2.new(1, 0, 1, -80)
				for _, c in pairs(TabsState.Contents) do
					c.Size = UDim2.new(1, -16, 1, -124)
				end
			end

			local Button = Interface.New("TextButton", {
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.94,
				Size = UDim2.fromScale(0, 1),
				Text = "",
				Parent = TabsState.Footer,
				UICorner = { CornerRadius = Radius.Control },
				UIPadding = {
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					PaddingTop = UDim.new(0, 6),
					PaddingBottom = UDim.new(0, 6),
				},
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.89,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				["TextLabel"] = {
					Text = BtnTitle,
					TextSize = 14,
					Size = UDim2.fromScale(0, 1),
					Position = UDim2.fromOffset(22, 0),
					AutomaticSize = Enum.AutomaticSize.X,
				},
			})
			Interface.NewIcon(BtnIcon, {
				Size = UDim2.fromScale(1, 1),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				Parent = Button,
			})
			local Menu = ContextMenu:Create(Button, Options)
			Button.MouseEnter:Connect(function()
				Services.TweenService
					:Create(Button, DefaultTweenInfo, { BackgroundTransparency = 0.87 })
					:Play()
			end)
			Button.MouseLeave:Connect(function()
				Services.TweenService
					:Create(Button, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
					:Play()
			end)
			Button.MouseButton1Click:Connect(Menu.Toggle)
			return Button
		end

		return ModalAPI
	end

	return Controller
end

return CreateModalController
