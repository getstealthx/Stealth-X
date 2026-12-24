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

	function Section:AddAccordion(Options: {
		Items: { { Title: string, Content: string?, Desc: string?, Icon: (string | number)?, Opened: boolean? } },
		Multi: boolean?,
	})
		local options = Options or {}
		local isMulti = options.Multi == true
		local items = options.Items or {}

		local Card = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.96,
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
				PaddingLeft = UDim.new(0, 3),
				PaddingRight = UDim.new(0, 3),
				PaddingTop = UDim.new(0, 3),
				PaddingBottom = UDim.new(0, 3),
			},
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
			Parent = self.Parent,
		})

		local stateList = {}
		local function setOpen(index: number, open: boolean, instant: boolean?)
			local entry = stateList[index]
			if not entry then
				return
			end
			if open and not isMulti then
				for j, other in ipairs(stateList) do
					if j ~= index and other.Opened then
						setOpen(j, false, instant)
					end
				end
			end
			entry.Opened = open
			entry.Body.Visible = open
			local rot = if open then 180 else 0
			if instant then
				entry.Chevron.Rotation = rot
			else
				Services.TweenService:Create(entry.Chevron, DefaultTweenInfo, { Rotation = rot }):Play()
			end
		end

		for i, item in ipairs(items) do
			if i > 1 then
				Interface.New("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.93,
					Size = UDim2.new(1, -12, 0, 1),
					LayoutOrder = i * 2 - 1,
					Parent = Card,
				})
			end
			local Wrap = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = i * 2,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 0) },
				Parent = Card,
			})
			local Header = Interface.New("TextButton", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 32),
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = 1,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
				Parent = Wrap,
			})
			local leftOffset = 0
			if item.Icon then
				Interface.NewIcon(item.Icon, {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = UDim2.fromOffset(14, 14),
					IconTransparency = 0.3,
					Parent = Header,
				})
				leftOffset = 20
			end
			Language.New("TextLabel", {
				Text = tostring(item.Title or ("Item " .. i)),
				TextSize = 13,
				FontFace = SemiBoldInter,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(leftOffset, 0),
				Size = UDim2.new(1, -(leftOffset + 22), 1, 0),
				Parent = Header,
			})
			local chev = Interface.NewIcon("chevron-down", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(14, 14),
				IconTransparency = 0.4,
				Parent = Header,
			})
			local Body = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Visible = false,
				LayoutOrder = 2,
				UIPadding = {
					PaddingLeft = UDim.new(0, 9 + leftOffset),
					PaddingRight = UDim.new(0, 9),
					PaddingTop = UDim.new(0, 2),
					PaddingBottom = UDim.new(0, 9),
				},
				Parent = Wrap,
			})
			local BodyLabel = Language.New("TextLabel", {
				Text = tostring(item.Content or item.Desc or ""),
				TextSize = 12,
				FontFace = MediumInter,
				TextTransparency = 0.38,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Parent = Body,
			})
			Header.MouseEnter:Connect(function()
				Services.TweenService
					:Create(Header, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
					:Play()
			end)
			Header.MouseLeave:Connect(function()
				Services.TweenService:Create(Header, DefaultTweenInfo, { BackgroundTransparency = 1 }):Play()
			end)
			stateList[i] = { Opened = false, Body = Body, BodyLbl = BodyLabel, Chevron = chev }
			Header.MouseButton1Click:Connect(function()
				setOpen(i, not stateList[i].Opened, false)
			end)
			if item.Opened then
				setOpen(i, true, true)
			end
		end

		return AttachElementHelpers({
			Instance = Card,
			Open = function(_, index: number)
				setOpen(index, true, false)
			end,
			Close = function(_, index: number)
				setOpen(index, false, false)
			end,
			Toggle = function(_, index: number)
				if stateList[index] then
					setOpen(index, not stateList[index].Opened, false)
				end
			end,
			SetContent = function(_, index: number, content: string)
				if stateList[index] then
					stateList[index].BodyLbl.Text = tostring(content or "")
				end
			end,
		}, Card, options)
	end
end
