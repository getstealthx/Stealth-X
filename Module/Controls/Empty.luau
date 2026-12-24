local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddEmpty(Options: {
		Title: string?,
		Desc: string?,
		Content: string?,
		Icon: (string | number)?,
		Action: { Title: string?, Text: string?, Icon: (string | number)?, Callback: (() -> ())? }?,
	}?)
		local options = Options or {}
		local Card = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.965,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.9,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = {
				PaddingLeft = UDim.new(0, 16),
				PaddingRight = UDim.new(0, 16),
				PaddingTop = UDim.new(0, 18),
				PaddingBottom = UDim.new(0, 18),
			},
			UIListLayout = {
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 6),
			},
			Parent = self.Parent,
		})

		local IconWrap = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.93,
			Size = UDim2.fromOffset(34, 34),
			LayoutOrder = 1,
			UICorner = { CornerRadius = UDim.new(0, 9) },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.89,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = Card,
		})
		Interface.NewIcon(options.Icon or "inbox", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(16, 16),
			IconTransparency = 0.25,
			Parent = IconWrap,
		})

		local TitleLabel = Language.New("TextLabel", {
			Text = options.Title or "Nothing here yet",
			TextSize = 13,
			FontFace = SemiBoldInter,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
			Parent = Card,
		})
		local description = options.Desc or options.Content or ""
		local DescriptionLabel = Language.New("TextLabel", {
			Text = description,
			TextSize = 12,
			FontFace = MediumInter,
			TextTransparency = 0.45,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextWrapped = true,
			Visible = description ~= "",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 3,
			Parent = Card,
		})

		if type(options.Action) == "table" then
			local action = options.Action
			local ActionButton = Interface.New("TextButton", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.9,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 26),
				Text = "",
				LayoutOrder = 4,
				UICorner = { CornerRadius = UDim.new(0, 7) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.86,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
				},
				Parent = Card,
			})
			if action.Icon then
				Interface.NewIcon(
					action.Icon,
					{ Size = UDim2.fromOffset(12, 12), LayoutOrder = 1, Parent = ActionButton }
				)
			end
			Language.New("TextLabel", {
				Text = action.Title or action.Text or "Action",
				TextSize = 12,
				FontFace = SemiBoldInter,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 16),
				LayoutOrder = 2,
				Parent = ActionButton,
			})
			ActionButton.MouseEnter:Connect(function()
				Services.TweenService
					:Create(ActionButton, DefaultTweenInfo, { BackgroundTransparency = 0.83 })
					:Play()
			end)
			ActionButton.MouseLeave:Connect(function()
				Services.TweenService
					:Create(ActionButton, DefaultTweenInfo, { BackgroundTransparency = 0.9 })
					:Play()
			end)
			ActionButton.MouseButton1Click:Connect(function()
				if type(action.Callback) == "function" then
					action.Callback()
				end
			end)
		end

		return AttachElementHelpers({
			Instance = Card,
			SetTitle = function(_, t: string)
				TitleLabel.Text = tostring(t or "")
			end,
			SetDesc = function(_, d: string)
				local s = tostring(d or "")
				DescriptionLabel.Text = s
				DescriptionLabel.Visible = s ~= ""
			end,
			SetVisible = function(_, vis: boolean)
				Card.Visible = vis == true
			end,
		}, Card, options)
	end
end
