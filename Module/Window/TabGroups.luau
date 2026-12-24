local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local Icons = Assets.Icons
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Parent.Core.Interface)

return function(WindowAPI, navigation)
	local Sidebar = navigation.Sidebar
	local Language = navigation.Language
	function WindowAPI:AddTabSection(TitleOrOptions: string | {
		Title: string?,
		Name: string?,
		Icon: (string | number)?,
		Opened: boolean?,
		Expanded: boolean?,
		Collapsible: boolean?,
	})
		local options = if type(TitleOrOptions) == "table" then TitleOrOptions else { Title = TitleOrOptions }
		local sectionTitle = options.Title or options.Name or "Section"
		local isCollapsible = options.Collapsible ~= false
		local isOpened = if options.Opened ~= nil
			then options.Opened
			elseif options.Expanded ~= nil then options.Expanded
			else true
		local isVisible = if options.Visible ~= nil then options.Visible == true else true
		local SemiBoldFont = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)

		local Wrapper = Interface.New("Frame", {
			Name = "TabSection_" .. sectionTitle,
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			Visible = isVisible,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 3) },
			UIPadding = { PaddingTop = UDim.new(0, 4) },
			Parent = Sidebar,
		})

		local HeaderButton = Interface.New("TextButton", {
			Name = "Header",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 24),
			Text = "",
			LayoutOrder = 1,
			UIPadding = { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) },
			Parent = Wrapper,
		})

		local leftPad = 0
		if options.Icon and options.Icon ~= "" then
			Interface.NewIcon(NormalizeIcon(options.Icon), {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromOffset(12, 12),
				IconTransparency = 0.45,
				Parent = HeaderButton,
			})
			leftPad = 18
		end

		local HeaderLabel = Language.New("TextLabel", {
			Text = sectionTitle,
			TextSize = 12,
			FontFace = SemiBoldFont,
			TextTransparency = 0.45,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(leftPad, 0),
			Size = UDim2.new(1, -(leftPad + (if isCollapsible then 16 else 0)), 1, 0),
			Parent = HeaderButton,
		})

		local Chevron
		if isCollapsible then
			Chevron = Interface.NewIcon("chevron-down", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(12, 12),
				IconTransparency = 0.45,
				Rotation = if isOpened then 180 else 0,
				Parent = HeaderButton,
			})
		end

		local TabsHolder = Interface.New("Frame", {
			Name = "Tabs",
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			Visible = isOpened,
			LayoutOrder = 2,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 3) },
			UIPadding = { PaddingLeft = UDim.new(0, 4) },
			Parent = Wrapper,
		})

		local TabSectionAPI = {
			Frame = Wrapper,
			Opened = isOpened,
		}

		local function ApplyState(open: boolean)
			TabSectionAPI.Opened = open
			TabsHolder.Visible = open
			if Chevron then
				Services.TweenService
					:Create(Chevron, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
						Rotation = if open then 180 else 0,
					})
					:Play()
			end
		end

		function TabSectionAPI:AddTab(TabNameOrOptions: any, IconName: string?, OnLoad: ((any) -> ())?)
			return navigation.createTab(TabsHolder, TabNameOrOptions, IconName, OnLoad)
		end
		function TabSectionAPI:AddChatTab(chatOptions)
			return navigation.createChatTab(TabsHolder, chatOptions)
		end
		TabSectionAPI.Visible = isVisible
		local revealToken = 0
		function TabSectionAPI:Open()
			ApplyState(true)
		end
		function TabSectionAPI:Close()
			ApplyState(false)
		end
		function TabSectionAPI:Toggle()
			ApplyState(not self.Opened)
		end
		function TabSectionAPI:SetTitle(newTitle: string)
			HeaderLabel.Text = newTitle
		end
		function TabSectionAPI:SetVisible(visible: boolean, instant: boolean?)
			local visibleState = visible == true
			revealToken += 1
			local myToken = revealToken
			TabSectionAPI.Visible = visibleState
			if visibleState then
				if instant == true then
					Wrapper.Visible = true
				else
					navigation.reveal(function()
						if myToken ~= revealToken or not Wrapper.Parent then
							return
						end
						Wrapper.Visible = true
					end)
				end
				return self
			end
			Wrapper.Visible = false
			if
				WindowAPI.CurrentTab
				and WindowAPI.CurrentTab.Button
				and WindowAPI.CurrentTab.Button.Parent == TabsHolder
			then
				WindowAPI.CurrentTab.Page.Visible = false
				WindowAPI.CurrentTab = nil
				for otherName, otherTab in pairs(WindowAPI.Tabs) do
					if
						otherTab.Visible ~= false
						and otherTab.Button
						and otherTab.Button.Visible
						and otherTab.Button.Parent ~= TabsHolder
					then
						WindowAPI:SelectTab(otherName)
						break
					end
				end
			end
			return self
		end
		function TabSectionAPI:IsVisible(): boolean
			return TabSectionAPI.Visible == true
		end

		if isCollapsible then
			HeaderButton.MouseEnter:Connect(function()
				Services.TweenService
					:Create(HeaderLabel, DefaultTweenInfo, { TextTransparency = 0.15 })
					:Play()
				if Chevron then
					Services.TweenService
						:Create(
							Chevron,
							DefaultTweenInfo,
							Icons.ResolveProperties(Chevron.ClassName, { IconTransparency = 0.15 })
						)
						:Play()
				end
			end)
			HeaderButton.MouseLeave:Connect(function()
				Services.TweenService
					:Create(HeaderLabel, DefaultTweenInfo, { TextTransparency = 0.45 })
					:Play()
				if Chevron then
					Services.TweenService
						:Create(
							Chevron,
							DefaultTweenInfo,
							Icons.ResolveProperties(Chevron.ClassName, { IconTransparency = 0.45 })
						)
						:Play()
				end
			end)
			HeaderButton.Activated:Connect(function()
				TabSectionAPI:Toggle()
			end)
		end

		return TabSectionAPI
	end
	WindowAPI.TabSection = WindowAPI.AddTabSection
end
