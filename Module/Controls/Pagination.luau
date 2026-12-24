local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Assets = require(script.Parent.Parent.Core.Assets)
local Icons = Assets.Icons
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddPagination(Options: {
		Page: number?,
		Total: number?,
		MaxVisible: number?,
		PrevText: string?,
		NextText: string?,
		Callback: ((page: number) -> ())?,
	}?)
		local options = Options or {}
		local totalPages = math.max(1, math.floor(tonumber(options.Total) or 1))
		local currentPage = math.clamp(math.floor(tonumber(options.Page) or 1), 1, totalPages)
		local maxVisible = math.max(3, math.floor(tonumber(options.MaxVisible) or 5))
		local onChange = options.Callback

		local Card = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.955,
			Size = UDim2.new(1, 0, 0, 36),
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.91,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) },
			Parent = self.Parent,
		})

		local Row = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 4),
			},
			Parent = Card,
		})

		local pagination: any = {
			Instance = Card,
			Page = currentPage,
			Total = totalPages,
		}

		local function makeNavButton(
			label: string,
			iconName: string,
			iconFirst: boolean,
			order: number,
			onClick: () -> ()
		)
			local button = Interface.New("TextButton", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.96,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 24),
				Text = "",
				LayoutOrder = order,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				},
				Parent = Row,
			})
			local ico = Interface.NewIcon(iconName, {
				Size = UDim2.fromOffset(12, 12),
				IconTransparency = 0.25,
				LayoutOrder = if iconFirst then 1 else 2,
				Parent = button,
			})
			local lbl = Interface.New("TextLabel", {
				Text = label,
				TextSize = 12,
				FontFace = MediumInter,
				TextTransparency = 0.2,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 16),
				LayoutOrder = if iconFirst then 2 else 1,
				Parent = button,
			})
			button.MouseEnter:Connect(function()
				if button.Active then
					Services.TweenService
						:Create(button, DefaultTweenInfo, { BackgroundTransparency = 0.89 })
						:Play()
				end
			end)
			button.MouseLeave:Connect(function()
				Services.TweenService
					:Create(button, DefaultTweenInfo, { BackgroundTransparency = 0.96 })
					:Play()
			end)
			button.MouseButton1Click:Connect(function()
				if pagination.Locked or not button.Active then
					return
				end
				onClick()
			end)
			return button, lbl, ico
		end

		local PagesHolder = Interface.New("Frame", {
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 24),
			LayoutOrder = 2,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 3),
			},
			Parent = Row,
		})

		local previousButton, previousLabel, previousIcon
		local nextButton, nextLabel, nextIcon

		local function setNavEnabled(button, lbl, ico, isEnabled: boolean)
			button.Active = isEnabled
			button.AutoButtonColor = isEnabled
			lbl.TextTransparency = if isEnabled then 0.2 else 0.7
			if ico then
				pcall(function()
					for k, v in
						pairs(
							Icons.ResolveProperties(
								ico.ClassName,
								{ IconTransparency = if isEnabled then 0.25 else 0.72 }
							)
						)
					do
						(ico :: any)[k] = v
					end
				end)
			end
		end

		local function buildVisiblePages(curr: number, tot: number, cap: number): { any }
			if tot <= cap then
				local out = {}
				for i = 1, tot do
					table.insert(out, i)
				end
				return out
			end
			local out: { any } = { 1 }
			local inner = math.max(1, cap - 2)
			local half = math.floor(inner / 2)
			local startP = math.max(2, curr - half)
			local endP = math.min(tot - 1, startP + inner - 1)
			startP = math.max(2, endP - inner + 1)
			if startP > 2 then
				table.insert(out, "...")
			end
			for i = startP, endP do
				table.insert(out, i)
			end
			if endP < tot - 1 then
				table.insert(out, "...")
			end
			table.insert(out, tot)
			return out
		end

		local function render()
			for _, child in ipairs(PagesHolder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			local items = buildVisiblePages(currentPage, totalPages, maxVisible)
			for index, item in ipairs(items) do
				if item == "..." then
					Interface.New("TextLabel", {
						Text = "…",
						TextSize = 12,
						FontFace = MediumInter,
						TextTransparency = 0.55,
						Size = UDim2.fromOffset(20, 24),
						LayoutOrder = index,
						Parent = PagesHolder,
					})
				else
					local pageNum = item :: number
					local isActive = pageNum == currentPage
					local pill = Interface.New("TextButton", {
						Text = tostring(pageNum),
						TextSize = 12,
						FontFace = if isActive then SemiBoldInter else MediumInter,
						TextColor3 = if isActive then Color3.fromRGB(14, 14, 14) else Color3.new(1, 1, 1),
						TextTransparency = if isActive then 0 else 0.35,
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = if isActive then 0.08 else 1,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromOffset(24, 24),
						LayoutOrder = index,
						UICorner = { CornerRadius = UDim.new(0, 6) },
						UIPadding = { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) },
						Parent = PagesHolder,
					})
					if not isActive then
						pill.MouseEnter:Connect(function()
							Services.TweenService
								:Create(
									pill,
									DefaultTweenInfo,
									{ BackgroundTransparency = 0.9, TextTransparency = 0.05 }
								)
								:Play()
						end)
						pill.MouseLeave:Connect(function()
							Services.TweenService
								:Create(
									pill,
									DefaultTweenInfo,
									{ BackgroundTransparency = 1, TextTransparency = 0.35 }
								)
								:Play()
						end)
					end
					pill.MouseButton1Click:Connect(function()
						if pagination.Locked or pageNum == currentPage then
							return
						end
						pagination:SetPage(pageNum)
					end)
				end
			end
			setNavEnabled(previousButton, previousLabel, previousIcon, currentPage > 1)
			setNavEnabled(nextButton, nextLabel, nextIcon, currentPage < totalPages)
		end

		previousButton, previousLabel, previousIcon = makeNavButton(
			options.PrevText or "Prev",
			"chevron-left",
			true,
			1,
			function()
				pagination:SetPage(currentPage - 1)
			end
		)
		nextButton, nextLabel, nextIcon = makeNavButton(
			options.NextText or "Next",
			"chevron-right",
			false,
			3,
			function()
				pagination:SetPage(currentPage + 1)
			end
		)

		function pagination:SetPage(newPage: number, silent: boolean?)
			local clamped = math.clamp(math.floor(tonumber(newPage) or 1), 1, totalPages)
			local changed = clamped ~= currentPage
			currentPage = clamped
			pagination.Page = currentPage
			render()
			if changed and not silent and onChange then
				onChange(currentPage)
			end
		end

		function pagination:SetTotal(newTotal: number, newPage: number?, silent: boolean?)
			totalPages = math.max(1, math.floor(tonumber(newTotal) or 1))
			pagination.Total = totalPages
			local target = if newPage ~= nil then newPage else currentPage
			currentPage = math.clamp(math.floor(tonumber(target) or 1), 1, totalPages)
			pagination.Page = currentPage
			render()
			if not silent and onChange then
				onChange(currentPage)
			end
		end

		function pagination:GetPage(): number
			return currentPage
		end
		function pagination:GetTotal(): number
			return totalPages
		end
		function pagination:Next()
			pagination:SetPage(currentPage + 1)
		end
		function pagination:Prev()
			pagination:SetPage(currentPage - 1)
		end

		render()
		return AttachElementHelpers(pagination, Card, options)
	end
end
