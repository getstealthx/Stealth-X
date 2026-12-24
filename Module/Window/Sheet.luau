local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local Interface = require(script.Parent.Parent.Core.Interface)

local HeaderSemiBold = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)

return function(WindowAPI, MainFrame, WindowRadius, Language, SectionClass, GetElementSpacing)
	function WindowAPI:CreateSheet(SheetOpts: {
		Title: string?,
		Desc: string?,
		Width: number?,
		Icon: (string | number)?,
	}?)
		local options = SheetOpts or {}
		local sheetWidth = math.clamp(tonumber(options.Width) or 280, 180, 520)

		local sheetInset = 6
		local sheetRadius = UDim.new(0, math.max(8, WindowRadius.Offset - sheetInset))

		local Backdrop = Interface.New("TextButton", {
			Name = "StealthxSheetBackdrop",
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = "",
			AutoButtonColor = false,
			Visible = false,
			ClipsDescendants = true,
			ZIndex = 40,
			UICorner = { CornerRadius = WindowRadius },
			Parent = MainFrame,
		})

		local Panel = Interface.New("Frame", {
			Name = "SheetPanel",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, sheetWidth + 12, 0, sheetInset),
			Size = UDim2.new(0, sheetWidth, 1, -(sheetInset * 2)),
			BackgroundColor3 = Color3.fromRGB(14, 14, 14),
			BackgroundTransparency = 0.04,
			ZIndex = 42,
			UICorner = { CornerRadius = sheetRadius },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = Backdrop,
		})

		local Header = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 48),
			ZIndex = 43,
			UIPadding = {
				PaddingLeft = UDim.new(0, 14),
				PaddingRight = UDim.new(0, 12),
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 8),
			},
			Parent = Panel,
		})
		local TitleStack = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -30, 1, 0),
			ZIndex = 43,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Vertical,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 2),
			},
			Parent = Header,
		})
		local TitleLabel = Language.New("TextLabel", {
			Text = options.Title or "Inspector",
			TextSize = 14,
			FontFace = HeaderSemiBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, 0, 0, 16),
			ZIndex = 43,
			Parent = TitleStack,
		})
		local descStr = tostring(options.Desc or "")
		local DescriptionLabel = Language.New("TextLabel", {
			Text = descStr,
			TextSize = 11,
			FontFace = Fonts.Inter,
			TextTransparency = 0.45,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Visible = descStr ~= "",
			Size = UDim2.new(1, 0, 0, 14),
			ZIndex = 43,
			Parent = TitleStack,
		})
		local CloseButton = Interface.New("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.94,
			Text = "",
			ZIndex = 44,
			UICorner = { CornerRadius = UDim.new(0, 6) },
			Parent = Header,
		})
		Interface.NewIcon("x", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(13, 13),
			ZIndex = 45,
			Parent = CloseButton,
		})
		Interface.New("Frame", {
			Position = UDim2.fromOffset(0, 48),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.91,
			ZIndex = 43,
			Parent = Panel,
		})

		local Body = Interface.New("ScrollingFrame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 50),
			Size = UDim2.new(1, 0, 1, -50),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Color3.new(1, 1, 1),
			ScrollBarImageTransparency = 0.78,
			ZIndex = 43,
			UIPadding = {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 12),
			},
			UIListLayout = {
				FillDirection = Enum.FillDirection.Vertical,
				Padding = UDim.new(0, GetElementSpacing()),
			},
			Parent = Panel,
		})

		local SheetAPI = SectionClass.new(Body, "Sheet_")
		SheetAPI.Backdrop = Backdrop
		SheetAPI.Panel = Panel
		SheetAPI.Opened = false

		function SheetAPI:Open()
			SheetAPI.Opened = true
			Backdrop.Visible = true
			Services.TweenService
				:Create(
					Backdrop,
					TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 0.45 }
				)
				:Play()
			Services.TweenService
				:Create(
					Panel,
					TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
					{ Position = UDim2.new(1, -sheetInset, 0, sheetInset) }
				)
				:Play()
		end
		function SheetAPI:Close()
			SheetAPI.Opened = false
			Services.TweenService
				:Create(
					Backdrop,
					TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 1 }
				)
				:Play()
			local closeTween = Services.TweenService:Create(
				Panel,
				TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
				{ Position = UDim2.new(1, sheetWidth + 12, 0, sheetInset) }
			)
			closeTween:Play()
			closeTween.Completed:Once(function()
				if not SheetAPI.Opened then
					Backdrop.Visible = false
				end
			end)
		end
		function SheetAPI:SetTitle(t: string)
			TitleLabel.Text = tostring(t or "")
		end
		function SheetAPI:SetDesc(d: string)
			local s = tostring(d or "")
			DescriptionLabel.Text = s
			DescriptionLabel.Visible = s ~= ""
		end

		CloseButton.MouseButton1Click:Connect(function()
			SheetAPI:Close()
		end)
		Backdrop.MouseButton1Click:Connect(function()
			SheetAPI:Close()
		end)
		return SheetAPI
	end
end
