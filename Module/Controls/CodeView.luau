local Host = require(script.Parent.Parent.Core.Host)
local copyToClipboard = Host.copyToClipboard
local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local Interface = require(script.Parent.Parent.Core.Interface)
local Highlighter = require(script.Parent.Parent.Core.Highlighter)

return function(Section, context)
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddCodeView(Code: string, Height: number?, Title: string?, OnCopy: ((string) -> ())?)
		local currentCode = Code or ""
		local Card = Interface.New("Frame", {
			BackgroundColor3 = Color3.fromRGB(8, 8, 8),
			BackgroundTransparency = 0.55,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.9,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 0) },
			Parent = self.Parent,
		})

		local Header = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 28),
			LayoutOrder = 1,
			UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) },
			Parent = Card,
		})
		Interface.New("Frame", {
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.92,
			LayoutOrder = 2,
			Parent = Card,
		})
		local TitleLabel = Language.New("TextLabel", {
			Text = Title or "Luau",
			TextSize = 12,
			FontFace = SemiBoldInter,
			TextTransparency = 0.35,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ClipsDescendants = true,
			Size = UDim2.new(1, -68, 1, 0),
			Parent = Header,
		})

		local CopyButton = Interface.New("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 20),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.94,
			Text = "",
			UICorner = { CornerRadius = UDim.new(0, 6) },
			UIPadding = { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) },
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 4),
			},
			Parent = Header,
		})
		local CopyIcon = Interface.NewIcon("copy", {
			Size = UDim2.fromOffset(12, 12),
			IconTransparency = 0.25,
			LayoutOrder = 1,
			Parent = CopyButton,
		})
		local CopyLabel = Interface.New("TextLabel", {
			Text = "Copy",
			TextSize = 11,
			FontFace = MediumInter,
			TextTransparency = 0.25,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 14),
			LayoutOrder = 2,
			Parent = CopyButton,
		})
		CopyButton.Visible = type(OnCopy) == "function" or copyToClipboard ~= nil
		CopyButton.MouseEnter:Connect(function()
			Services.TweenService
				:Create(CopyButton, DefaultTweenInfo, { BackgroundTransparency = 0.88 })
				:Play()
		end)
		CopyButton.MouseLeave:Connect(function()
			Services.TweenService
				:Create(CopyButton, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
				:Play()
		end)
		CopyButton.MouseButton1Click:Connect(function()
			local copy = OnCopy or copyToClipboard
			if not copy or not pcall(copy, currentCode) then
				return
			end
			CopyIcon = Interface.SetIcon(CopyIcon, "check")
			CopyLabel.Text = "Copied"
			task.delay(1.4, function()
				if CopyLabel and CopyLabel.Parent then
					CopyIcon = Interface.SetIcon(CopyIcon, "copy")
					CopyLabel.Text = "Copy"
				end
			end)
		end)

		local Box = Interface.New("ScrollingFrame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, Height or 110),
			AutomaticCanvasSize = Enum.AutomaticSize.XY,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			LayoutOrder = 3,
			UIPadding = {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 8),
			},
			Parent = Card,
		})
		local Label = Interface.New("TextLabel", {
			FontFace = Fonts.Mono,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.fromScale(0, 0),
			Text = Highlighter.Run(currentCode),
			Parent = Box,
		})
		return AttachElementHelpers({
			Instance = Card,
			SetTitle = function(_, newTitle: string)
				TitleLabel.Text = tostring(newTitle or "")
			end,
			SetCode = function(_, newCode: string)
				currentCode = newCode or ""
				Label.Text = Highlighter.Run(currentCode)
			end,
		}, Card)
	end
end
