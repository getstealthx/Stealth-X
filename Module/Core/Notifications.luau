local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services
local Radius = Runtime.Radius
local Assets = require(script.Parent.Assets)
local Icons = Assets.Icons
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Interface)
local Animations = require(script.Parent.Animations)

local function CreateSonner(Wrapper: Frame)
	local Sonner = {
		Queue = {},
		PendingQueue = {},
		Processing = false,
		BackgroundTransparency = 0,
		TweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Exponential),
		Wrapper = Wrapper,
	}

	function Sonner:SetTransparency(trans: number)
		self.BackgroundTransparency = math.clamp(tonumber(trans) or 0, 0, 0.95)
		for _, item in ipairs(self.Queue) do
			if item and item.Parent then
				item.BackgroundTransparency = self.BackgroundTransparency
			end
		end
	end

	local NOTIF_WIDTH, NOTIF_MIN_HEIGHT, NOTIF_VPAD = 255, 50, 20

	local function GetHiddenPosition(Notif: GuiObject): UDim2
		return UDim2.new(0.5, 0, 1, math.max(NOTIF_MIN_HEIGHT, Notif.AbsoluteSize.Y + 4))
	end

	local function CreateNotifObject(zindex: number, icon: string?, text: string)
		local Template = Interface.New("CanvasGroup", {
			BackgroundColor3 = Color3.fromRGB(14, 14, 14),
			BackgroundTransparency = Sonner.BackgroundTransparency,
			AnchorPoint = Vector2.new(0.5, 1),
			Size = UDim2.fromOffset(NOTIF_WIDTH, NOTIF_MIN_HEIGHT),
			Position = UDim2.new(0.5, 0, 1, 500),
			ZIndex = zindex,
			UICorner = { CornerRadius = Radius.Panel },
			UIScale = {},
			UIPadding = { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) },
		})
		local NotifStroke = Interface.New("UIStroke", {
			Color = Color3.new(1, 1, 1),
			Transparency = 1,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = Template,
		})
		Animations.SetFadeExpectation("In", NotifStroke, { Transparency = 0.88 })

		local IconObj = Interface.NewIcon(icon or "", {
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Size = UDim2.fromOffset(20, 20),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 22, 0.5, 0),
			Visible = icon ~= nil,
			ZIndex = zindex + 1,
			Parent = Template,
		})
		if IconObj:IsA("ImageLabel") then
			IconObj.ScaleType = Enum.ScaleType.Fit
		end

		Animations.SetFadeExpectation(
			"In",
			IconObj,
			Icons.ResolveProperties(IconObj.ClassName, {
				BackgroundTransparency = 1,
				IconTransparency = 0,
			})
		)

		local Frame = Interface.New("Frame", {
			Size = UDim2.new(1, if icon then -52 else -22, 1, 0),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 0),
			BackgroundTransparency = 1,
			ZIndex = zindex + 1,
			Parent = Template,
			UIListLayout = {
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
			},
		})

		local TextLabel = Interface.New("TextLabel", {
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = text,
			ZIndex = zindex + 1,
			TextWrapped = true,
			Parent = Frame,
		})

		local function UpdateHeight()
			Template.Size = UDim2.fromOffset(
				NOTIF_WIDTH,
				math.max(NOTIF_MIN_HEIGHT, math.ceil(TextLabel.TextBounds.Y) + NOTIF_VPAD)
			)
		end
		TextLabel:GetPropertyChangedSignal("TextBounds"):Connect(UpdateHeight)
		UpdateHeight()
		return Template, IconObj, TextLabel
	end

	local function InternalToast(image, text, duration, removeCallback)
		if not Sonner.Wrapper or not Sonner.Wrapper.Parent then
			return
		end
		local timeLen = duration or 4.5
		local Notif, IconObj, TextLabel = CreateNotifObject(500, image, tostring(text))
		Notif.Parent = Sonner.Wrapper
		Services.RunService.Heartbeat:Wait()
		Notif.Position = GetHiddenPosition(Notif)

		table.insert(Sonner.Queue, Notif)
		local RemovalQueue = {}

		for idx, obj in ipairs(Sonner.Queue) do
			if obj == Notif then
				continue
			end
			obj.ZIndex = 500 - (#Sonner.Queue - idx)
			Services.TweenService
				:Create(obj.UIScale, Sonner.TweenInfo, { Scale = obj.UIScale.Scale * 0.9 })
				:Play()
			Services.TweenService
				:Create(obj, Sonner.TweenInfo, {
					Position = obj.Position - UDim2.fromOffset(0, obj.AbsoluteSize.Y * 0.35),
				})
				:Play()

			if ((#Sonner.Queue - idx) + 1) >= 4 then
				Animations.FadeOut(obj)
				task.delay(0.5, function()
					obj:Destroy()
				end)
				table.insert(RemovalQueue, obj)
			end
		end

		for _, obj in ipairs(RemovalQueue) do
			local index = table.find(Sonner.Queue, obj)
			if index then
				table.remove(Sonner.Queue, index)
			end
		end

		Services.TweenService:Create(Notif, Sonner.TweenInfo, { Position = UDim2.new(0.5, 0, 1, -20) }):Play()
		Animations.FadeIn(Notif)

		if removeCallback then
			task.spawn(removeCallback, Notif, IconObj, TextLabel, timeLen)
		else
			task.delay(timeLen, function()
				local index = table.find(Sonner.Queue, Notif)
				if not index then
					return
				end
				table.remove(Sonner.Queue, index)
				Animations.FadeOut(Notif, 0.35)
				Services.TweenService
					:Create(Notif, Sonner.TweenInfo, { Position = GetHiddenPosition(Notif) })
					:Play()
				task.wait(0.5)
				Notif:Destroy()
			end)
		end
	end

	local function ProcessQueue()
		if Sonner.Processing or not Sonner.Wrapper then
			return
		end
		Sonner.Processing = true
		while #Sonner.PendingQueue > 0 do
			local requestData = table.remove(Sonner.PendingQueue, 1)
			InternalToast(
				requestData.image,
				requestData.text,
				requestData.duration,
				requestData.removeCallback
			)
			task.wait(0.35)
		end
		Sonner.Processing = false
	end

	local function Enqueue(image, text, duration, removeCallback)
		table.insert(
			Sonner.PendingQueue,
			{ image = image, text = text, duration = duration, removeCallback = removeCallback }
		)
		task.spawn(ProcessQueue)
	end

	function Sonner.info(text: string, duration: number?)
		Enqueue("info", text, duration)
	end
	function Sonner.success(text: string, duration: number?)
		Enqueue("circle-check", text, duration)
	end
	function Sonner.warning(text: string, duration: number?)
		Enqueue("triangle-alert", text, duration)
	end
	function Sonner.error(text: string, duration: number?)
		Enqueue("circle-alert", text, duration)
	end
	function Sonner.toast(text: string, duration: number?)
		Enqueue(nil, text, duration)
	end
	function Sonner.rawtoast(opts: { image: string?, text: string?, time: number? })
		Enqueue(opts.image, opts.text or "No message", opts.time or 4.5)
	end

	function Sonner.promise(
		func: (updateText: (string) -> ()) -> any,
		options: {
			loadingText: string?,
			successText: (string | ((any) -> string))?,
			errorText: (string | ((any) -> string))?,
			time: number?,
		}?
	)
		options = options or {}
		local loadingText = options.loadingText or "Loading..."
		local successText = options.successText or "Done."
		local errorText = options.errorText or "Something went wrong. Try again."
		local duration = options.time or 4.5

		Enqueue("loader-circle", loadingText, duration, function(notif, iconObj, textLabel, timeLen)
			local done = false
			local spinner = task.spawn(function()
				while not done and iconObj and iconObj.Parent do
					Services.RunService.RenderStepped:Wait()
					iconObj.Rotation = (iconObj.Rotation + 4) % 360
				end
			end)

			local ok, result = pcall(func, function(newText: string)
				textLabel.Text = newText
			end)
			done = true

			task.spawn(function()
				Animations.FadeOut(iconObj, 0.15)
				Services.TweenService
					:Create(
						iconObj,
						TweenInfo.new(0.25, Enum.EasingStyle.Exponential),
						{ Size = UDim2.fromOffset(0, 0) }
					)
					:Play()
				task.wait(0.15)
				if coroutine.status(spinner) ~= "dead" then
					pcall(coroutine.close, spinner)
				end
				iconObj.Rotation = 0

				if ok then
					iconObj = Interface.SetIcon(iconObj, "check")
					local message = if type(successText) == "function"
						then successText(result)
						else tostring(successText)
					if message:find("%%s") then
						local fmtOk, formatted = pcall(string.format, message, tostring(result))
						textLabel.Text = if fmtOk then formatted else message
					else
						textLabel.Text = message
					end
				else
					iconObj = Interface.SetIcon(iconObj, "circle-alert")
					local message = if type(errorText) == "function"
						then errorText(result)
						else tostring(errorText)
					textLabel.Text = message
				end

				Animations.FadeIn(iconObj)
				Services.TweenService
					:Create(
						iconObj,
						TweenInfo.new(0.25, Enum.EasingStyle.Exponential),
						{ Size = UDim2.fromOffset(20, 20) }
					)
					:Play()

				task.delay(timeLen, function()
					local index = table.find(Sonner.Queue, notif)
					if not index then
						return
					end
					table.remove(Sonner.Queue, index)
					Animations.FadeOut(notif, 0.35)
					Services.TweenService
						:Create(notif, Sonner.TweenInfo, { Position = GetHiddenPosition(notif) })
						:Play()
					task.wait(0.5)
					notif:Destroy()
				end)
			end)
		end)
	end

	return Sonner
end

local function ParseHexColor(hex: any): Color3?
	if typeof(hex) == "Color3" then
		return hex
	end
	if type(hex) ~= "string" then
		return nil
	end
	local clean = hex:gsub("#", ""):gsub("%s+", "")
	if #clean == 6 then
		local r = tonumber(clean:sub(1, 2), 16)
		local g = tonumber(clean:sub(3, 4), 16)
		local b = tonumber(clean:sub(5, 6), 16)
		if r and g and b then
			return Color3.fromRGB(r, g, b)
		end
	end
	return nil
end

local function CreateTopToast(ParentGui: ScreenGui)
	local TextService = Services.TextService
	local isMobile = Services.UserInputService.TouchEnabled and not Services.UserInputService.KeyboardEnabled

	local TopToast = {
		Active = {},
		BackgroundTransparency = 0.05,
		TweenInfo = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	}

	local topInset = 0
	pcall(function()
		topInset = Services.GuiService:GetGuiInset().Y
	end)
	local topMargin = if topInset >= 50 then 12 elseif topInset > 0 then 4 else 12
	local ignoreInset = ParentGui and ParentGui:IsA("ScreenGui") and ParentGui.IgnoreGuiInset == true
	local openBtnBottom = if ignoreInset then (topMargin + 44) else ((topMargin - topInset) + 44)
	local toastTopY = openBtnBottom + 10

	local Container = Interface.New("Frame", {
		Name = "TopToastContainer",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, toastTopY),
		Size = UDim2.new(1, -20, 0, 420),
		BackgroundTransparency = 1,
		ZIndex = 9500,
		Parent = ParentGui,
	})
	TopToast.Container = Container

	local function Reflow()
		local y = 0
		for _, item in ipairs(TopToast.Active) do
			if item.Card and item.Card.Parent and not item.Closing then
				Services.TweenService
					:Create(item.Card, TopToast.TweenInfo, {
						Position = UDim2.new(0.5, 0, 0, y),
					})
					:Play()
				local h = item.Card.Size.Y.Offset
				if h < 38 then
					h = item.Card.AbsoluteSize.Y
				end
				if h < 38 then
					h = 52
				end
				y += h + 8
			end
		end
	end

	function TopToast:SetTransparency(trans: number)
		self.BackgroundTransparency = math.clamp(tonumber(trans) or 0.05, 0, 0.16)
		for _, item in ipairs(self.Active) do
			if item.Card and item.Card.Parent and not item.CustomTransparency then
				item.Card.BackgroundTransparency = self.BackgroundTransparency
			end
		end
	end

	function TopToast:Show(optsOrText: any, durationArg: number?, iconArg: string?)
		if not Container or not Container.Parent then
			return { Close = function() end }
		end
		local opts = if type(optsOrText) == "table"
			then optsOrText
			else {
				Title = "StealthxUI",
				Content = tostring(optsOrText or ""),
				Duration = durationArg,
				Icon = iconArg,
			}

		local rawTitle = tostring(opts.Title or "StealthxUI")
		local rawDesc = opts.Description
		local rawContent = opts.Content or opts.Text or ""
		if rawDesc == "Notification" and rawContent ~= "" then
			rawDesc = nil
		end
		if rawDesc == rawContent or rawDesc == "" then
			rawDesc = nil
		end

		local leftIcon = opts.Icon or opts.Image
		local titleIcon = opts.TitleIcon
		local accentColor = ParseHexColor(opts.Color) or Color3.fromRGB(205, 205, 205)
		local duration = tonumber(opts.Duration or opts.Delay or durationArg) or 4
		if duration <= 0 then
			duration = 4
		end
		local onClosed = opts.OnClosed or opts._OnClosed
		local customTrans = tonumber(opts.Transparency or opts.BackgroundTransparency)
		if customTrans and customTrans > 1 then
			customTrans = customTrans / 100
		end
		local cardTrans = if customTrans ~= nil
			then math.clamp(customTrans, 0, 0.25)
			else self.BackgroundTransparency

		local camera = workspace.CurrentCamera
		local viewportWidth = if camera then camera.ViewportSize.X else 1280
		local maxW = if isMobile then 260 else 300
		local cardWidth = math.min(maxW, math.max(220, viewportWidth - 20))

		local Card = Interface.New("CanvasGroup", {
			Name = "TopToastCard",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, -68),
			Size = UDim2.fromOffset(cardWidth, 60),
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = cardTrans,
			GroupTransparency = 1,
			ClipsDescendants = true,
			ZIndex = 9501,
			UICorner = { CornerRadius = UDim.new(0, 8) },
			Parent = Container,
		})
		local CardStroke = Interface.New("UIStroke", {
			Color = Color3.fromRGB(255, 255, 255),
			Transparency = 0.86,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = Card,
		})
		Interface.New("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.25),
				NumberSequenceKeypoint.new(1, 0.85),
			}),
			Parent = CardStroke,
		})

		local Top = Interface.New("Frame", {
			Name = "Top",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 32),
			ClipsDescendants = true,
			ZIndex = 9502,
			Parent = Card,
		})

		local titleOffset = 10
		if leftIcon and tostring(leftIcon) ~= "" then
			Interface.NewIcon(NormalizeIcon(tostring(leftIcon)), {
				Name = "NotifyIcon",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 10, 0.5, 0),
				Size = UDim2.fromOffset(16, 16),
				IconColor3 = typeof(opts.IconColor) == "Color3" and opts.IconColor
					or Color3.fromRGB(255, 255, 255),
				IconTransparency = 0.05,
				ZIndex = 9503,
				Parent = Top,
			})
			titleOffset = 34
		end

		local CloseBtn = Interface.New("TextButton", {
			Name = "Close",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(22, 22),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			ZIndex = 9505,
			Parent = Top,
		})
		Interface.NewIcon("x", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(13, 13),
			IconColor3 = Color3.fromRGB(180, 180, 185),
			IconTransparency = 0.1,
			ZIndex = 9506,
			Parent = CloseBtn,
		})

		local TitleLabel = Interface.New("TextLabel", {
			Name = "Title",
			Font = Enum.Font.GothamBold,
			Text = rawTitle,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 9503,
			Parent = Top,
		})

		local titleBadge: GuiObject? = nil
		if titleIcon and tostring(titleIcon) ~= "" then
			titleBadge = Interface.NewIcon(NormalizeIcon(tostring(titleIcon)), {
				Name = "TitleIcon",
				AnchorPoint = Vector2.new(0, 0.5),
				Size = UDim2.fromOffset(15, 15),
				IconColor3 = if ParseHexColor(opts.Color) then accentColor else Color3.fromRGB(255, 255, 255),
				IconTransparency = 0,
				ZIndex = 9503,
				Parent = Top,
			}) :: GuiObject
			local function updateTitleBadge()
				if not titleBadge or not Top.Parent then
					return
				end
				local maxX =
					math.max(titleOffset, (Top.AbsoluteSize.X > 0 and Top.AbsoluteSize.X or cardWidth) - 48)
				titleBadge.Position =
					UDim2.new(0, math.min(titleOffset + TitleLabel.TextBounds.X + 4, maxX), 0.5, 0)
			end
			TitleLabel:GetPropertyChangedSignal("TextBounds"):Connect(updateTitleBadge)
			Top:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateTitleBadge)
			updateTitleBadge()
		end

		if rawDesc and tostring(rawDesc) ~= "" then
			TitleLabel.AutomaticSize = Enum.AutomaticSize.X
			TitleLabel.Size = UDim2.new(0, 0, 1, 0)
			TitleLabel.Position = UDim2.new(0, titleOffset, 0, 0)

			local DescLabel = Interface.New("TextLabel", {
				Name = "Description",
				Font = Enum.Font.Gotham,
				Text = tostring(rawDesc),
				TextColor3 = accentColor,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Enum.TextTruncate.AtEnd,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 9503,
				Parent = Top,
			})
			local function updateDescPos()
				if not Card.Parent then
					return
				end
				local frameW = if Card.AbsoluteSize.X > 0 then Card.AbsoluteSize.X else cardWidth
				local startX = titleOffset + TitleLabel.TextBounds.X + 8 + (if titleBadge then 19 else 0)
				local maxDescW = math.max(0, frameW - startX - 35)
				DescLabel.Position = UDim2.new(0, startX, 0, 0)
				DescLabel.Size = UDim2.new(0, maxDescW, 1, 0)
			end
			updateDescPos()
			TitleLabel:GetPropertyChangedSignal("TextBounds"):Connect(updateDescPos)
			Card:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateDescPos)
		else
			TitleLabel.AutomaticSize = Enum.AutomaticSize.None
			TitleLabel.Position = UDim2.new(0, titleOffset, 0, 0)
			TitleLabel.Size = UDim2.new(1, -(titleOffset + 35), 1, 0)
		end

		local contentText = tostring(rawContent or "")
		if contentText ~= "" then
			local ContentLabel = Interface.New("TextLabel", {
				Name = "Content",
				Font = Enum.Font.Gotham,
				TextColor3 = Color3.fromRGB(165, 165, 170),
				TextSize = 12,
				Text = contentText,
				TextWrapped = true,
				RichText = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.new(0, 10, 0, 30),
				Size = UDim2.new(1, -20, 0, 14),
				ZIndex = 9503,
				Parent = Card,
			})
			local function updateContentSize()
				if not Card.Parent then
					return
				end
				local frameW = if Card.AbsoluteSize.X > 0 then Card.AbsoluteSize.X else cardWidth
				local availW = math.max(1, frameW - 20)
				local plain = contentText:gsub("<[^>]->", "")
				local measuredText, measured = pcall(function()
					return TextService:GetTextSize(plain, 12, Enum.Font.Gotham, Vector2.new(availW, 10000))
				end)
				local measuredY = if measuredText and measured then measured.Y else 16
				local contentH = math.ceil(math.max(14, measuredY, ContentLabel.TextBounds.Y))
				ContentLabel.Size = UDim2.new(1, -20, 0, contentH)
				Card.Size = UDim2.fromOffset(cardWidth, math.max(52, 30 + contentH + 14))
				Reflow()
			end
			Card:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateContentSize)
			ContentLabel:GetPropertyChangedSignal("TextBounds"):Connect(updateContentSize)
			updateContentSize()
		else
			Card.Size = UDim2.fromOffset(cardWidth, 38)
		end

		local ProgressFill: Frame? = nil
		if opts.ShowProgress ~= false and duration > 0 then
			local ProgressTrack = Interface.New("Frame", {
				Name = "DurationFrame",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 8, 1, -3),
				Size = UDim2.new(1, -16, 0, 2),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 0.9,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				ZIndex = 9504,
				UICorner = { CornerRadius = UDim.new(1, 0) },
				Parent = Card,
			})
			ProgressFill = Interface.New("Frame", {
				Name = "DurationFill",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = if typeof(opts.ProgressColor) == "Color3"
					then opts.ProgressColor
					else Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				ZIndex = 9505,
				UICorner = { CornerRadius = UDim.new(1, 0) },
				Parent = ProgressTrack,
			}) :: Frame
		end

		local record = { Card = Card, Closing = false, CustomTransparency = customTrans ~= nil }
		table.insert(self.Active, 1, record)

		local function CloseToast()
			if record.Closing then
				return
			end
			record.Closing = true
			local index = table.find(self.Active, record)
			if index then
				table.remove(self.Active, index)
			end
			Reflow()
			if Card and Card.Parent then
				Services.TweenService
					:Create(Card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
						GroupTransparency = 1,
						Position = UDim2.new(0.5, 0, 0, -48),
					})
					:Play()
				task.delay(0.24, function()
					if Card and Card.Parent then
						Card:Destroy()
					end
				end)
			end
			if type(onClosed) == "function" then
				pcall(onClosed)
			end
		end

		CloseBtn.MouseButton1Click:Connect(CloseToast)

		while #self.Active > 3 do
			local oldest = self.Active[#self.Active]
			if oldest and oldest ~= record then
				table.remove(self.Active, #self.Active)
				oldest.Closing = true
				if oldest.Card and oldest.Card.Parent then
					oldest.Card:Destroy()
				end
			else
				break
			end
		end

		task.defer(function()
			if record.Closing or not Card or not Card.Parent then
				return
			end
			Services.TweenService:Create(Card, self.TweenInfo, { GroupTransparency = 0 }):Play()
			Reflow()
			if ProgressFill and ProgressFill.Parent then
				Services.TweenService
					:Create(
						ProgressFill,
						TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
						{
							Size = UDim2.new(0, 0, 1, 0),
						}
					)
					:Play()
			end
		end)
		task.delay(duration, CloseToast)

		return { Close = CloseToast, Instance = Card }
	end

	function TopToast:ClearAll()
		for _, item in ipairs(self.Active) do
			item.Closing = true
			if item.Card and item.Card.Parent then
				item.Card:Destroy()
			end
		end
		table.clear(self.Active)
	end

	return TopToast
end

return {
	CreateSonner = CreateSonner,
	ParseHexColor = ParseHexColor,
	CreateTopToast = CreateTopToast,
}
