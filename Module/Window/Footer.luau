local Host = require(script.Parent.Parent.Core.Host)
local IdentifyExecutorName = Host.IdentifyExecutorName
local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local LocalPlayer = Runtime.LocalPlayer
local Radius = Runtime.Radius
local TrackConnection = Runtime.TrackConnection
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Parent.Core.Interface)

return function(WindowAPI, MainFrame, Options, ShowFooter, WindowConnections)
	Interface.New("Frame", {
		Name = "FooterDivider",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.91,
		Position = UDim2.new(0, 0, 1, -38),
		Size = UDim2.new(1, 0, 0, 1),
		Visible = ShowFooter,
		ZIndex = 3,
		Parent = MainFrame,
	})
	local FooterFrame = Interface.New("Frame", {
		Name = "FooterFrame",
		BackgroundTransparency = 1,
		Position = UDim2.new(0, 0, 1, -37),
		Size = UDim2.new(1, 0, 0, 37),
		Visible = ShowFooter,
		ZIndex = 3,
		Parent = MainFrame,
	})

	local userOptions = if type(Options.User) == "table" then Options.User else {}
	local showUser = userOptions.Enabled ~= false
	local isAnonymous = userOptions.Anonymous == true
	local MediumFooterFont = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

	local UserContainer = Interface.New("Frame", {
		Name = "UserContainer",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.new(0, 190, 0, 26),
		BackgroundTransparency = 1,
		Visible = showUser,
		Parent = FooterFrame,
	})
	local AvatarImage = Interface.New("ImageLabel", {
		Name = "AvatarImage",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Color3.fromRGB(28, 28, 32),
		BackgroundTransparency = 0.2,
		ScaleType = Enum.ScaleType.Fit,
		Image = "",
		UICorner = { CornerRadius = Radius.Pill },
		UIStroke = {
			Color = Color3.new(1, 1, 1),
			Transparency = 0.88,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		},
		Parent = UserContainer,
	})
	if
		ShowFooter
		and showUser
		and not isAnonymous
		and LocalPlayer
		and LocalPlayer.UserId
		and LocalPlayer.UserId > 0
	then
		task.spawn(function()
			local ok, thumbnail = pcall(
				Services.Players.GetUserThumbnailAsync,
				Services.Players,
				LocalPlayer.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size48x48
			)
			if ok and thumbnail and thumbnail ~= "" and AvatarImage and AvatarImage.Parent then
				AvatarImage.Image = thumbnail
			end
		end)
	end
	local playerName = if isAnonymous
		then "Anonymous"
		else ((LocalPlayer and (LocalPlayer.DisplayName or LocalPlayer.Name)) or "User")
	Interface.New("TextLabel", {
		Name = "UserNameLabel",
		FontFace = MediumFooterFont,
		Text = "Welcome, " .. playerName,
		TextColor3 = Color3.fromRGB(215, 215, 220),
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 32, 0.5, 0),
		Size = UDim2.new(1, -32, 1, 0),
		Parent = UserContainer,
	})

	local BadgesContainer = Interface.New("Frame", {
		Name = "BadgesContainer",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(1, -210, 0, 24),
		BackgroundTransparency = 1,
		Parent = FooterFrame,
		UIListLayout = {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
		},
	})

	local function CreateFooterBadge(options: {
		Title: string?,
		Text: string?,
		Icon: (string | number)?,
		Color: Color3?,
		LayoutOrder: number?,
	})
		local textColor = options.Color or Color3.fromRGB(195, 195, 200)
		local BadgeFrame = Interface.New("Frame", {
			Name = "FooterBadge",
			LayoutOrder = options.LayoutOrder or 0,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 22),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.945,
			UICorner = { CornerRadius = UDim.new(0, 6) },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.9,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 4),
			},
			Parent = BadgesContainer,
		})
		if options.Icon and options.Icon ~= "" then
			Interface.NewIcon(NormalizeIcon(options.Icon), {
				Size = UDim2.fromOffset(12, 12),
				IconColor3 = textColor,
				IconTransparency = 0.15,
				LayoutOrder = 1,
				Parent = BadgeFrame,
			})
		end
		local BadgeText = Interface.New("TextLabel", {
			FontFace = MediumFooterFont,
			Text = tostring(options.Title or options.Text or "Badge"),
			TextColor3 = textColor,
			TextSize = 11,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 1, 0),
			LayoutOrder = 2,
			Parent = BadgeFrame,
		})
		return {
			Instance = BadgeFrame,
			Label = BadgeText,
			SetText = function(_, t: string)
				BadgeText.Text = tostring(t)
			end,
			SetColor = function(_, c: Color3)
				BadgeText.TextColor3 = c
			end,
			Destroy = function(_)
				BadgeFrame:Destroy()
			end,
		}
	end

	local hostName = if Options.ExecutorBadge == true then IdentifyExecutorName() else ""
	local ExecBadge = CreateFooterBadge({
		Title = hostName,
		Icon = "cpu",
		LayoutOrder = 10,
	})
	ExecBadge.Instance.Visible = Options.ExecutorBadge == true

	local FpsBadge = CreateFooterBadge({
		Title = "60 FPS",
		Icon = "activity",
		LayoutOrder = 20,
	})
	if Options.FpsBadge == false then
		FpsBadge.Instance.Visible = false
	end

	if ShowFooter and Options.FpsBadge ~= false then
		local fpsAlive = true
		TrackConnection(
			MainFrame.Destroying:Connect(function()
				fpsAlive = false
			end),
			WindowConnections
		)
		task.spawn(function()
			local runService = Services.RunService
			while fpsAlive and MainFrame.Parent do
				if MainFrame.Visible and FpsBadge.Instance.Visible then
					local dt = runService.RenderStepped:Wait()
					if fpsAlive and dt and dt > 0 then
						FpsBadge:SetText(tostring(math.floor(1 / dt + 0.5)) .. " FPS")
					end
				end
				task.wait(0.8)
			end
		end)
	end

	WindowAPI.Footer = FooterFrame
	WindowAPI.ExecBadge = ExecBadge
	WindowAPI.FpsBadge = FpsBadge
	function WindowAPI:AddBadge(badgeConfig: {
		Title: string?,
		Text: string?,
		Icon: (string | number)?,
		Color: Color3?,
		LayoutOrder: number?,
	})
		return CreateFooterBadge(badgeConfig or {})
	end
	WindowAPI.Badge = WindowAPI.AddBadge
end
