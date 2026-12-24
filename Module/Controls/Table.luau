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

	function Section:AddTable(Options: {
		Title: string?,
		Columns: { any },
		Rows: { any }?,
		Height: number?,
		Clickable: boolean?,
		EmptyText: string?,
		OnRowClick: ((rowData: any, rowIndex: number) -> ())?,
	})
		local options = Options or {}
		local columns = {}
		local totalWeight = 0
		for i, column in ipairs(options.Columns or {}) do
			if type(column) == "table" then
				local columnWeight = tonumber(column.Width) or 1
				totalWeight += columnWeight
				table.insert(columns, {
					Key = column.Key or i,
					Title = tostring(column.Title or column.Key or ("Column " .. i)),
					Weight = columnWeight,
					Align = column.Align or "Left",
				})
			else
				totalWeight += 1
				table.insert(columns, { Key = i, Title = tostring(column), Weight = 1, Align = "Left" })
			end
		end
		if totalWeight <= 0 then
			totalWeight = 1
		end

		local clickable = if options.Clickable ~= nil
			then options.Clickable
			else (type(options.OnRowClick) == "function")
		local currentRows = options.Rows or {}
		local selectedIndex: number? = nil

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
			UIPadding = {
				PaddingLeft = UDim.new(0, 3),
				PaddingRight = UDim.new(0, 3),
				PaddingTop = UDim.new(0, 3),
				PaddingBottom = UDim.new(0, 3),
			},
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
			Parent = self.Parent,
		})

		local layoutOrder = 1
		if options.Title and options.Title ~= "" then
			local TopBar = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 28),
				LayoutOrder = layoutOrder,
				UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
				Parent = Card,
			})
			layoutOrder += 1
			Language.New("TextLabel", {
				Text = options.Title,
				TextSize = 12,
				FontFace = SemiBoldInter,
				TextTransparency = 0.25,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.fromScale(1, 1),
				Parent = TopBar,
			})
			Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.92,
				Size = UDim2.new(1, 0, 0, 1),
				LayoutOrder = layoutOrder,
				Parent = Card,
			})
			layoutOrder += 1
		end

		local function resolveAlign(a: string)
			if a == "Right" then
				return Enum.TextXAlignment.Right
			elseif a == "Center" then
				return Enum.TextXAlignment.Center
			end
			return Enum.TextXAlignment.Left
		end

		local HeaderRow = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.95,
			Size = UDim2.new(1, 0, 0, 26),
			LayoutOrder = layoutOrder,
			UICorner = { CornerRadius = UDim.new(0, 6) },
			UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
			},
			Parent = Card,
		})
		layoutOrder += 1

		for i, column in ipairs(columns) do
			local widthFraction = column.Weight / totalWeight
			Language.New("TextLabel", {
				Text = column.Title,
				TextSize = 11,
				FontFace = SemiBoldInter,
				TextTransparency = 0.45,
				TextXAlignment = resolveAlign(column.Align),
				TextTruncate = Enum.TextTruncate.AtEnd,
				Size = UDim2.new(widthFraction, -6, 1, 0),
				LayoutOrder = i,
				Parent = HeaderRow,
			})
		end

		Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.92,
			Size = UDim2.new(1, 0, 0, 1),
			LayoutOrder = layoutOrder,
			Parent = Card,
		})
		layoutOrder += 1

		local Body = Interface.New("ScrollingFrame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, options.Height or 150),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Color3.new(1, 1, 1),
			ScrollBarImageTransparency = 0.78,
			LayoutOrder = layoutOrder,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 0) },
			Parent = Card,
		})

		local TableAPI: any = { Instance = Card }
		local rowFrames = {}

		local function updateSelectionVisuals()
			for index, rf in ipairs(rowFrames) do
				local isSel = selectedIndex == index
				rf.BackgroundTransparency = if isSel then 0.88 else 1
			end
		end

		local function renderRows()
			for _, child in ipairs(Body:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			table.clear(rowFrames)

			if #currentRows == 0 then
				Interface.New("TextLabel", {
					Text = options.EmptyText or "No results.",
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.5,
					Size = UDim2.new(1, 0, 0, 44),
					Parent = Body,
				})
				return
			end

			for rowIdx, rowData in ipairs(currentRows) do
				if rowIdx > 1 then
					Interface.New("Frame", {
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = 0.94,
						Size = UDim2.new(1, 0, 0, 1),
						LayoutOrder = rowIdx * 2 - 1,
						Parent = Body,
					})
				end
				local rowButton = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = if selectedIndex == rowIdx then 0.88 else 1,
					Size = UDim2.new(1, 0, 0, 28),
					Text = "",
					AutoButtonColor = false,
					Active = clickable,
					LayoutOrder = rowIdx * 2,
					UICorner = { CornerRadius = UDim.new(0, 6) },
					UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 6),
					},
					Parent = Body,
				})
				for colIdx, column in ipairs(columns) do
					local widthFraction = column.Weight / totalWeight
					local cellValue = if type(rowData) == "table"
						then (rowData[column.Key] ~= nil and rowData[column.Key] or rowData[colIdx])
						else ""
					Interface.New("TextLabel", {
						Text = tostring(cellValue or ""),
						TextSize = 12,
						FontFace = MediumInter,
						TextTransparency = 0.15,
						TextXAlignment = resolveAlign(column.Align),
						TextTruncate = Enum.TextTruncate.AtEnd,
						ClipsDescendants = true,
						Size = UDim2.new(widthFraction, -6, 1, 0),
						LayoutOrder = colIdx,
						Parent = rowButton,
					})
				end
				if clickable then
					rowButton.MouseEnter:Connect(function()
						if selectedIndex ~= rowIdx then
							Services.TweenService
								:Create(rowButton, DefaultTweenInfo, { BackgroundTransparency = 0.93 })
								:Play()
						end
					end)
					rowButton.MouseLeave:Connect(function()
						if selectedIndex ~= rowIdx then
							Services.TweenService
								:Create(rowButton, DefaultTweenInfo, { BackgroundTransparency = 1 })
								:Play()
						end
					end)
					rowButton.MouseButton1Click:Connect(function()
						if TableAPI.Locked then
							return
						end
						selectedIndex = rowIdx
						updateSelectionVisuals()
						if type(options.OnRowClick) == "function" then
							options.OnRowClick(rowData, rowIdx)
						end
					end)
				end
				rowFrames[rowIdx] = rowButton
			end
		end

		function TableAPI:SetRows(newRows: { any })
			currentRows = newRows or {}
			if selectedIndex and selectedIndex > #currentRows then
				selectedIndex = nil
			end
			renderRows()
		end
		function TableAPI:AddRow(rowData: any)
			table.insert(currentRows, rowData)
			renderRows()
		end
		function TableAPI:Clear()
			currentRows = {}
			selectedIndex = nil
			renderRows()
		end
		function TableAPI:SetSelected(index: number?)
			selectedIndex = index
			updateSelectionVisuals()
		end
		function TableAPI:GetSelected()
			return selectedIndex, if selectedIndex then currentRows[selectedIndex] else nil
		end

		renderRows()
		if options.Title then
			self:_IndexSearch(options.Title, Card)
		end
		return AttachElementHelpers(TableAPI, Card, options)
	end
end
