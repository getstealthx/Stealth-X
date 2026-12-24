local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter

	local badgeVariants = {
		default = {
			Bg = Color3.new(1, 1, 1),
			BgTrans = 0.1,
			Text = Color3.fromRGB(14, 14, 14),
			StrokeTrans = 1,
		},
		secondary = {
			Bg = Color3.new(1, 1, 1),
			BgTrans = 0.9,
			Text = Color3.new(1, 1, 1),
			StrokeTrans = 0.88,
		},
		outline = { Bg = Color3.new(1, 1, 1), BgTrans = 1, Text = Color3.new(1, 1, 1), StrokeTrans = 0.8 },
		success = {
			Bg = Color3.fromRGB(74, 222, 128),
			BgTrans = 0.86,
			Text = Color3.fromRGB(134, 239, 172),
			StrokeTrans = 0.68,
		},
		warning = {
			Bg = Color3.fromRGB(251, 191, 36),
			BgTrans = 0.86,
			Text = Color3.fromRGB(253, 224, 71),
			StrokeTrans = 0.68,
		},
		error = {
			Bg = Color3.fromRGB(248, 113, 113),
			BgTrans = 0.86,
			Text = Color3.fromRGB(252, 165, 165),
			StrokeTrans = 0.68,
		},
	}

	local function buildBadgePill(
		parent: Instance,
		options: {
			Text: string?,
			Title: string?,
			Icon: (string | number)?,
			Variant: string?,
			Color: Color3?,
		},
		order: number?
	)
		local style = badgeVariants[options.Variant or "secondary"] or badgeVariants.secondary
		local backgroundColor = options.Color or style.Bg
		local Pill = Interface.New("Frame", {
			BackgroundColor3 = backgroundColor,
			BackgroundTransparency = if options.Color then 0.86 else style.BgTrans,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 22),
			LayoutOrder = order or 1,
			UICorner = { CornerRadius = UDim.new(1, 0) },
			UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 4),
			},
			Parent = parent,
		})
		local Stroke = Interface.New("UIStroke", {
			Color = backgroundColor,
			Transparency = if options.Color then 0.68 else style.StrokeTrans,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = Pill,
		})
		local textColor = options.Color or style.Text
		if options.Icon then
			Interface.NewIcon(options.Icon, {
				Size = UDim2.fromOffset(11, 11),
				IconColor3 = textColor,
				LayoutOrder = 1,
				Parent = Pill,
			})
		end
		local Label = Language.New("TextLabel", {
			Text = tostring(options.Text or options.Title or "Badge"),
			TextSize = 11,
			FontFace = SemiBoldInter,
			TextColor3 = textColor,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 14),
			LayoutOrder = 2,
			Parent = Pill,
		})
		return {
			Instance = Pill,
			SetText = function(_, t: string)
				Label.Text = tostring(t or "")
			end,
			SetVariant = function(_, v: string)
				local nextStyle = badgeVariants[v] or badgeVariants.secondary
				Pill.BackgroundColor3 = nextStyle.Bg
				Pill.BackgroundTransparency = nextStyle.BgTrans
				Stroke.Color = nextStyle.Bg
				Stroke.Transparency = nextStyle.StrokeTrans
				Label.TextColor3 = nextStyle.Text
			end,
		}
	end

	function Section:AddBadges(List: {
		{
			Text: string?,
			Title: string?,
			Icon: (string | number)?,
			Variant: string?,
			Color: Color3?,
		} | string
	})
		local Row = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Wraps = true,
				Padding = UDim.new(0, 6),
			},
			Parent = self.Parent,
		})
		local created = {}
		for i, item in ipairs(List or {}) do
			local options = if type(item) == "table" then item else { Text = tostring(item) }
			table.insert(created, buildBadgePill(Row, options, i))
		end
		return AttachElementHelpers({
			Instance = Row,
			Badges = created,
			Add = function(_, options)
				local b = buildBadgePill(
					Row,
					if type(options) == "table" then options else { Text = tostring(options) },
					#created + 1
				)
				table.insert(created, b)
				return b
			end,
			Clear = function(_)
				for _, child in ipairs(Row:GetChildren()) do
					if child:IsA("GuiObject") then
						child:Destroy()
					end
				end
				table.clear(created)
			end,
		}, Row)
	end

	function Section:AddBadge(Options: {
		Text: string?,
		Title: string?,
		Icon: (string | number)?,
		Variant: string?,
		Color: Color3?,
	} | string)
		local options = if type(Options) == "table" then Options else { Text = tostring(Options) }
		local row = self:AddBadges({ options })
		return row.Badges[1]
	end
end
