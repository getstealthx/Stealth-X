local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services
local Radius = Runtime.Radius
local Assets = require(script.Parent.Assets)
local Fonts = Assets.Fonts
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Interface)
local makeStatusObj = require(script.Parent.Screen)

return function(StealthxUI)
	local STATUS_META = {
		error = { Accent = Color3.fromRGB(235, 100, 100), Icon = "circle-x", Tag = "ERROR" },
		ban = { Accent = Color3.fromRGB(235, 100, 100), Icon = "ban", Tag = "REJECTED" },
		warning = { Accent = Color3.fromRGB(232, 180, 92), Icon = "triangle-alert", Tag = "WARNING" },
		limit = { Accent = Color3.fromRGB(232, 180, 92), Icon = "gauge", Tag = "RATE LIMIT" },
		success = { Accent = Color3.fromRGB(120, 215, 155), Icon = "circle-check", Tag = "SUCCESS" },
		info = { Accent = Color3.fromRGB(240, 240, 240), Icon = "info", Tag = "INFO" },
	}

	local activeStandaloneStatus: ScreenGui? = nil

	function StealthxUI:ShowStatus(config: { [string]: any }?)
		config = if type(config) == "table" then config else {}
		local screenName = tostring(config._ScreenName or "StealthXStatusDialog")
		if
			activeStandaloneStatus
			and activeStandaloneStatus.Parent
			and activeStandaloneStatus.Name == screenName
		then
			activeStandaloneStatus:Destroy()
		end
		local guiParent = Interface.GetScreenParent()
		local previous = guiParent:FindFirstChild(screenName)
		if previous then
			previous:Destroy()
		end

		local SemiBoldInter = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
		local MediumInter = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

		local kind = tostring(config.Kind or "info"):lower()
		local meta = STATUS_META[kind] or STATUS_META.info
		local accent = meta.Accent
		local iconName = tostring(config.Icon or meta.Icon)
		local title = tostring(config.Title or "StealthxUI")
		local content = tostring(config.Content or config.Message or "")
		local footer = tostring(config.Footer or "")
		local expiry = tonumber(config.ExpiresAt)
		if expiry and expiry < 100000000000 then
			expiry = expiry * 1000
		end
		local serverTime = tonumber(config.ServerTime)
		local startedAt = os.clock()
		local actions = if type(config.Buttons) == "table" and #config.Buttons > 0
			then config.Buttons
			else { { Title = "Close", Primary = true } }

		local limits = {}
		if type(config.Daily) == "table" then
			table.insert(limits, config.Daily)
		end
		if type(config.Weekly) == "table" then
			table.insert(limits, config.Weekly)
		end
		for _, metric in ipairs(if type(config.Metrics) == "table" then config.Metrics else {}) do
			if type(metric) == "table" then
				table.insert(limits, metric)
			end
		end

		local camera = workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		local width = math.min(410, math.max(270, view.X - 32))
		local maxBodyH = math.max(120, math.min(340, view.Y - 190))

		local gui = makeStatusObj("ScreenGui", nil, {
			Name = screenName,
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 500000,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		}) :: ScreenGui
		Interface.ProtectGui(gui)
		gui.Parent = guiParent
		activeStandaloneStatus = gui

		local Backdrop = Interface.New("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Active = true,
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			Parent = gui,
		})

		local Card = Interface.New("CanvasGroup", {
			Name = "StatusCard",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 10),
			Size = UDim2.new(0, width, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.fromRGB(16, 16, 16),
			BackgroundTransparency = 0.08,
			GroupTransparency = 1,
			ZIndex = 2,
			UICorner = { CornerRadius = Radius.Modal },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.86,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = gui,
		})
		local CardScale = Interface.New("UIScale", { Scale = 0.96, Parent = Card })

		local Inner = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ZIndex = 3,
			UIPadding = {
				PaddingLeft = UDim.new(0, 20),
				PaddingRight = UDim.new(0, 20),
				PaddingTop = UDim.new(0, 18),
				PaddingBottom = UDim.new(0, 18),
			},
			UIListLayout = {
				FillDirection = Enum.FillDirection.Vertical,
				Padding = UDim.new(0, 14),
				SortOrder = Enum.SortOrder.LayoutOrder,
			},
			Parent = Card,
		})

		local Header = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 30),
			LayoutOrder = 1,
			ZIndex = 4,
			Parent = Inner,
		})
		local IconBadge = Interface.New("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.94,
			ZIndex = 5,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = Header,
		})
		Interface.NewIcon(NormalizeIcon(iconName), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(15, 15),
			IconColor3 = accent,
			IconTransparency = 0.05,
			ZIndex = 6,
			Parent = IconBadge,
		})

		Interface.New("TextLabel", {
			Position = UDim2.fromOffset(38, 0),
			Size = UDim2.new(1, -64, 1, 0),
			BackgroundTransparency = 1,
			Text = title,
			FontFace = SemiBoldInter,
			TextSize = 15,
			TextColor3 = Color3.fromRGB(248, 248, 248),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 5,
			Parent = Header,
		})

		local CloseIconBtn = Interface.NewIconButton("x", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(16, 16),
			IconTransparency = 0.45,
			ZIndex = 6,
			Parent = Header,
		})

		Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.92,
			Size = UDim2.new(1, 0, 0, 1),
			LayoutOrder = 2,
			ZIndex = 4,
			Parent = Inner,
		})

		local Scroll = Interface.New("ScrollingFrame", {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 40),
			AutomaticSize = Enum.AutomaticSize.None,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			LayoutOrder = 3,
			ZIndex = 4,
			UIPadding = {
				PaddingLeft = UDim.new(0, 2),
				PaddingRight = UDim.new(0, 2),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 2),
			},
			Parent = Inner,
		})
		local ScrollLayout = Interface.New("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			Padding = UDim.new(0, 9),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = Scroll,
		})
		local function SyncScrollHeight()
			if not Scroll or not Scroll.Parent then
				return
			end
			local contentH = math.ceil(ScrollLayout.AbsoluteContentSize.Y) + 4
			Scroll.Size = UDim2.new(1, 0, 0, math.clamp(contentH, 72, maxBodyH))
		end
		ScrollLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(SyncScrollHeight)

		local order = 0
		if content ~= "" then
			order += 1
			Interface.New("TextLabel", {
				LayoutOrder = order,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Text = content,
				FontFace = MediumInter,
				TextSize = 13,
				TextColor3 = Color3.fromRGB(198, 198, 198),
				TextWrapped = true,
				RichText = config.RichText ~= false,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				ZIndex = 5,
				Parent = Scroll,
			})
		end

		if expiry then
			order += 1
			local TimerRow = Interface.New("Frame", {
				LayoutOrder = order,
				Size = UDim2.new(1, 0, 0, 20),
				BackgroundTransparency = 1,
				ZIndex = 5,
				Parent = Scroll,
			})
			Interface.NewIcon("clock", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromOffset(14, 14),
				IconColor3 = accent,
				IconTransparency = 0.05,
				ZIndex = 6,
				Parent = TimerRow,
			})
			local TimerLabel = Interface.New("TextLabel", {
				Position = UDim2.fromOffset(20, 0),
				Size = UDim2.new(1, -20, 1, 0),
				BackgroundTransparency = 1,
				Text = "Checking wait time…",
				FontFace = Fonts.Mono,
				TextSize = 12,
				TextColor3 = accent,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				ZIndex = 6,
				Parent = TimerRow,
			})
			task.spawn(function()
				while gui.Parent do
					local now = if serverTime
						then serverTime + (os.clock() - startedAt) * 1000
						else os.time() * 1000
					local remain = math.max(0, math.ceil((expiry - now) / 1000))
					TimerLabel.Text = if remain == 0
						then (config.ExpiredText or "You can try again now.")
						elseif remain >= 86400 then string.format(
							"Try again in %dd %02d:%02d:%02d",
							math.floor(remain / 86400),
							math.floor(remain / 3600) % 24,
							math.floor(remain % 3600 / 60),
							remain % 60
						)
						else string.format(
							"Try again in %02d:%02d:%02d",
							math.floor(remain / 3600),
							math.floor(remain % 3600 / 60),
							remain % 60
						)
					if remain == 0 then
						break
					end
					task.wait(1)
				end
			end)
		end

		for _, metric in ipairs(limits) do
			order += 1
			local used, maxVal = tonumber(metric.Used), tonumber(metric.Limit)
			local progress = tonumber(metric.Progress)
				or (if used and maxVal and maxVal > 0 then used / maxVal else 0)
			local value = metric.Value
				or (if used and maxVal then (tostring(used) .. " / " .. tostring(maxVal)) else "")

			local MetricCard = Interface.New("Frame", {
				LayoutOrder = order,
				Size = UDim2.new(1, 0, 0, 46),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.955,
				ZIndex = 5,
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
					PaddingTop = UDim.new(0, 8),
					PaddingBottom = UDim.new(0, 9),
				},
				Parent = Scroll,
			})
			Interface.New("TextLabel", {
				Size = UDim2.new(0.65, 0, 0, 16),
				BackgroundTransparency = 1,
				Text = tostring(metric.Label or "Usage"),
				FontFace = MediumInter,
				TextSize = 12,
				TextColor3 = Color3.fromRGB(205, 205, 205),
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 6,
				Parent = MetricCard,
			})
			Interface.New("TextLabel", {
				Position = UDim2.new(0.65, 0, 0, 0),
				Size = UDim2.new(0.35, 0, 0, 16),
				BackgroundTransparency = 1,
				Text = tostring(value),
				FontFace = Fonts.Mono,
				TextSize = 11,
				TextColor3 = Color3.fromRGB(242, 242, 242),
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = 6,
				Parent = MetricCard,
			})
			local Track = Interface.New("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 4),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.9,
				ZIndex = 6,
				UICorner = { CornerRadius = UDim.new(1, 0) },
				Parent = MetricCard,
			})
			Interface.New("Frame", {
				Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1),
				BackgroundColor3 = accent,
				BackgroundTransparency = 0.05,
				ZIndex = 7,
				UICorner = { CornerRadius = UDim.new(1, 0) },
				Parent = Track,
			})
		end

		if footer ~= "" then
			order += 1
			Interface.New("TextLabel", {
				LayoutOrder = order,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Text = footer,
				FontFace = MediumInter,
				TextSize = 11,
				TextColor3 = Color3.fromRGB(145, 145, 145),
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 5,
				Parent = Scroll,
			})
		end

		local controller: any = { Closed = false, Screen = gui }
		function controller:Close(immediate: boolean?)
			if self.Closed then
				return
			end
			self.Closed = true
			if immediate or not gui.Parent then
				pcall(function()
					gui:Destroy()
				end)
				return
			end
			Services.TweenService
				:Create(Backdrop, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
				:Play()
			Services.TweenService
				:Create(Card, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
					GroupTransparency = 1,
					Position = UDim2.new(0.5, 0, 0.5, 10),
				})
				:Play()
			Services.TweenService
				:Create(CardScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 0.96 })
				:Play()
			task.delay(0.2, function()
				if gui.Parent then
					pcall(function()
						gui:Destroy()
					end)
				end
			end)
		end
		controller.close = controller.Close

		local FooterBar = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 34),
			LayoutOrder = 4,
			ZIndex = 4,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			},
			Parent = Inner,
		})

		for index, actionConfig in ipairs(actions) do
			local primary = actionConfig.Primary
			if primary == nil then
				primary = (index == 1)
			end
			local ActionBtn = Interface.New("TextButton", {
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 32),
				BackgroundColor3 = if primary
					then Color3.fromRGB(255, 255, 255)
					else Color3.fromRGB(22, 22, 22),
				BackgroundTransparency = 0,
				Text = tostring(actionConfig.Title or "Close"),
				FontFace = if primary then SemiBoldInter else MediumInter,
				TextSize = 13,
				TextColor3 = if primary then Color3.fromRGB(10, 10, 10) else Color3.fromRGB(240, 240, 240),
				LayoutOrder = if primary then (100 + index) else index,
				ZIndex = 5,
				UICorner = { CornerRadius = Radius.Control },
				UIPadding = { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) },
				Parent = FooterBar,
			})
			if not primary then
				Interface.New("UIStroke", {
					Color = Color3.fromRGB(42, 42, 42),
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Parent = ActionBtn,
				})
			end
			ActionBtn.Activated:Connect(function()
				if type(actionConfig.Callback) == "function" then
					local ok, err = pcall(actionConfig.Callback)
					if not ok then
						warn("[StealthxUI] Status action failed: " .. tostring(err))
					end
				end
				if actionConfig.Close ~= false then
					controller:Close()
				end
			end)
		end

		CloseIconBtn.MouseButton1Click:Connect(function()
			controller:Close()
		end)
		if config.DismissOnBackdrop == true then
			Backdrop.MouseButton1Click:Connect(function()
				controller:Close()
			end)
		end

		SyncScrollHeight()
		task.defer(SyncScrollHeight)
		Services.TweenService
			:Create(Backdrop, TweenInfo.new(0.18, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				BackgroundTransparency = 0.5,
			})
			:Play()
		Services.TweenService
			:Create(Card, TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				GroupTransparency = 0,
				Position = UDim2.fromScale(0.5, 0.5),
			})
			:Play()
		Services.TweenService
			:Create(CardScale, TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				Scale = 1,
			})
			:Play()

		return controller
	end

	function StealthxUI:ShowRateLimit(config: { [string]: any }?)
		config = if type(config) == "table" then config else {}
		config.Kind = "limit"
		config.Title = config.Title or "Too Many Requests"
		return self:ShowStatus(config)
	end

	function StealthxUI:ShowAlert(config: { [string]: any }?)
		return self:ShowStatus(config)
	end

	function StealthxUI:ShowWarning(config: { [string]: any }?)
		config = if type(config) == "table" then config else {}
		config.Kind = "warning"
		config.Title = config.Title or "Heads Up"
		return self:ShowStatus(config)
	end

	function StealthxUI:ShowError(config: { [string]: any }?)
		config = if type(config) == "table" then config else {}
		config.Kind = "error"
		config.Title = config.Title or "Something Went Wrong"
		return self:ShowStatus(config)
	end

	function StealthxUI:ShowExecutionRejected(config: { [string]: any }?)
		config = if type(config) == "table" then config else {}
		config.Kind = "ban"
		config.Title = config.Title or "Access Denied"
		return self:ShowStatus(config)
	end
end
