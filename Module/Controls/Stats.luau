local Runtime = require(script.Parent.Parent.Core.Runtime)
local Radius = Runtime.Radius
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddStats(Items: {
		{
			Title: string?,
			Label: string?,
			Value: any?,
			Subtext: string?,
			Desc: string?,
			Icon: (string | number)?,
		}
	})
		local list = Items or {}
		local count = math.max(1, #list)
		local gap = 6
		local Row = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				Padding = UDim.new(0, gap),
			},
			Parent = self.Parent,
		})

		local statObjs = {}
		for i, item in ipairs(list) do
			local card = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.955,
				Size = UDim2.new(1 / count, -(gap * (count - 1)) / count, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = i,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					PaddingTop = UDim.new(0, 9),
					PaddingBottom = UDim.new(0, 9),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 3) },
				Parent = Row,
			})
			local TopRow = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 15),
				LayoutOrder = 1,
				Parent = card,
			})
			local TitleLabel = Language.New("TextLabel", {
				Text = tostring(item.Title or item.Label or "Metric"),
				TextSize = 11,
				FontFace = MediumInter,
				TextTransparency = 0.42,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Size = UDim2.new(1, if item.Icon then -18 else 0, 1, 0),
				Parent = TopRow,
			})
			if item.Icon then
				Interface.NewIcon(item.Icon, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, 0, 0.5, 0),
					Size = UDim2.fromOffset(13, 13),
					IconTransparency = 0.4,
					Parent = TopRow,
				})
			end
			local ValueLabel = Interface.New("TextLabel", {
				Text = tostring(item.Value or "0"),
				TextSize = 18,
				FontFace = SemiBoldInter,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Size = UDim2.new(1, 0, 0, 22),
				LayoutOrder = 2,
				Parent = card,
			})
			local subtitle = tostring(item.Subtext or item.Desc or "")
			local SubtitleLabel = Language.New("TextLabel", {
				Text = subtitle,
				TextSize = 11,
				FontFace = MediumInter,
				TextTransparency = 0.5,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Visible = subtitle ~= "",
				Size = UDim2.new(1, 0, 0, 14),
				LayoutOrder = 3,
				Parent = card,
			})
			local obj = AttachElementHelpers({
				Instance = card,
				SetTitle = function(_, t: string)
					TitleLabel.Text = tostring(t or "")
				end,
				SetValue = function(_, v: any)
					ValueLabel.Text = tostring(v or "")
				end,
				SetSubtext = function(_, s: string)
					local str = tostring(s or "")
					SubtitleLabel.Text = str
					SubtitleLabel.Visible = str ~= ""
				end,
			}, card, item)
			table.insert(statObjs, obj)
		end

		return AttachElementHelpers({
			Instance = Row,
			Stats = statObjs,
		}, Row)
	end

	function Section:AddStat(Options: {
		Title: string?,
		Label: string?,
		Value: any?,
		Subtext: string?,
		Desc: string?,
		Icon: (string | number)?,
	})
		local row = self:AddStats({ Options or {} })
		return row.Stats[1]
	end
end
