local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Assets = require(script.Parent.Parent.Core.Assets)
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddProgressBar(
		flagName: string,
		Options: {
			Text: string?,
			Title: string?,
			Desc: string?,
			Icon: (string | number)?,
			Min: number?,
			Max: number?,
			Default: number?,
			Value: number?,
			Suffix: string?,
			ShowPercentage: boolean?,
			Color: Color3?,
		}
	)
		local labelText = Options.Text or Options.Title or "Progress"
		local Min = Options.Min or 0
		local Max = Options.Max or 100
		local Suffix = Options.Suffix
		local ShowPct = Options.ShowPercentage ~= false
		local initialValue = math.clamp(Options.Value or Options.Default or Min, Min, Max)

		local Bar = {
			Type = "ProgressBar",
			Idx = self.Prefix .. flagName,
			Min = Min,
			Max = Max,
			Value = initialValue,
		}

		local Container = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.955,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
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
				PaddingTop = UDim.new(0, 9),
				PaddingBottom = UDim.new(0, 10),
			},
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 8) },
			Parent = self.Parent,
		})

		local Header = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
			Parent = Container,
		})
		local TitleStack = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -72, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
			Parent = Header,
		})
		local TitleLabel = Language.New("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = labelText,
			TextSize = 14,
			FontFace = SemiBoldInter,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = TitleStack,
		})
		local DescriptionLabel
		if Options.Desc and Options.Desc ~= "" then
			DescriptionLabel = Language.New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = Options.Desc,
				TextSize = 12,
				FontFace = MediumInter,
				TextTransparency = 0.45,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = TitleStack,
			})
		end
		local ValueLabel = Interface.New("TextLabel", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0, 68, 0, 18),
			Text = "",
			TextSize = 13,
			FontFace = MediumInter,
			TextTransparency = 0.3,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = Header,
		})

		local Track = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.86,
			Size = UDim2.new(1, 0, 0, 6),
			LayoutOrder = 2,
			UICorner = { CornerRadius = Radius.Pill },
			Parent = Container,
		})
		local Fill = Interface.New("Frame", {
			BackgroundColor3 = Options.Color or Color3.fromRGB(240, 240, 240),
			Size = UDim2.fromScale(0, 1),
			UICorner = { CornerRadius = Radius.Pill },
			Parent = Track,
		})

		local function Render(instant: boolean?)
			local fraction = if Bar.Max == Bar.Min
				then 0
				else math.clamp((Bar.Value - Bar.Min) / (Bar.Max - Bar.Min), 0, 1)
			if Suffix ~= nil then
				ValueLabel.Text = tostring(Bar.Value) .. Suffix
			elseif ShowPct then
				ValueLabel.Text = string.format("%d%%", math.floor(fraction * 100 + 0.5))
			else
				ValueLabel.Text = string.format("%s / %s", tostring(Bar.Value), tostring(Bar.Max))
			end
			if instant then
				Fill.Size = UDim2.fromScale(fraction, 1)
			else
				Services.TweenService
					:Create(Fill, DefaultTweenInfo, { Size = UDim2.fromScale(fraction, 1) })
					:Play()
			end
		end

		function Bar:SetValue(v: number)
			Bar.Value = math.clamp(v, Bar.Min, Bar.Max)
			Render(false)
		end
		function Bar:SetMax(m: number)
			Bar.Max = m
			Bar.Value = math.clamp(Bar.Value, Bar.Min, Bar.Max)
			Render(false)
		end
		function Bar:SetTitle(t: string)
			TitleLabel.Text = t
		end
		function Bar:SetDesc(d: string)
			if DescriptionLabel then
				DescriptionLabel.Text = d
			end
		end

		AttachElementHelpers(Bar, Container, Options)
		Render(true)
		self:_IndexSearch(labelText, Container)
		return Bar
	end

	function Section:AddImage(Options: {
		Title: string?,
		Desc: string?,
		Image: string | number,
		Height: number?,
		AspectRatio: number?,
		ScaleType: Enum.ScaleType?,
		CornerRadius: UDim?,
	})
		local Card = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.955,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.91,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = {
				PaddingLeft = UDim.new(0, 9),
				PaddingRight = UDim.new(0, 9),
				PaddingTop = UDim.new(0, 9),
				PaddingBottom = UDim.new(0, 9),
			},
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6) },
			Parent = self.Parent,
		})

		local TitleLabel, DescriptionLabel
		if (Options.Title and Options.Title ~= "") or (Options.Desc and Options.Desc ~= "") then
			local Header = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = Card,
			})
			if Options.Title and Options.Title ~= "" then
				TitleLabel = Language.New("TextLabel", {
					Text = Options.Title,
					TextSize = 14,
					FontFace = SemiBoldInter,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Parent = Header,
				})
			end
			if Options.Desc and Options.Desc ~= "" then
				DescriptionLabel = Language.New("TextLabel", {
					Text = Options.Desc,
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.45,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Parent = Header,
				})
			end
		end

		local Img = Interface.New("ImageLabel", {
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.4,
			Size = UDim2.new(1, 0, 0, Options.Height or 130),
			Image = NormalizeIcon(Options.Image),
			ScaleType = Options.ScaleType or Enum.ScaleType.Crop,
			ClipsDescendants = true,
			LayoutOrder = 2,
			UICorner = { CornerRadius = Options.CornerRadius or UDim.new(0, 8) },
			Parent = Card,
		})
		if Options.AspectRatio then
			Interface.New("UIAspectRatioConstraint", { AspectRatio = Options.AspectRatio, Parent = Img })
		end

		if Options.Title then
			self:_IndexSearch(Options.Title, Card)
		end
		return AttachElementHelpers({
			Instance = Card,
			ImageLabel = Img,
			SetImage = function(_, newImg: string | number)
				Img.Image = NormalizeIcon(newImg)
			end,
			SetTitle = function(_, t: string)
				if TitleLabel then
					TitleLabel.Text = t
				end
			end,
			SetDesc = function(_, d: string)
				if DescriptionLabel then
					DescriptionLabel.Text = d
				end
			end,
		}, Card, Options)
	end
end
