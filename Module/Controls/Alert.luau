local Runtime = require(script.Parent.Parent.Core.Runtime)
local Radius = Runtime.Radius
local Assets = require(script.Parent.Parent.Core.Assets)
local Icons = Assets.Icons
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddAlert(Options: {
		Title: string?,
		Content: string?,
		Desc: string?,
		Variant: ("default" | "info" | "success" | "warning" | "error")?,
		Icon: (string | number)?,
	})
		local options = Options or {}
		local variantStyles = {
			default = { Color = Color3.new(1, 1, 1), BgTrans = 0.955, StrokeTrans = 0.89, Icon = "info" },
			info = { Color = Color3.fromRGB(96, 165, 250), BgTrans = 0.92, StrokeTrans = 0.72, Icon = "info" },
			success = {
				Color = Color3.fromRGB(74, 222, 128),
				BgTrans = 0.92,
				StrokeTrans = 0.72,
				Icon = "check",
			},
			warning = {
				Color = Color3.fromRGB(251, 191, 36),
				BgTrans = 0.92,
				StrokeTrans = 0.72,
				Icon = "triangle-alert",
			},
			error = {
				Color = Color3.fromRGB(248, 113, 113),
				BgTrans = 0.92,
				StrokeTrans = 0.72,
				Icon = "circle-x",
			},
		}

		local currentVariant = variantStyles[options.Variant or "default"] and (options.Variant or "default")
			or "default"
		local style = variantStyles[currentVariant]

		local Card = Interface.New("Frame", {
			BackgroundColor3 = style.Color,
			BackgroundTransparency = style.BgTrans,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UICorner = { CornerRadius = Radius.Control },
			UIPadding = {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 10),
			},
			Parent = self.Parent,
		})
		local Stroke = Interface.New("UIStroke", {
			Color = style.Color,
			Transparency = style.StrokeTrans,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = Card,
		})

		local icon = Interface.NewIcon(options.Icon or style.Icon, {
			Position = UDim2.fromOffset(0, 2),
			Size = UDim2.fromOffset(15, 15),
			IconColor3 = style.Color,
			IconTransparency = 0.1,
			Parent = Card,
		})

		local textColumn = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(23, 0),
			Size = UDim2.new(1, -23, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 3) },
			Parent = Card,
		})

		local TitleLabel = Language.New("TextLabel", {
			Text = options.Title or "Notice",
			TextSize = 13,
			FontFace = SemiBoldInter,
			TextColor3 = if currentVariant == "default" then Color3.new(1, 1, 1) else style.Color,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
			Parent = textColumn,
		})

		local descStr = options.Content or options.Desc or ""
		local DescriptionLabel = Language.New("TextLabel", {
			Text = descStr,
			TextSize = 12,
			FontFace = MediumInter,
			TextTransparency = 0.3,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Visible = descStr ~= "",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
			Parent = textColumn,
		})

		local AlertAPI: any = { Instance = Card }
		function AlertAPI:SetTitle(t: string)
			TitleLabel.Text = tostring(t or "")
		end
		function AlertAPI:SetContent(c: string)
			local s = tostring(c or "")
			DescriptionLabel.Text = s
			DescriptionLabel.Visible = s ~= ""
		end
		AlertAPI.SetDesc = AlertAPI.SetContent
		function AlertAPI:SetVariant(v: string)
			local nextStyle = variantStyles[v] or variantStyles.default
			currentVariant = if variantStyles[v] then v else "default"
			Card.BackgroundColor3 = nextStyle.Color
			Card.BackgroundTransparency = nextStyle.BgTrans
			Stroke.Color = nextStyle.Color
			Stroke.Transparency = nextStyle.StrokeTrans
			TitleLabel.TextColor3 = if currentVariant == "default"
				then Color3.new(1, 1, 1)
				else nextStyle.Color
			if not options.Icon then
				icon = Interface.SetIcon(icon, nextStyle.Icon)
			end
			pcall(function()
				for k, value in
					pairs(Icons.ResolveProperties(icon.ClassName, { IconColor3 = nextStyle.Color }))
				do
					(icon :: any)[k] = value
				end
			end)
		end

		self:_IndexSearch(options.Title or "Alert", Card)
		return AttachElementHelpers(AlertAPI, Card, options)
	end
end
