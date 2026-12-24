local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local Icons = Assets.Icons
local Interface = require(script.Parent.Parent.Core.Interface)
local Background = require(script.Parent.Background)

return function(MainFrame, Language, Options, WindowRadius, AcrylicEnabled, Title, Logo)
	local header = {}
	local TopBarHeight = 42
	local TopBar = Interface.New("Frame", {
		BackgroundColor3 = Color3.fromRGB(24, 24, 24),
		BackgroundTransparency = if AcrylicEnabled then 1 else 0,
		Size = UDim2.new(1, 0, 0, TopBarHeight),
		ZIndex = 2,
		UICorner = { CornerRadius = WindowRadius },
		Parent = MainFrame,
	})
	local TopBarCover = Interface.New("Frame", {
		BackgroundColor3 = Color3.fromRGB(24, 24, 24),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, math.min(18, WindowRadius.Offset)),
		Visible = not AcrylicEnabled,
		ZIndex = 1,
		Parent = TopBar,
	})
	Interface.New("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.91,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 1),
		Visible = true,
		ZIndex = 3,
		Parent = TopBar,
	})
	header.Icon = Interface.NewIcon(Logo, {
		Name = "Logo",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		ZIndex = 3,
		Parent = TopBar,
	})

	local LogoAnimation = Background.CreateLogoAnimation(MainFrame, function()
		return header.Icon
	end, Options.logoAnimated)
	local HeaderSemiBold = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
	local HeaderMedium = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

	local TitleHolder = Interface.New("Frame", {
		Name = "TitleHolder",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 40, 0.5, 0),
		Size = UDim2.new(1, -245, 0, 22),
		ClipsDescendants = true,
		ZIndex = 3,
		UIListLayout = {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			Padding = UDim.new(0, 6),
		},
		Parent = TopBar,
	})
	local TitleLabel = Language.New("TextLabel", {
		Name = "TitleText",
		Text = Title,
		TextSize = 15,
		FontFace = HeaderSemiBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		LayoutOrder = 1,
		ZIndex = 3,
		Parent = TitleHolder,
	})

	local rawSubtitle = if Options.Subtitle ~= nil then Options.Subtitle else Options.Author
	local subtitleOptions = if type(rawSubtitle) == "table" then rawSubtitle else nil
	local subtitleMessages: { string } = {}
	if subtitleOptions then
		local entries = subtitleOptions.Texts or subtitleOptions.Messages or subtitleOptions
		for _, entry in ipairs(entries :: any) do
			local message = tostring(entry or "")
			if message ~= "" then
				table.insert(subtitleMessages, message)
			end
		end
	elseif type(rawSubtitle) == "string" and rawSubtitle ~= "" then
		subtitleMessages[1] = rawSubtitle
	end

	local running = true
	if #subtitleMessages > 0 then
		Interface.New("TextLabel", {
			Name = "SepText",
			Text = "|",
			TextSize = 13,
			FontFace = HeaderMedium,
			TextColor3 = Color3.fromRGB(110, 110, 115),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = 2,
			ZIndex = 3,
			Parent = TitleHolder,
		})
		local SubtitleLabel = Interface.New("TextLabel", {
			Name = "SubtitleText",
			Text = if #subtitleMessages > 1 then "" else subtitleMessages[1],
			TextSize = 12,
			FontFace = HeaderMedium,
			TextColor3 = Color3.fromRGB(185, 185, 190),
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = 3,
			ZIndex = 3,
			Parent = TitleHolder,
		})
		if #subtitleMessages > 1 then
			local typeSpeed = math.max(0.02, tonumber(subtitleOptions and subtitleOptions.TypeSpeed) or 0.055)
			local eraseSpeed =
				math.max(0.02, tonumber(subtitleOptions and subtitleOptions.EraseSpeed) or 0.03)
			local holdTime = math.max(0.2, tonumber(subtitleOptions and subtitleOptions.HoldTime) or 1.8)
			local function showCharacters(message, length, delay)
				while running and not MainFrame.Visible do
					task.wait(0.3)
				end
				if not running then
					return false
				end
				local boundary = utf8.offset(message, length + 1)
				SubtitleLabel.Text = if boundary then message:sub(1, boundary - 1) else message
				task.wait(delay)
				return running
			end
			task.spawn(function()
				while running do
					for _, message in ipairs(subtitleMessages) do
						local length = utf8.len(message) or 0
						for index = 1, length do
							if not showCharacters(message, index, typeSpeed) then
								return
							end
						end
						task.wait(holdTime)
						for index = length - 1, 0, -1 do
							if not showCharacters(message, index, eraseSpeed) then
								return
							end
						end
					end
				end
			end)
		end
	end

	local TopButtons = Interface.New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 4,
		UIListLayout = {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 4),
		},
		UIPadding = {
			PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 6),
		},
		Parent = TopBar,
	})

	local function CreateTopButton(IconName: string, Order: number, Callback: (() -> ())?)
		local button = Interface.New("ImageButton", {
			LayoutOrder = Order,
			Size = UDim2.fromOffset(26, 26),
			UIPadding = {
				PaddingBottom = UDim.new(0, 5),
				PaddingLeft = UDim.new(0, 5),
				PaddingRight = UDim.new(0, 5),
				PaddingTop = UDim.new(0, 5),
			},
			Parent = TopButtons,
		})
		local icon = Interface.NewIcon(IconName, {
			IconTransparency = 0.45,
			Size = UDim2.fromScale(1, 1),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Parent = button,
		})
		button.MouseEnter:Connect(function()
			Services.TweenService
				:Create(
					icon,
					DefaultTweenInfo,
					Icons.ResolveProperties(icon.ClassName, { IconTransparency = 0.1 })
				)
				:Play()
		end)
		button.MouseLeave:Connect(function()
			Services.TweenService
				:Create(
					icon,
					DefaultTweenInfo,
					Icons.ResolveProperties(icon.ClassName, { IconTransparency = 0.45 })
				)
				:Play()
		end)
		if Callback then
			button.MouseButton1Click:Connect(Callback)
		end
		return button, icon
	end

	function header:Destroy()
		running = false
		LogoAnimation:Destroy()
	end

	function header:SetAcrylic(enabled)
		TopBar.BackgroundTransparency = if enabled then 1 else 0
		TopBarCover.Visible = not enabled
	end

	header.Frame = TopBar
	header.Height = TopBarHeight
	header.LogoAnimation = LogoAnimation
	header.Title = TitleLabel
	header.TitleHolder = TitleHolder
	header.Buttons = TopButtons
	header.AddButton = CreateTopButton
	header.Medium = HeaderMedium
	header.SemiBold = HeaderSemiBold
	return header
end
