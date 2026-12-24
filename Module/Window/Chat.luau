local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local LocalPlayer = Runtime.LocalPlayer
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local Icons = Assets.Icons
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Parent.Core.Interface)

return function(WindowAPI, ContentHost, Language)
	local function CreateChatTabInto(
		TargetParent: GuiObject,
		options: {
			Title: string?,
			Icon: (string | number)?,

			Placeholder: string?,
			MaxLength: number?,
			AuthorName: string?,

			ShowRefresh: boolean?,
			ShowClear: boolean?,
			Actions: {
				{
					Type: ("Button" | "Toggle" | "Checkbox")?,
					Text: string?,
					Icon: (string | number)?,
					Default: boolean?,
					Callback: ((...any) -> ())?,
				}
			}?,
			WelcomeMessage: string?,

			OnSend: ((text: string, chatApi: any) -> ())?,
			OnFetch: ((chatApi: any) -> ())?,
		}?
	)
		options = options or {}
		local TabName = options.Title or "Chat"
		local IconName = if options.Icon ~= nil then NormalizeIcon(options.Icon) else "message-circle"
		local SemiBoldFont = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
		local MediumFont = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

		local Config = {
			Placeholder = options.Placeholder or "Write a message…",
			MaxLength = options.MaxLength or 280,
			AuthorName = options.AuthorName
				or ((LocalPlayer and (LocalPlayer.DisplayName or LocalPlayer.Name)) or "User"),

			OnSend = options.OnSend,
			OnFetch = options.OnFetch,
		}

		local TabButton = Interface.New("TextButton", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 32),
			Text = "",
			UICorner = { CornerRadius = Radius.Tab },
			UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
			},
			Parent = TargetParent,
		})
		local TabIcon = Interface.NewIcon(IconName, {
			Size = UDim2.fromOffset(15, 15),
			IconTransparency = 0.45,
			LayoutOrder = 1,
			Parent = TabButton,
		})
		local TabLabel = Language.New("TextLabel", {
			Text = TabName,
			TextSize = 14,
			TextTransparency = 0.42,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -23, 1, 0),
			LayoutOrder = 2,
			Parent = TabButton,
		})

		local Page = Interface.New("Frame", {
			Name = "ChatPage_" .. TabName,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			Parent = ContentHost,
		})

		local ChatHeader = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 34),
			UIPadding = { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 10) },
			Parent = Page,
		})
		Interface.New("Frame", {
			Position = UDim2.fromOffset(0, 34),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.92,
			Parent = Page,
		})

		local StatusGroup = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -64, 1, 0),
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 7),
			},
			Parent = ChatHeader,
		})
		local StatusDot = Interface.New("Frame", {
			Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = Color3.fromRGB(52, 199, 89),
			LayoutOrder = 1,
			UICorner = { CornerRadius = Radius.Pill },
			Parent = StatusGroup,
		})
		Language.New("TextLabel", {
			Text = TabName,
			TextSize = 13,
			FontFace = SemiBoldFont,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = 2,
			Parent = StatusGroup,
		})
		local StatusLabel = Interface.New("TextLabel", {
			Text = if Config.OnSend or Config.OnFetch then "Ready" else "Local chat",
			TextSize = 11,
			FontFace = MediumFont,
			TextTransparency = 0.45,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = 3,
			Parent = StatusGroup,
		})

		local HeaderActions = Interface.New("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 24),
			BackgroundTransparency = 1,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 5),
			},
			Parent = ChatHeader,
		})
		local ActionOrder = 0
		local function MakeChatActionBtn(opts: {
			Icon: (string | number)?,
			Text: string?,
			Callback: (() -> ())?,
			LayoutOrder: number?,
		})
			ActionOrder += 1
			local hasText = opts.Text ~= nil and opts.Text ~= ""
			local actionButton = Interface.New("TextButton", {
				LayoutOrder = opts.LayoutOrder or ActionOrder,
				AutomaticSize = if hasText then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
				Size = if hasText then UDim2.fromOffset(0, 24) else UDim2.fromOffset(24, 24),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.95,
				Text = "",
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.92,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				Parent = HeaderActions,
			})
			if hasText then
				Interface.New(
					"UIPadding",
					{ PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = actionButton }
				)
				Interface.New("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
					Parent = actionButton,
				})
				if opts.Icon and opts.Icon ~= "" then
					Interface.NewIcon(NormalizeIcon(opts.Icon), {
						Size = UDim2.fromOffset(12, 12),
						IconTransparency = 0.25,
						LayoutOrder = 1,
						Parent = actionButton,
					})
				end
				Interface.New("TextLabel", {
					Text = opts.Text,
					TextSize = 11,
					FontFace = MediumFont,
					TextTransparency = 0.2,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromScale(0, 1),
					LayoutOrder = 2,
					Parent = actionButton,
				})
			elseif opts.Icon and opts.Icon ~= "" then
				Interface.NewIcon(NormalizeIcon(opts.Icon), {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(13, 13),
					IconTransparency = 0.3,
					Parent = actionButton,
				})
			end
			actionButton.MouseEnter:Connect(function()
				Services.TweenService
					:Create(actionButton, DefaultTweenInfo, { BackgroundTransparency = 0.88 })
					:Play()
			end)
			actionButton.MouseLeave:Connect(function()
				Services.TweenService
					:Create(actionButton, DefaultTweenInfo, { BackgroundTransparency = 0.95 })
					:Play()
			end)
			actionButton.MouseButton1Click:Connect(function()
				if opts.Callback then
					opts.Callback()
				end
			end)
			return actionButton
		end

		local function MakeChatActionToggle(opts: {
			Text: string?,
			Default: boolean?,
			Callback: ((boolean) -> ())?,
			LayoutOrder: number?,
		})
			ActionOrder += 1
			local state = opts.Default == true
			local hasText = opts.Text ~= nil and opts.Text ~= ""
			local actionButton = Interface.New("TextButton", {
				LayoutOrder = opts.LayoutOrder or ActionOrder,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 24),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.95,
				Text = "",
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.92,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 6),
					PaddingRight = UDim.new(0, if hasText then 7 else 6),
				},
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
				},
				Parent = HeaderActions,
			})
			local Box = Interface.New("Frame", {
				Size = UDim2.fromOffset(13, 13),
				BackgroundColor3 = if state
					then Color3.fromRGB(240, 240, 240)
					else Color3.fromRGB(18, 18, 18),
				BackgroundTransparency = if state then 0 else 0.72,
				LayoutOrder = 1,
				UICorner = { CornerRadius = UDim.new(0, 4) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.78,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				Parent = actionButton,
			})
			local Check = Interface.NewIcon("check", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(9, 9),
				IconColor3 = Color3.fromRGB(14, 14, 14),
				IconTransparency = if state then 0 else 1,
				Parent = Box,
			})
			if hasText then
				Interface.New("TextLabel", {
					Text = opts.Text,
					TextSize = 11,
					FontFace = MediumFont,
					TextTransparency = 0.2,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromScale(0, 1),
					LayoutOrder = 2,
					Parent = actionButton,
				})
			end
			local ToggleObj = { Value = state, Instance = actionButton }
			local function RefreshVisual()
				Services.TweenService
					:Create(Box, DefaultTweenInfo, {
						BackgroundColor3 = if ToggleObj.Value
							then Color3.fromRGB(240, 240, 240)
							else Color3.fromRGB(18, 18, 18),
						BackgroundTransparency = if ToggleObj.Value then 0 else 0.72,
					})
					:Play()
				Services.TweenService
					:Create(
						Check,
						DefaultTweenInfo,
						Icons.ResolveProperties(Check.ClassName, {
							IconTransparency = if ToggleObj.Value then 0 else 1,
						})
					)
					:Play()
			end
			function ToggleObj:SetValue(v: boolean)
				ToggleObj.Value = v == true
				RefreshVisual()
				if opts.Callback then
					opts.Callback(ToggleObj.Value)
				end
			end
			actionButton.MouseEnter:Connect(function()
				Services.TweenService
					:Create(actionButton, DefaultTweenInfo, { BackgroundTransparency = 0.88 })
					:Play()
			end)
			actionButton.MouseLeave:Connect(function()
				Services.TweenService
					:Create(actionButton, DefaultTweenInfo, { BackgroundTransparency = 0.95 })
					:Play()
			end)
			actionButton.MouseButton1Click:Connect(function()
				ToggleObj:SetValue(not ToggleObj.Value)
			end)
			return ToggleObj
		end

		local Feed = Interface.New("ScrollingFrame", {
			Name = "ChatFeed",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 38),
			Size = UDim2.new(1, -2, 1, -92),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			UIPadding = {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 6),
				PaddingBottom = UDim.new(0, 8),
			},
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 7) },
			Parent = Page,
		})

		local followLatest = true
		local function ScrollToBottom()
			task.defer(function()
				if Feed and Feed.Parent then
					Feed.CanvasPosition = Vector2.new(0, math.max(0, Feed.AbsoluteCanvasSize.Y))
				end
			end)
		end
		Feed:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
			if followLatest then
				ScrollToBottom()
			end
		end)
		Feed.InputChanged:Connect(function(inputEvent)
			if inputEvent.UserInputType == Enum.UserInputType.MouseWheel then
				local maxY = math.max(0, Feed.AbsoluteCanvasSize.Y - Feed.AbsoluteSize.Y)
				followLatest = (Feed.CanvasPosition.Y >= maxY - 24)
			end
		end)

		local Composer = Interface.New("Frame", {
			Name = "ChatComposer",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 10, 1, -10),
			Size = UDim2.new(1, -20, 0, 38),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.945,
			UICorner = { CornerRadius = Radius.Pill },
			Parent = Page,
		})
		local ComposerStroke = Interface.New("UIStroke", {
			Color = Color3.new(1, 1, 1),
			Transparency = 0.89,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = Composer,
		})
		local ChatInput = Interface.New("TextBox", {
			Name = "ChatInput",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -56, 1, 0),
			Text = "",
			PlaceholderText = Config.Placeholder,
			PlaceholderColor3 = Color3.fromRGB(130, 130, 135),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			Parent = Composer,
		})
		local SendButton = Interface.New("TextButton", {
			Name = "SendButton",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -5, 0.5, 0),
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Text = "",
			UICorner = { CornerRadius = Radius.Pill },
			Parent = Composer,
		})
		Interface.NewIcon("arrow-up", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(15, 15),
			IconColor3 = Color3.fromRGB(14, 14, 14),
			Parent = SendButton,
		})

		ChatInput.Focused:Connect(function()
			Services.TweenService:Create(Composer, DefaultTweenInfo, { BackgroundTransparency = 0.91 }):Play()
			Services.TweenService:Create(ComposerStroke, DefaultTweenInfo, { Transparency = 0.65 }):Play()
		end)
		ChatInput.FocusLost:Connect(function(enterPressed)
			Services.TweenService
				:Create(Composer, DefaultTweenInfo, { BackgroundTransparency = 0.945 })
				:Play()
			Services.TweenService:Create(ComposerStroke, DefaultTweenInfo, { Transparency = 0.89 }):Play()
		end)

		local SeenIds: { [string]: boolean } = {}
		local MessageOrder = 0
		local ChatAPI = {
			Name = TabName,
			Button = TabButton,
			Label = TabLabel,
			Icon = TabIcon,
			Page = Page,
			Config = Config,
		}

		function ChatAPI:SetStatus(text: string, color: Color3?)
			StatusLabel.Text = tostring(text)
			if color then
				StatusDot.BackgroundColor3 = color
			end
		end

		function ChatAPI:Clear()
			for _, child in ipairs(Feed:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			table.clear(SeenIds)
			MessageOrder = 0
		end

		function ChatAPI:MarkSeen(id: any)
			if id ~= nil then
				SeenIds[tostring(id)] = true
			end
		end

		function ChatAPI:AddMessage(message: {
			Id: any?,
			Author: string?,
			Text: string,
			Time: string?,
			IsSelf: boolean?,
			Tag: string?,
			System: boolean?,
		})
			if message.Id ~= nil then
				local key = tostring(message.Id)
				if SeenIds[key] then
					return nil
				end
				SeenIds[key] = true
			end
			MessageOrder += 1

			if message.System then
				local systemLabel = Interface.New("TextLabel", {
					Text = tostring(message.Text or ""),
					RichText = false,
					TextSize = 11,
					FontFace = MediumFont,
					TextTransparency = 0.45,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = MessageOrder,
					Parent = Feed,
				})
				followLatest = true
				ScrollToBottom()
				return systemLabel
			end

			local isSelf = message.IsSelf == true
			local Row = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = MessageOrder,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = if isSelf
						then Enum.HorizontalAlignment.Right
						else Enum.HorizontalAlignment.Left,
				},
				Parent = Feed,
			})
			local Bubble = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = if isSelf then 0.89 else 0.95,
				Size = UDim2.fromScale(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				UISizeConstraint = { MaxSize = Vector2.new(360, math.huge) },
				UICorner = { CornerRadius = UDim.new(0, 10) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = if isSelf then 0.84 else 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					PaddingTop = UDim.new(0, 7),
					PaddingBottom = UDim.new(0, 7),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 3) },
				Parent = Row,
			})

			local metaLine = tostring(message.Author or "User")
			if message.Tag and message.Tag ~= "" then
				metaLine = metaLine .. " [" .. tostring(message.Tag) .. "]"
			end
			if message.Time and message.Time ~= "" then
				metaLine = metaLine .. "  ·  " .. tostring(message.Time)
			end

			Interface.New("TextLabel", {
				Text = metaLine,
				RichText = false,
				TextSize = 11,
				FontFace = SemiBoldFont,
				TextTransparency = 0.4,
				TextXAlignment = Enum.TextXAlignment.Left,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromScale(0, 0),
				LayoutOrder = 1,
				Parent = Bubble,
			})
			local BodyLabel = Interface.New("TextLabel", {
				Text = tostring(message.Text or ""),
				RichText = false,
				TextSize = 13,
				FontFace = MediumFont,
				TextTransparency = 0.05,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromScale(0, 0),
				LayoutOrder = 2,
				Parent = Bubble,
			})

			followLatest = true
			ScrollToBottom()
			return {
				Frame = Row,
				Bubble = Bubble,
				Body = BodyLabel,
				SetText = function(_, t: string)
					BodyLabel.Text = tostring(t)
				end,
			}
		end

		function ChatAPI:Refresh()
			if Config.OnFetch then
				task.spawn(Config.OnFetch, self)
			end
		end

		function ChatAPI:Configure(changes: { [string]: any })
			if type(changes) ~= "table" then
				return
			end
			for k, v in pairs(changes) do
				(Config :: any)[k] = v
			end
			if changes.Placeholder then
				ChatInput.PlaceholderText = changes.Placeholder
			end
			self:SetStatus(
				if Config.OnSend or Config.OnFetch then "Ready" else "Local chat",
				Color3.fromRGB(52, 199, 89)
			)
		end

		local function HandleSend()
			local message = ChatInput.Text:match("^%s*(.-)%s*$")
			if message == "" then
				return
			end
			local maxLength = math.max(1, math.floor(tonumber(Config.MaxLength) or 280))
			local boundary = utf8.offset(message, maxLength + 1)
			if boundary then
				message = message:sub(1, boundary - 1)
			end
			ChatInput.Text = ""
			ChatAPI:AddMessage({
				Author = Config.AuthorName,
				Text = message,
				Time = os.date("%H:%M"),
				IsSelf = true,
			})
			if Config.OnSend then
				task.spawn(Config.OnSend, message, ChatAPI)
			end
		end

		SendButton.MouseButton1Click:Connect(HandleSend)
		ChatInput.FocusLost:Connect(function(enterPressed)
			if enterPressed then
				HandleSend()
			end
		end)

		function ChatAPI:AddAction(opts: {
			Icon: (string | number)?,
			Text: string?,
			Callback: (() -> ())?,
			LayoutOrder: number?,
		})
			return MakeChatActionBtn(opts or {})
		end
		function ChatAPI:AddActionToggle(opts: {
			Text: string?,
			Default: boolean?,
			Callback: ((boolean) -> ())?,
			LayoutOrder: number?,
		})
			return MakeChatActionToggle(opts or {})
		end
		ChatAPI.AddActionCheckbox = ChatAPI.AddActionToggle

		if type(options.Actions) == "table" then
			for _, action in ipairs(options.Actions) do
				if type(action) == "table" then
					if action.Type == "Toggle" or action.Type == "Checkbox" then
						ChatAPI:AddActionToggle(action)
					else
						ChatAPI:AddAction(action)
					end
				end
			end
		end
		if options.ShowRefresh ~= false then
			MakeChatActionBtn({
				Icon = "rbxassetid://102103131425772",
				Callback = function()
					ChatAPI:Refresh()
				end,
				LayoutOrder = 998,
			})
		end
		if options.ShowClear ~= false then
			MakeChatActionBtn({
				Icon = "rbxassetid://102640526976018",
				Callback = function()
					ChatAPI:Clear()
				end,
				LayoutOrder = 999,
			})
		end

		if options.WelcomeMessage and options.WelcomeMessage ~= "" then
			ChatAPI:AddMessage({ Text = options.WelcomeMessage, System = true })
		end

		TabButton.MouseButton1Click:Connect(function()
			WindowAPI:SelectTab(TabName)
		end)
		WindowAPI.Tabs[TabName] = ChatAPI
		if not WindowAPI.CurrentTab then
			WindowAPI:SelectTab(TabName)
		end
		return ChatAPI
	end

	return CreateChatTabInto
end
