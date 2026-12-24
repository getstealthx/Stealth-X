local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local TrackConnection = Runtime.TrackConnection
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local Icons = Assets.Icons
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Parent.Core.Interface)

return function(WindowAPI, navigation)
	local Options = navigation.Options
	local Language = navigation.Language
	local WindowConnections = navigation.WindowConnections
	local Sidebar = navigation.Sidebar
	local ContentHost = navigation.ContentHost
	local GetDPIScale = navigation.GetDPIScale
	local TrackSpacingLayout = navigation.TrackSpacingLayout
	local GetSectionTransparency = navigation.GetSectionTransparency
	local SectionClass = navigation.SectionClass
	local SectionFrames = navigation.SectionFrames
	function WindowAPI:SelectTab(TabName: string)
		local target = self.Tabs[TabName]
		if not target then
			return
		end
		local seen = {}
		for _, tab in pairs(self.Tabs) do
			if seen[tab] then
				continue
			end
			seen[tab] = true
			local active = tab == target
			Services.TweenService
				:Create(tab.Button, DefaultTweenInfo, { BackgroundTransparency = if active then 0.89 else 1 })
				:Play()
			Services.TweenService
				:Create(tab.Label, DefaultTweenInfo, { TextTransparency = if active then 0 else 0.42 })
				:Play()
			if tab.Icon then
				Services.TweenService
					:Create(
						tab.Icon,
						DefaultTweenInfo,
						Icons.ResolveProperties(tab.Icon.ClassName, {
							IconTransparency = if active then 0 else 0.45,
						})
					)
					:Play()
			end
			tab.Page.Visible = active
		end
		self.CurrentTab = target
		if
			type(target.EnsureLoaded) == "function"
			and not target._Loaded
			and type(target._LazyBuilder) == "function"
		then
			task.defer(function()
				target:EnsureLoaded()
				if type(target._RefreshSections) == "function" then
					target._RefreshSections()
				end
			end)
		elseif type(target._RefreshSections) == "function" then
			target._RefreshSections()
		end
	end

	-- Search and profile restoration can also queue tabs before selection.
	local preloadTabs = Options.PreloadTabs
	if preloadTabs == nil then
		preloadTabs = Options.LazyTabDelay ~= nil or Options.AutoPersist == true
	end
	local LazyTabQueue: { any } = {}
	local LazyTabQueued: { [any]: boolean } = {}
	local LazyQueueRunning = false
	local LazyTabDelay = math.clamp(tonumber((Options :: any).LazyTabDelay) or 0.03, 0, 0.5)

	local function RunLazyQueue()
		if LazyQueueRunning then
			return
		end
		LazyQueueRunning = true
		task.spawn(function()
			task.wait()
			while WindowAPI.IsActive and #LazyTabQueue > 0 do
				local activeTab = WindowAPI.CurrentTab
				if
					activeTab
					and type(activeTab.EnsureLoaded) == "function"
					and not activeTab._Loaded
					and not activeTab._Loading
				then
					activeTab:EnsureLoaded()
					LazyTabQueued[activeTab] = nil
					task.wait(LazyTabDelay)
					continue
				end
				local nextTab = table.remove(LazyTabQueue, 1)
				if nextTab then
					LazyTabQueued[nextTab] = nil
					if
						not nextTab._Loaded
						and not nextTab._Loading
						and type(nextTab.EnsureLoaded) == "function"
					then
						nextTab:EnsureLoaded()
						if #LazyTabQueue > 0 then
							task.wait(LazyTabDelay)
						end
					end
				end
			end
			LazyQueueRunning = false
		end)
	end

	local function EnqueueLazyTab(tab: any, force: boolean?)
		if not force and not preloadTabs and not next(navigation.pendingValues) then
			return
		end
		if not tab or tab._Loaded or LazyTabQueued[tab] then
			return
		end
		LazyTabQueued[tab] = true
		table.insert(LazyTabQueue, tab)
		RunLazyQueue()
	end

	navigation.prepareTabs = function()
		for _, tab in pairs(WindowAPI.Tabs) do
			if tab.Visible ~= false and type(tab._LazyBuilder) == "function" then
				EnqueueLazyTab(tab, true)
			end
		end
	end

	local LazyRevealQueue: { () -> () } = {}
	local LazyRevealRunning = false
	local function EnqueueLazyReveal(reveal: () -> ())
		table.insert(LazyRevealQueue, reveal)
		if LazyRevealRunning then
			return
		end
		LazyRevealRunning = true
		task.spawn(function()
			while WindowAPI.IsActive and #LazyRevealQueue > 0 do
				local fn = table.remove(LazyRevealQueue, 1)
				if fn then
					pcall(fn)
				end
				Services.RunService.Heartbeat:Wait()
			end
			LazyRevealRunning = false
		end)
	end

	local function CreateTabInto(
		TargetParent: GuiObject,
		TabNameOrOptions: string | {
			Title: string?,
			Name: string?,
			Icon: string?,
			Visible: boolean?,
			OnLoad: ((any) -> ())?,
			Builder: ((any) -> ())?,
			Callback: ((any) -> ())?,
			Lazy: boolean?,
		},
		IconNameArg: string?,
		OnLoadArg: ((any) -> ())?
	)
		local TabName: string
		local IconName: string? = IconNameArg
		local LazyBuilder: ((any) -> ())? = OnLoadArg
		local InitialVisible = true
		if type(TabNameOrOptions) == "table" then
			TabName = tostring(TabNameOrOptions.Title or TabNameOrOptions.Name or "Tab")
			IconName = TabNameOrOptions.Icon or IconNameArg
			LazyBuilder = TabNameOrOptions.OnLoad
				or TabNameOrOptions.Builder
				or TabNameOrOptions.Callback
				or OnLoadArg
			if TabNameOrOptions.Visible ~= nil then
				InitialVisible = TabNameOrOptions.Visible == true
			end
		else
			TabName = tostring(TabNameOrOptions)
			if type(IconNameArg) == "function" and OnLoadArg == nil then
				LazyBuilder = IconNameArg :: any
				IconName = nil
			end
		end
		local TabButton = Interface.New("TextButton", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 32),
			Visible = InitialVisible,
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

		local TabIcon
		if IconName then
			TabIcon = Interface.NewIcon(IconName, {
				Size = UDim2.fromOffset(15, 15),
				IconTransparency = 0.45,
				LayoutOrder = 1,
				Parent = TabButton,
			})
		end
		local TabLabel = Language.New("TextLabel", {
			Text = TabName,
			TextSize = 14,
			TextTransparency = 0.42,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, if IconName then -23 else 0, 1, 0),
			LayoutOrder = 2,
			Parent = TabButton,
		})

		local PageLayout =
			Interface.New("UIListLayout", { Padding = UDim.new(0, navigation.GetElementSpacing()) })
		local Page = Interface.New("ScrollingFrame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 6),
			Size = UDim2.new(1, -2, 1, -12),
			AutomaticCanvasSize = Enum.AutomaticSize.None,
			CanvasSize = UDim2.fromOffset(0, 0),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Visible = false,
			UIPadding = {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 4),
				PaddingBottom = UDim.new(0, 16),
			},
			Parent = ContentHost,
		})
		PageLayout.Parent = Page
		TrackSpacingLayout(PageLayout)
		local function SyncPageCanvas()
			if not Page or not Page.Parent then
				return
			end
			local dpi = math.max(0.1, GetDPIScale())
			local contentHeight = math.ceil(PageLayout.AbsoluteContentSize.Y / dpi) + 24
			Page.CanvasSize = UDim2.fromOffset(0, contentHeight)
		end
		TrackConnection(
			PageLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(SyncPageCanvas),
			WindowConnections
		)
		local TabSectionRefreshers: { () -> () } = {}

		local ColumnsHolder, LeftColumn, RightColumn = nil, nil, nil
		local function EnsureColumns()
			if ColumnsHolder then
				return
			end
			ColumnsHolder = Interface.New("Frame", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.fromScale(1, 0),
				Parent = Page,
			})
			local LeftLayout =
				Interface.New("UIListLayout", { Padding = UDim.new(0, navigation.GetElementSpacing()) })
			LeftColumn = Interface.New("Frame", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.new(0.5, -math.floor(navigation.GetElementSpacing() / 2), 0, 0),
				Position = UDim2.fromScale(0, 0),
				Parent = ColumnsHolder,
			})
			LeftLayout.Parent = LeftColumn
			TrackSpacingLayout(LeftLayout, function()
				if LeftColumn and LeftColumn.Parent then
					LeftColumn.Size = UDim2.new(0.5, -math.floor(navigation.GetElementSpacing() / 2), 0, 0)
				end
			end)
			local RightLayout =
				Interface.New("UIListLayout", { Padding = UDim.new(0, navigation.GetElementSpacing()) })
			RightColumn = Interface.New("Frame", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				AnchorPoint = Vector2.new(1, 0),
				Size = UDim2.new(0.5, -math.floor(navigation.GetElementSpacing() / 2), 0, 0),
				Position = UDim2.fromScale(1, 0),
				Parent = ColumnsHolder,
			})
			RightLayout.Parent = RightColumn
			TrackSpacingLayout(RightLayout, function()
				if RightColumn and RightColumn.Parent then
					RightColumn.Size = UDim2.new(0.5, -math.floor(navigation.GetElementSpacing() / 2), 0, 0)
				end
			end)
		end

		local function BuildSection(
			ParentContainer: GuiObject,
			TitleOrOptions: string | {
				Title: string?,
				Desc: string?,
				Icon: (string | number)?,
				Box: boolean?,
				BoxBorder: boolean?,
				BoxColor: Color3?,
				BoxTransparency: number?,
				Opened: boolean?,
				Collapsible: boolean?,
				TextSize: number?,
				SavePrefix: string?,
			},
			SavePrefix: string?
		)
			local options = if type(TitleOrOptions) == "table"
				then TitleOrOptions
				else { Title = TitleOrOptions }
			local SectionTitle = options.Title or "Section"
			local SectionDesc = options.Desc
			local SectionIcon = options.Icon
			local IsBoxed = if options.Box ~= nil then options.Box else true
			local HasBoxBorder = if options.BoxBorder ~= nil then options.BoxBorder else IsBoxed
			local IsCollapsible = if options.Collapsible ~= nil then options.Collapsible else true
			local IsOpened = if options.Opened ~= nil then options.Opened else true
			local Prefix = options.SavePrefix or SavePrefix
			local SemiBoldFont = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
			local MediumFont = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

			local defaultBoxColor = options.BoxColor or Color3.fromRGB(18, 18, 18)
			local defaultBoxTrans = if not IsBoxed
				then 1
				elseif options.BoxTransparency ~= nil then options.BoxTransparency
				elseif navigation.isAcrylic() then GetSectionTransparency()
				else 0

			local SectionFrame = Interface.New("Frame", {
				AutomaticSize = Enum.AutomaticSize.None,
				BackgroundColor3 = defaultBoxColor,
				BackgroundTransparency = defaultBoxTrans,
				Size = UDim2.new(1, 0, 0, if IsBoxed then 38 else 26),
				ClipsDescendants = true,
				UICorner = { CornerRadius = Radius.Panel },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Vertical,
					Padding = UDim.new(0, if IsBoxed then 0 else 4),
				},
				Parent = ParentContainer,
			})
			local BoxStroke: UIStroke? = nil
			if IsBoxed then
				if options.BoxColor then
					SectionFrame:SetAttribute("CustomBoxColor", options.BoxColor)
				end
				if options.BoxTransparency ~= nil then
					SectionFrame:SetAttribute("CustomBoxTrans", options.BoxTransparency)
				end
				table.insert(SectionFrames, SectionFrame)
				if HasBoxBorder then
					BoxStroke = Interface.New("UIStroke", {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.9,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Parent = SectionFrame,
					})
				end
			end

			local HeaderButton = Interface.New("TextButton", {
				Name = "Header",
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Active = true,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = "",
				LayoutOrder = -1,
				ZIndex = 2,
				Parent = SectionFrame,
			})
			Interface.New("UIPadding", {
				PaddingLeft = UDim.new(0, if IsBoxed then 10 else 2),
				PaddingRight = UDim.new(0, if IsBoxed then 10 else 2),
				PaddingTop = UDim.new(0, if IsBoxed then 10 else 4),
				PaddingBottom = UDim.new(0, if IsBoxed then 10 else 4),
				Parent = HeaderButton,
			})

			local leftPad = 0
			local HeaderLeft = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, if IsCollapsible then -24 else 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 8),
				},
				Parent = HeaderButton,
			})
			if SectionIcon and SectionIcon ~= "" then
				Interface.NewIcon(NormalizeIcon(SectionIcon), {
					Size = UDim2.fromOffset(17, 17),
					IconTransparency = 0.1,
					LayoutOrder = 1,
					Parent = HeaderLeft,
				})
				leftPad = 25
			end
			local TitleStack = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -leftPad, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 2,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = HeaderLeft,
			})
			local TitleLabel = Language.New("TextLabel", {
				Text = SectionTitle,
				TextSize = options.TextSize or (if IsBoxed then 15 else 16),
				FontFace = SemiBoldFont,
				TextTransparency = 0.05,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				LayoutOrder = 1,
				Parent = TitleStack,
			})
			local DescriptionLabel = nil
			if SectionDesc and SectionDesc ~= "" then
				DescriptionLabel = Language.New("TextLabel", {
					Text = SectionDesc,
					TextSize = 12,
					FontFace = MediumFont,
					TextTransparency = 0.45,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					LayoutOrder = 2,
					Parent = TitleStack,
				})
			end

			local ChevronIcon
			if IsCollapsible then
				ChevronIcon = Interface.NewIcon("chevron-down", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, 0, 0.5, 0),
					Size = UDim2.fromOffset(16, 16),
					IconTransparency = 0.35,
					Rotation = if IsOpened then 180 else 0,
					Parent = HeaderButton,
				})
			end

			local ContentLayout = Interface.New("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				Padding = UDim.new(0, navigation.GetElementSpacing()),
			})
			local ContentHolder = Interface.New("Frame", {
				Name = "Content",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				ClipsDescendants = true,
				Visible = IsOpened,
				LayoutOrder = 1,
				Parent = SectionFrame,
			})
			Interface.New("UIPadding", {
				PaddingLeft = UDim.new(0, if IsBoxed then 10 else 2),
				PaddingRight = UDim.new(0, if IsBoxed then 10 else 2),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, if IsBoxed then 10 else 2),
				Parent = ContentHolder,
			})
			ContentLayout.Parent = ContentHolder
			TrackSpacingLayout(ContentLayout)

			local SectionAPI =
				SectionClass.new(ContentHolder, Prefix, { TabName = TabName, SectionTitle = SectionTitle })
			SectionAPI.Frame = SectionFrame
			SectionAPI.Opened = IsOpened

			local secRefreshQueued = false
			local function RefreshSectionVisual()
				if not SectionFrame or not SectionFrame.Parent then
					return
				end
				local dpi = math.max(0.1, GetDPIScale())
				local rawHeaderH = HeaderButton.AbsoluteSize.Y / dpi
				local minHeaderH = if IsBoxed then 36 else 24
				local headerH = math.max(minHeaderH, math.ceil(rawHeaderH))
				if SectionAPI.Opened then
					ContentHolder.Visible = true
					local rawContentHeight = ContentLayout.AbsoluteContentSize.Y / dpi
					local padVertical = if rawContentHeight > 0 then (if IsBoxed then 12 else 4) else 0
					local contentHeight = math.ceil(rawContentHeight) + padVertical
					local gapH = if (not IsBoxed) and contentHeight > 0 then 4 else 0
					ContentHolder.Size = UDim2.new(1, 0, 0, contentHeight)
					SectionFrame.Size = UDim2.new(1, 0, 0, headerH + gapH + contentHeight)
				else
					ContentHolder.Visible = false
					ContentHolder.Size = UDim2.new(1, 0, 0, 0)
					SectionFrame.Size = UDim2.new(1, 0, 0, headerH)
				end
				SyncPageCanvas()
			end
			local function ScheduleSectionRefresh()
				if secRefreshQueued then
					return
				end
				secRefreshQueued = true
				task.defer(function()
					secRefreshQueued = false
					RefreshSectionVisual()
				end)
			end
			table.insert(TabSectionRefreshers, RefreshSectionVisual)
			TrackConnection(
				ContentLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(ScheduleSectionRefresh),
				WindowConnections
			)
			TrackConnection(
				HeaderButton:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleSectionRefresh),
				WindowConnections
			)
			TrackConnection(ContentHolder.ChildAdded:Connect(ScheduleSectionRefresh), WindowConnections)
			TrackConnection(ContentHolder.ChildRemoved:Connect(ScheduleSectionRefresh), WindowConnections)
			ScheduleSectionRefresh()

			local function ApplyOpenState(open: boolean, instant: boolean?)
				SectionAPI.Opened = open
				ContentHolder.Visible = open
				if ChevronIcon then
					local targetRot = if open then 180 else 0
					if instant then
						ChevronIcon.Rotation = targetRot
					else
						Services.TweenService
							:Create(
								ChevronIcon,
								TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
								{ Rotation = targetRot }
							)
							:Play()
					end
				end
				RefreshSectionVisual()
				task.defer(RefreshSectionVisual)
			end

			SectionAPI.Visible = if options.Visible ~= nil then options.Visible == true else true
			SectionFrame.Visible = SectionAPI.Visible
			local sectionRevealToken = 0

			function SectionAPI:Open(instant: boolean?)
				ApplyOpenState(true, instant)
			end
			function SectionAPI:Close(instant: boolean?)
				ApplyOpenState(false, instant)
			end
			function SectionAPI:SetVisible(visible: boolean, instant: boolean?)
				local visibleState = visible == true
				if visibleState and SectionAPI.Visible and SectionFrame.Visible then
					return self
				end
				sectionRevealToken += 1
				local myToken = sectionRevealToken
				SectionAPI.Visible = visibleState

				if not visibleState then
					SectionFrame.Visible = false
					SyncPageCanvas()
					return self
				end

				local revealItems: { GuiObject } = {}
				for _, child in ipairs(ContentHolder:GetChildren()) do
					if child:IsA("GuiObject") and child:GetAttribute("_StealthxHidden") ~= true then
						table.insert(revealItems, child)
					end
				end
				table.sort(revealItems, function(a, b)
					return a.LayoutOrder < b.LayoutOrder
				end)

				if instant == true or not Page.Visible or not SectionAPI.Opened or #revealItems <= 2 then
					for _, child in ipairs(revealItems) do
						child.Visible = true
					end
					SectionFrame.Visible = true
					ScheduleSectionRefresh()
					SyncPageCanvas()
					return self
				end

				for _, child in ipairs(revealItems) do
					child.Visible = false
				end
				EnqueueLazyReveal(function()
					if myToken ~= sectionRevealToken or not SectionFrame.Parent then
						return
					end
					SectionFrame.Visible = true
					ScheduleSectionRefresh()
				end)
				-- Spread layout work over several frames when revealing long sections.
				local batchSize = 2
				for idx = 1, #revealItems, batchSize do
					local firstIndex = idx
					local lastIndex = math.min(#revealItems, idx + batchSize - 1)
					EnqueueLazyReveal(function()
						if myToken ~= sectionRevealToken or not SectionFrame.Parent then
							return
						end
						for k = firstIndex, lastIndex do
							local item = revealItems[k]
							if item and item.Parent and item:GetAttribute("_StealthxHidden") ~= true then
								item.Visible = true
							end
						end
						ScheduleSectionRefresh()
					end)
				end
				return self
			end
			function SectionAPI:IsVisible(): boolean
				return SectionAPI.Visible == true
			end
			function SectionAPI:SetTitle(newTitle: string)
				TitleLabel.Text = newTitle
			end
			function SectionAPI:SetDesc(newDesc: string)
				if not DescriptionLabel then
					DescriptionLabel = Language.New("TextLabel", {
						Text = newDesc,
						TextSize = 12,
						FontFace = MediumFont,
						TextTransparency = 0.45,
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = true,
						LayoutOrder = 2,
						Parent = TitleStack,
					})
				else
					DescriptionLabel.Text = newDesc
				end
			end

			if IsCollapsible then
				HeaderButton.Activated:Connect(function()
					ApplyOpenState(not SectionAPI.Opened, false)
				end)
			end

			return SectionAPI
		end

		local TabAPI = SectionClass.new(Page, nil, { TabName = TabName, SectionTitle = TabName })
		TabAPI.Name = TabName
		TabAPI.Button = TabButton
		TabAPI.Label = TabLabel
		TabAPI.Icon = TabIcon
		TabAPI.Page = Page

		local tabRefreshQueued = false
		local function RunTabSectionRefresh()
			if not Page or not Page.Parent or not Page.Visible then
				return
			end
			for _, fn in ipairs(TabSectionRefreshers) do
				fn()
			end
			if LeftColumn and LeftColumn.Parent then
				LeftColumn.AutomaticSize = Enum.AutomaticSize.None
				LeftColumn.AutomaticSize = Enum.AutomaticSize.Y
			end
			if RightColumn and RightColumn.Parent then
				RightColumn.AutomaticSize = Enum.AutomaticSize.None
				RightColumn.AutomaticSize = Enum.AutomaticSize.Y
			end
			if ColumnsHolder and ColumnsHolder.Parent then
				ColumnsHolder.AutomaticSize = Enum.AutomaticSize.None
				ColumnsHolder.AutomaticSize = Enum.AutomaticSize.Y
			end
			SyncPageCanvas()
		end
		TabAPI._RefreshSections = function()
			if tabRefreshQueued then
				return
			end
			tabRefreshQueued = true
			task.defer(function()
				tabRefreshQueued = false
				RunTabSectionRefresh()
				if Page and Page.Parent and Page.Visible then
					task.delay(0.05, RunTabSectionRefresh)
				end
			end)
		end

		function TabAPI:CreateSection(TitleOrOptions, SavePrefix: string?)
			return BuildSection(Page, TitleOrOptions, SavePrefix)
		end
		TabAPI.AddSection = TabAPI.CreateSection

		function TabAPI:AddLeftSection(TitleOrOptions, SavePrefix: string?)
			EnsureColumns()
			return BuildSection(LeftColumn, TitleOrOptions, SavePrefix)
		end

		function TabAPI:AddRightSection(TitleOrOptions, SavePrefix: string?)
			EnsureColumns()
			return BuildSection(RightColumn, TitleOrOptions, SavePrefix)
		end

		TabAPI._LazyBuilder = LazyBuilder
		TabAPI._Loaded = LazyBuilder == nil
		TabAPI._Loading = false

		function TabAPI:IsLoaded(): boolean
			return self._Loaded == true
		end

		function TabAPI:EnsureLoaded(): boolean
			if not WindowAPI.IsActive then
				return false
			end
			if self._Loaded then
				return true
			end
			if self._Loading then
				return false
			end
			local builder = self._LazyBuilder
			if type(builder) ~= "function" then
				self._Loaded = true
				return true
			end
			self._Loading = true
			local ok, err = pcall(builder, self)
			self._Loading = false
			self._Loaded = true
			self._LazyBuilder = nil
			if not ok then
				warn("[StealthxUI] Lazy tab load error (" .. TabName .. "): " .. tostring(err))
			end
			navigation.applyPendingConfig()
			if navigation.refreshResults then
				navigation.refreshResults()
			end
			if type(self._RefreshSections) == "function" then
				self._RefreshSections()
			end
			return ok
		end

		function TabAPI:OnLoad(builder: (any) -> ())
			if type(builder) ~= "function" then
				return self
			end
			self._LazyBuilder = builder
			self._Loaded = false
			if WindowAPI.CurrentTab == self or Page.Visible then
				task.defer(function()
					self:EnsureLoaded()
				end)
			else
				EnqueueLazyTab(self)
			end
			return self
		end
		TabAPI.SetLazyBuilder = TabAPI.OnLoad

		TabAPI.Visible = InitialVisible
		local tabRevealToken = 0
		function TabAPI:SetVisible(visible: boolean, instant: boolean?)
			local visibleState = visible == true
			tabRevealToken += 1
			local myToken = tabRevealToken
			TabAPI.Visible = visibleState
			if not visibleState then
				TabButton.Visible = false
				if WindowAPI.CurrentTab == TabAPI then
					Page.Visible = false
					WindowAPI.CurrentTab = nil
					for otherName, otherTab in pairs(WindowAPI.Tabs) do
						if
							otherTab ~= TabAPI
							and otherTab.Visible ~= false
							and otherTab.Button
							and otherTab.Button.Visible
						then
							local parentFrame = otherTab.Button.Parent
							if
								not parentFrame
								or not parentFrame:IsA("GuiObject")
								or parentFrame.Visible
								or parentFrame == Sidebar
							then
								WindowAPI:SelectTab(otherName)
								break
							end
						end
					end
				end
			else
				local function revealTab()
					if myToken ~= tabRevealToken or not TabButton.Parent then
						return
					end
					TabButton.Visible = true
					if not TabAPI._Loaded then
						EnqueueLazyTab(TabAPI)
					end
					if not WindowAPI.CurrentTab then
						WindowAPI:SelectTab(TabName)
					end
				end
				if instant == true then
					revealTab()
				else
					EnqueueLazyReveal(revealTab)
				end
			end
			return self
		end
		function TabAPI:IsVisible(): boolean
			return TabAPI.Visible == true
		end

		TabButton.MouseButton1Click:Connect(function()
			WindowAPI:SelectTab(TabName)
		end)
		WindowAPI.Tabs[TabName] = TabAPI
		if not WindowAPI.CurrentTab and InitialVisible then
			WindowAPI:SelectTab(TabName)
		elseif InitialVisible and not TabAPI._Loaded then
			EnqueueLazyTab(TabAPI)
		end
		return TabAPI
	end

	function WindowAPI:AddTab(TabNameOrOptions: any, IconName: string?, OnLoad: ((any) -> ())?)
		return CreateTabInto(Sidebar, TabNameOrOptions, IconName, OnLoad)
	end

	function WindowAPI:LoadAllTabs()
		local seen = {}
		for _, tab in pairs(self.Tabs) do
			if not seen[tab] then
				seen[tab] = true
				if type(tab.EnsureLoaded) == "function" and not tab._Loaded then
					tab:EnsureLoaded()
				end
			end
		end
	end

	navigation.createTab = CreateTabInto
	navigation.reveal = EnqueueLazyReveal
end
