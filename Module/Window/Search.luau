local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local TrackConnection = Runtime.TrackConnection
local Assets = require(script.Parent.Parent.Core.Assets)
local Icons = Assets.Icons
local Interface = require(script.Parent.Parent.Core.Interface)

return function(WindowAPI, navigation)
	local Options = navigation.Options
	local ModalController = navigation.ModalController
	local Language = navigation.Language
	local SearchIndex = navigation.SearchIndex
	local MainFrame = navigation.MainFrame
	local WindowConnections = navigation.WindowConnections
	local TopButtons = navigation.TopButtons
	local HeaderMedium = navigation.HeaderMedium
	local HeaderSemiBold = navigation.HeaderSemiBold

	local CustomCommands = {}
	function WindowAPI:AddCommand(commandOptions: {
		Title: string,
		Desc: string?,
		Group: string?,
		Icon: (string | number)?,
		Shortcut: string?,
		Callback: () -> (),
	})
		if type(commandOptions) == "table" and type(commandOptions.Title) == "string" then
			table.insert(CustomCommands, commandOptions)
		end
	end

	if Options.ShowSearch ~= false then
		local showSearch
		local function createSearch()
			local SearchModal = ModalController:CreateModal("Quick Actions", "search")
			SearchModal.Frame.Size = UDim2.fromScale(0.62, 0.65)
			local SearchBox = Interface.New("TextBox", {
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.35,
				Size = UDim2.new(1, 0, 0, 32),
				Text = "",
				PlaceholderText = "Search features and shortcuts…",
				PlaceholderColor3 = Color3.fromRGB(130, 130, 135),
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = -1,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.89,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
				Parent = SearchModal.Container,
			})
			Language.Watch(SearchBox, function()
				SearchBox.PlaceholderText = Language.Translate("Search features and shortcuts…")
			end)
			local ResultsList = Interface.New("Frame", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.fromScale(1, 0),
				UIListLayout = { Padding = UDim.new(0, 5) },
				Parent = SearchModal.Container,
			})

			local topAction: (() -> ())? = nil
			local function RenderResults(query: string)
				for _, child in ipairs(ResultsList:GetChildren()) do
					if child:IsA("GuiObject") then
						child:Destroy()
					end
				end
				topAction = nil
				local searchText = query:lower()
				local count = 0

				for _, command in ipairs(CustomCommands) do
					local groupName = tostring(command.Group or "Command")
					if
						searchText == ""
						or command.Title:lower():find(searchText, 1, true)
						or Language.Translate(command.Title):lower():find(searchText, 1, true)
						or groupName:lower():find(searchText, 1, true)
					then
						count += 1
						if count > 40 then
							break
						end
						local function runCmd()
							SearchModal:Close()
							if type(command.Callback) == "function" then
								command.Callback()
							end
						end
						if not topAction then
							topAction = runCmd
						end
						local RowButton = Interface.New("TextButton", {
							BackgroundColor3 = Color3.new(1, 1, 1),
							BackgroundTransparency = 0.945,
							Size = UDim2.new(1, 0, 0, 32),
							Text = "",
							UICorner = { CornerRadius = Radius.Control },
							UIStroke = {
								Color = Color3.new(1, 1, 1),
								Transparency = 0.89,
								Thickness = 1,
								ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
							},
							UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
							Parent = ResultsList,
						})
						local leftPad = 0
						if command.Icon then
							Interface.NewIcon(command.Icon, {
								AnchorPoint = Vector2.new(0, 0.5),
								Position = UDim2.fromScale(0, 0.5),
								Size = UDim2.fromOffset(13, 13),
								IconTransparency = 0.2,
								Parent = RowButton,
							})
							leftPad = 20
						end
						Language.New("TextLabel", {
							Text = command.Title,
							TextSize = 13,
							FontFace = HeaderSemiBold,
							TextXAlignment = Enum.TextXAlignment.Left,
							Position = UDim2.fromOffset(leftPad, 0),
							Size = UDim2.new(0.66, -leftPad, 1, 0),
							TextTruncate = Enum.TextTruncate.AtEnd,
							Parent = RowButton,
						})
						Interface.New("TextLabel", {
							Text = command.Shortcut or Language.Translate(groupName),
							TextSize = 11,
							TextColor3 = Color3.fromRGB(175, 175, 180),
							TextXAlignment = Enum.TextXAlignment.Right,
							AnchorPoint = Vector2.new(1, 0),
							Position = UDim2.fromScale(1, 0),
							Size = UDim2.new(0.32, 0, 1, 0),
							TextTruncate = Enum.TextTruncate.AtEnd,
							Parent = RowButton,
						})
						RowButton.MouseEnter:Connect(function()
							Services.TweenService
								:Create(RowButton, DefaultTweenInfo, { BackgroundTransparency = 0.88 })
								:Play()
						end)
						RowButton.MouseLeave:Connect(function()
							Services.TweenService
								:Create(RowButton, DefaultTweenInfo, { BackgroundTransparency = 0.945 })
								:Play()
						end)
						RowButton.MouseButton1Click:Connect(runCmd)
					end
				end

				for _, item in ipairs(SearchIndex) do
					if
						searchText == ""
						or item.Label:lower():find(searchText, 1, true)
						or Language.Translate(item.Label):lower():find(searchText, 1, true)
						or item.TabName:lower():find(searchText, 1, true)
						or Language.Translate(item.TabName):lower():find(searchText, 1, true)
						or item.SectionTitle:lower():find(searchText, 1, true)
						or Language.Translate(item.SectionTitle):lower():find(searchText, 1, true)
					then
						count += 1
						if count > 40 then
							break
						end
						local RowButton = Interface.New("TextButton", {
							BackgroundColor3 = Color3.new(1, 1, 1),
							BackgroundTransparency = 0.955,
							Size = UDim2.new(1, 0, 0, 32),
							Text = "",
							UICorner = { CornerRadius = Radius.Control },
							UIStroke = {
								Color = Color3.new(1, 1, 1),
								Transparency = 0.91,
								Thickness = 1,
								ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
							},
							UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
							Parent = ResultsList,
						})
						Language.New("TextLabel", {
							Text = item.Label,
							TextSize = 14,
							TextXAlignment = Enum.TextXAlignment.Left,
							Size = UDim2.new(0.62, 0, 1, 0),
							TextTruncate = Enum.TextTruncate.AtEnd,
							Parent = RowButton,
						})
						Interface.New("TextLabel", {
							Text = Language.Translate(item.TabName) .. " / " .. Language.Translate(
								item.SectionTitle
							),
							TextSize = 12,
							TextColor3 = Color3.fromRGB(160, 160, 165),
							TextXAlignment = Enum.TextXAlignment.Right,
							AnchorPoint = Vector2.new(1, 0),
							Position = UDim2.fromScale(1, 0),
							Size = UDim2.new(0.38, 0, 1, 0),
							TextTruncate = Enum.TextTruncate.AtEnd,
							Parent = RowButton,
						})
						RowButton.MouseEnter:Connect(function()
							Services.TweenService
								:Create(RowButton, DefaultTweenInfo, { BackgroundTransparency = 0.9 })
								:Play()
						end)
						RowButton.MouseLeave:Connect(function()
							Services.TweenService
								:Create(RowButton, DefaultTweenInfo, { BackgroundTransparency = 0.955 })
								:Play()
						end)
						RowButton.MouseButton1Click:Connect(function()
							SearchModal:Close()
							WindowAPI:SelectTab(item.TabName)
							if item.Object and item.Object:IsA("GuiObject") then
								local originalTransparency = item.Object.BackgroundTransparency
								local originalColor = item.Object.BackgroundColor3
								item.Object.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
								item.Object.BackgroundTransparency = 0.2
								task.delay(0.45, function()
									if item.Object and item.Object.Parent then
										Services.TweenService
											:Create(item.Object, DefaultTweenInfo, {
												BackgroundTransparency = originalTransparency,
												BackgroundColor3 = originalColor,
											})
											:Play()
									end
								end)
							end
						end)
					end
				end
			end

			SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
				RenderResults(SearchBox.Text)
			end)
			SearchBox.FocusLost:Connect(function(enterPressed)
				if enterPressed and topAction then
					topAction()
				end
			end)
			local refreshScheduled = false
			navigation.refreshResults = function()
				if refreshScheduled or not SearchModal.Frame.Visible then
					return
				end
				refreshScheduled = true
				task.defer(function()
					refreshScheduled = false
					if WindowAPI.IsActive and SearchModal.Frame.Visible then
						RenderResults(SearchBox.Text)
					end
				end)
			end
			return function()
				if navigation.prepareTabs then
					navigation.prepareTabs()
				end
				if SearchBox.Text == "" then
					RenderResults("")
				else
					SearchBox.Text = ""
				end
				SearchModal:Open()
				task.defer(function()
					pcall(function()
						SearchBox:CaptureFocus()
					end)
				end)
			end
		end
		function WindowAPI:OpenCommand()
			if not WindowAPI.IsActive then
				return
			end
			if not showSearch then
				showSearch = createSearch()
			end
			showSearch()
		end
		TrackConnection(
			Services.UserInputService.InputBegan:Connect(function(input, gameProcessed)
				if gameProcessed then
					return
				end
				if
					input.KeyCode == Enum.KeyCode.K
					and (
						Services.UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
						or Services.UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
					)
				then
					if MainFrame.Visible then
						WindowAPI:OpenCommand()
					end
				end
			end),
			WindowConnections
		)

		local SearchPill = Interface.New("TextButton", {
			Name = "SearchPill",
			LayoutOrder = -10,
			Size = UDim2.fromOffset(118, 26),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.94,
			Text = "",
			UICorner = { CornerRadius = Radius.Pill },
			UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
			Parent = TopButtons,
		})
		local SearchPillStroke = Interface.New("UIStroke", {
			Color = Color3.new(1, 1, 1),
			Transparency = 0.89,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = SearchPill,
		})
		local SearchPillIcon = Interface.NewIcon("search", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(13, 13),
			IconTransparency = 0.4,
			Parent = SearchPill,
		})
		Language.New("TextLabel", {
			Text = "Search",
			TextSize = 12,
			FontFace = HeaderMedium,
			TextTransparency = 0.45,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(19, 0),
			Size = UDim2.new(1, -19, 1, 0),
			Parent = SearchPill,
		})
		SearchPill.MouseEnter:Connect(function()
			Services.TweenService
				:Create(SearchPill, DefaultTweenInfo, { BackgroundTransparency = 0.89 })
				:Play()
			Services.TweenService:Create(SearchPillStroke, DefaultTweenInfo, { Transparency = 0.72 }):Play()
			Services.TweenService
				:Create(
					SearchPillIcon,
					DefaultTweenInfo,
					Icons.ResolveProperties(SearchPillIcon.ClassName, { IconTransparency = 0.1 })
				)
				:Play()
		end)
		SearchPill.MouseLeave:Connect(function()
			Services.TweenService
				:Create(SearchPill, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
				:Play()
			Services.TweenService:Create(SearchPillStroke, DefaultTweenInfo, { Transparency = 0.89 }):Play()
			Services.TweenService
				:Create(
					SearchPillIcon,
					DefaultTweenInfo,
					Icons.ResolveProperties(SearchPillIcon.ClassName, { IconTransparency = 0.4 })
				)
				:Play()
		end)
		SearchPill.MouseButton1Click:Connect(function()
			WindowAPI:OpenCommand()
		end)
	end
end
