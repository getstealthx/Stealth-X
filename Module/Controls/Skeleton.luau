local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local Radius = Runtime.Radius
local watchVisibility = Runtime.watchVisibility
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local AttachElementHelpers = context.AttachElementHelpers

	function Section:AddSkeleton(Options: { Lines: number?, Height: number?, Avatar: boolean? }?)
		local options = Options or {}
		local lines = math.max(1, math.floor(tonumber(options.Lines) or 3))
		local lineHeight = tonumber(options.Height) or 12

		local Card = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.965,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.92,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = {
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
				PaddingTop = UDim.new(0, 11),
				PaddingBottom = UDim.new(0, 11),
			},
			Parent = self.Parent,
		})

		local bars = {}
		local leftPad = 0
		if options.Avatar then
			local av = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.9,
				Size = UDim2.fromOffset(32, 32),
				UICorner = { CornerRadius = Radius.Pill },
				Parent = Card,
			})
			table.insert(bars, av)
			leftPad = 42
		end

		local Stack = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(leftPad, 0),
			Size = UDim2.new(1, -leftPad, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 7) },
			Parent = Card,
		})

		for i = 1, lines do
			local widthScale = if i == 1 then 0.55 elseif i == lines then 0.72 else 1
			local bar = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.9,
				Size = UDim2.new(widthScale, 0, 0, lineHeight),
				LayoutOrder = i,
				UICorner = { CornerRadius = UDim.new(0, 5) },
				Parent = Stack,
			})
			table.insert(bars, bar)
		end

		local alive, shown = true, false
		watchVisibility(Card, function(value)
			shown = value
		end)
		Card.AncestryChanged:Connect(function(_, parent)
			if not parent then
				alive = false
			end
		end)
		task.spawn(function()
			local pulseInfo = TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			local bright = false
			while alive and Card.Parent do
				if shown then
					bright = not bright
					local targetTransparency = if bright then 0.84 else 0.93
					for _, bar in ipairs(bars) do
						if bar and bar.Parent then
							Services.TweenService
								:Create(bar, pulseInfo, { BackgroundTransparency = targetTransparency })
								:Play()
						end
					end
				end
				task.wait(0.88)
			end
		end)

		return AttachElementHelpers({
			Instance = Card,
			SetVisible = function(_, vis: boolean)
				Card.Visible = vis == true
			end,
		}, Card, options)
	end
end
