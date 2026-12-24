local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local CreateElementCard = context.CreateElementCard
	local MediumInter = context.MediumInter

	function Section:AddLabel(Text: string, TextSize: number?)
		local label = Language.New("TextLabel", {
			Text = Text,
			TextSize = TextSize or 14,
			TextColor3 = Color3.fromRGB(210, 210, 210),
			Size = UDim2.new(1, 0, 0, 18),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Parent = self.Parent,
		})
		return AttachElementHelpers({
			Instance = label,
			SetText = function(_, newText: string)
				label.Text = newText
			end,
		}, label)
	end

	function Section:AddParagraph(Options: {
		Title: string,
		Content: string?,
		Desc: string?,
		Icon: (string | number)?,
		IconSize: number?,
	})
		local descText = Options.Content or Options.Desc or ""
		local Wrap, TitleLabel, ContentLbl = CreateElementCard(self.Parent, {
			Title = Options.Title,
			Desc = descText,
			Icon = Options.Icon,
			IconSize = Options.IconSize or 28,
			IconAlign = Enum.VerticalAlignment.Top,
			Clickable = false,
		})
		self:_IndexSearch(Options.Title, Wrap)
		return AttachElementHelpers({
			Instance = Wrap,
			SetTitle = function(_, t: string)
				if TitleLabel then
					TitleLabel.Text = t
				end
			end,
			SetContent = function(_, c: string)
				if ContentLbl then
					ContentLbl.Text = c
				end
			end,
			SetDesc = function(_, c: string)
				if ContentLbl then
					ContentLbl.Text = c
				end
			end,
		}, Wrap, Options)
	end

	function Section:AddDivider(Text: string?)
		local Holder = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, if Text and Text ~= "" then 20 else 8),
			Parent = self.Parent,
		})
		if Text and Text ~= "" then
			local LeftLine = Interface.New("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.new(0.5, -36, 0, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.9,
				Parent = Holder,
			})
			local RightLine = Interface.New("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.new(0.5, -36, 0, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.9,
				Parent = Holder,
			})
			local Label = Language.New("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 16),
				Text = Text,
				TextSize = 11,
				FontFace = MediumInter,
				TextColor3 = Color3.new(1, 1, 1),
				TextTransparency = 0.5,
				ZIndex = 2,
				Parent = Holder,
			})
			Label:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				local half = math.ceil(Label.AbsoluteSize.X / 2) + 8
				LeftLine.Size = UDim2.new(0.5, -half, 0, 1)
				RightLine.Size = UDim2.new(0.5, -half, 0, 1)
			end)
		else
			Interface.New("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.9,
				Parent = Holder,
			})
		end
		return Holder
	end

	function Section:AddSpacer(Height: number?)
		return Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, Height or 6),
			Parent = self.Parent,
		})
	end
end
