local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local IsMobileDevice = Runtime.IsMobileDevice
local GetViewportSize = Runtime.GetViewportSize
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local TrackConnection = Runtime.TrackConnection
local ClearConnections = Runtime.ClearConnections
local Storage = require(script.Parent.Parent.Core.Storage)
local CreateConfigStore = Storage.CreateConfigStore
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local DefaultLogo = Assets.DefaultLogo
local Icons = Assets.Icons
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Parent.Core.Interface)
local Input = require(script.Parent.Parent.Core.Input)
local CreateDragController = Input.CreateDragController
local AttachResize = Input.AttachResize
local Highlighter = require(script.Parent.Parent.Core.Highlighter)
local Notifications = require(script.Parent.Parent.Core.Notifications)
local CreateSonner = Notifications.CreateSonner
local CreateTopToast = Notifications.CreateTopToast
local CreateContextMenuController = require(script.Parent.Parent.Core.ContextMenu)
local CreateModalController = require(script.Parent.Parent.Core.Modal)
local CreateDialogFactory = require(script.Parent.Parent.Core.Dialog)
local DropdownModule = require(script.Parent.Parent.Core.DropdownOverlay)
local CreateDropdownOverlay = DropdownModule.CreateDropdownOverlay
local CreateLanguageController = require(script.Parent.Parent.Core.Language)
local CreateAnnouncementController = require(script.Parent.Parent.Core.Announcements)
local CreateSectionBuilder = require(script.Parent.Parent.Controls.Section)
local BackgroundModule = require(script.Parent.Background)
local CreateWindowBackground = BackgroundModule.CreateWindowBackground
local createHeader = require(script.Parent.Header)
local installFooter = require(script.Parent.Footer)
local installSheet = require(script.Parent.Sheet)
local installProfiles = require(script.Parent.Profiles)
local installTabs = require(script.Parent.Tabs)
local installTabGroups = require(script.Parent.TabGroups)
local installSearch = require(script.Parent.Search)
local createChatBuilder = require(script.Parent.Chat)

return function(StealthxUI)
	function StealthxUI:CreateWindow(Options: {
		Title: string?,
		Subtitle: (string | {
			Texts: { string }?,
			Messages: { string }?,
			TypeSpeed: number?,
			EraseSpeed: number?,
			HoldTime: number?,
		})?,
		Author: (string | {
			Texts: { string }?,
			Messages: { string }?,
			TypeSpeed: number?,
			EraseSpeed: number?,
			HoldTime: number?,
		})?,
		Logo: (string | number)?,
		logoAnimated: boolean?,
		Icon: (string | number)?,
		ToggleIcon: (string | number)?,
		Radius: number?,
		Acrylic: boolean?,
		AcrylicTransparency: number?,
		Transparency: number?,
		BackgroundImage: (string | number | boolean)?,
		Background: (string | number | boolean)?,
		bgAnimated: boolean?,
		BackgroundImageEnabled: boolean?,
		BackgroundImageTransparency: number?,
		OverlayTransparency: number?,
		Footer: boolean?,
		User: { Enabled: boolean?, Anonymous: boolean? }?,
		ExecutorBadge: boolean?,
		FpsBadge: boolean?,
		DropdownStyle: ("Modal" | "Menu")?,
		ElementSpacing: number?,
		FeatureSpacing: number?,
		OpenButton: {
			Title: string?,
			Icon: (string | number)?,
			Enabled: boolean?,
			Position: UDim2?,
			OnlyIcon: boolean?,
			Draggable: boolean?,
			CornerRadius: UDim?,
			StrokeThickness: number?,
			Scale: number?,
			Color: (ColorSequence | Color3)?,
			BackgroundColor3: Color3?,
			BackgroundTransparency: number?,
		}?,
		Size: UDim2?,
		MinSize: Vector2?,
		AutoScale: boolean?,
		MobileSize: UDim2?,
		MobileScale: number?,
		SidebarWidth: number?,
		ConfigFolder: string?,
		ConfigFile: string?,
		AutoPersist: boolean?,
		PersistLanguage: boolean?,
		DPIScale: number?,
		ToggleKey: Enum.KeyCode?,
		ShowSearch: boolean?,
		PreloadTabs: boolean?,
		LazyTabDelay: number?,
		Singleton: boolean?,
		AnnouncePopup: boolean?,
		AnnouncementUrl: string?,
		AnnouncementFallbackUrl: string?,
		Key: string?,
		OnUnload: (() -> ())?,
	}?)
		Options = Options or {}
		local Title = Options.Title or "StealthxUI"
		local RawLogo = if Options.Logo ~= nil
			then Options.Logo
			elseif Options.Icon ~= nil then Options.Icon
			else DefaultLogo
		local Logo = NormalizeIcon(RawLogo)
		local ToggleIcon = if Options.ToggleIcon ~= nil then NormalizeIcon(Options.ToggleIcon) else Logo
		local WindowRadius = if type(Options.Radius) == "number"
			then UDim.new(0, Options.Radius)
			else Radius.Window
		local AcrylicEnabled = if Options.Acrylic ~= nil then Options.Acrylic else true
		local AcrylicTransparency =
			math.clamp(tonumber(Options.AcrylicTransparency or Options.Transparency) or 0.28, 0, 0.95)
		local ElementSpacing =
			math.clamp(tonumber(Options.ElementSpacing or Options.FeatureSpacing) or 6, 0, 24)
		local SpacingLayouts: { { Layout: UIListLayout, OnChange: (() -> ())? } } = {}
		local function GetElementSpacing(): number
			return ElementSpacing
		end
		local function TrackSpacingLayout(layout: UIListLayout, onChange: (() -> ())?)
			table.insert(SpacingLayouts, { Layout = layout, OnChange = onChange })
		end

		local function GetSectionTransparency()
			return math.clamp(AcrylicTransparency + 0.24, 0, 0.95)
		end
		local initialViewport = GetViewportSize()
		local isMobile = IsMobileDevice() or initialViewport.X < 740 or initialViewport.Y < 460
		local AutoScaleEnabled = Options.AutoScale ~= false
		local UserDPIScale = math.clamp(tonumber(Options.DPIScale) or 1, 0.4, 2)
		local MobileScale = math.clamp(tonumber(Options.MobileScale) or 0.90, 0.4, 1)
		local DefaultMobileSize = Options.MobileSize or UDim2.fromOffset(560, 360)
		local MobileTargetW =
			math.max(360, DefaultMobileSize.X.Offset > 0 and DefaultMobileSize.X.Offset or 560)
		local MobileTargetH =
			math.max(220, DefaultMobileSize.Y.Offset > 0 and DefaultMobileSize.Y.Offset or 360)
		local DefaultDesktopSize = Options.Size or UDim2.fromOffset(660, 440)
		local DesktopTargetW =
			math.max(440, DefaultDesktopSize.X.Offset > 0 and DefaultDesktopSize.X.Offset or 660)
		local DesktopTargetH =
			math.max(260, DefaultDesktopSize.Y.Offset > 0 and DefaultDesktopSize.Y.Offset or 440)
		local WindowSize = if isMobile then DefaultMobileSize else DefaultDesktopSize
		local MinSize = Options.MinSize or Vector2.new(520, 280)
		local ConfigFolder = Options.ConfigFolder or "StealthxUI"
		local ToggleKey: Enum.KeyCode? = if Options.ToggleKey ~= nil
			then Options.ToggleKey
			else Enum.KeyCode.RightControl

		local WindowConnections = {}
		local Flags = {}
		local SearchIndex = {}
		local SectionFrames: { Frame } = {}
		local ConfigStore =
			CreateConfigStore(if Options.AutoPersist == true then ConfigFolder else nil, Options.ConfigFile)
		local Language = CreateLanguageController(
			if Options.PersistLanguage then CreateConfigStore(ConfigFolder, "Language.json") else ConfigStore
		)
		local DragController = CreateDragController(WindowConnections)

		local WindowKey = tostring(Options.Key or Title)
		local ScreenParent = Interface.GetScreenParent()
		if Options.Singleton ~= false then
			StealthxUI:DestroyActiveWindows(WindowKey)
			pcall(function()
				for _, child in ipairs(ScreenParent:GetChildren()) do
					if
						child:IsA("ScreenGui") and (child:GetAttribute("StealthxUI_WindowKey") == WindowKey)
					then
						pcall(function()
							child:Destroy()
						end)
					end
				end
			end)
		end

		local ScreenGui = Interface.New("ScreenGui", {
			Name = Title,
			DisplayOrder = 100000,
			ResetOnSpawn = false,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		})
		if isMobile then
			ScreenGui.IgnoreGuiInset = true
			pcall(function()
				(ScreenGui :: any).ScreenInsets = Enum.ScreenInsets.None
			end)
			pcall(function()
				(ScreenGui :: any).ClipToDeviceSafeArea = false
			end)
		end
		ScreenGui:SetAttribute("StealthxUI_WindowKey", WindowKey)
		Interface.ProtectGui(ScreenGui)
		ScreenGui.Parent = ScreenParent

		local OpenButtonGui = Interface.New("ScreenGui", {
			Name = Title .. "_OpenButton",
			DisplayOrder = 2147483647,
			ResetOnSpawn = false,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		})
		OpenButtonGui:SetAttribute("StealthxUI_WindowKey", WindowKey)
		Interface.ProtectGui(OpenButtonGui)
		OpenButtonGui.Parent = ScreenParent

		local MainFrame = Interface.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(15, 15, 15),
			BackgroundTransparency = if AcrylicEnabled then AcrylicTransparency else 0,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = WindowSize,
			ZIndex = 0,
			UICorner = { CornerRadius = WindowRadius },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.87,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = ScreenGui,
		})

		local UIScale = Interface.New("UIScale", {
			Scale = UserDPIScale,
			Parent = MainFrame,
		})
		local function GetDPIScale()
			return UIScale.Scale
		end

		local Background = CreateWindowBackground(Options, MainFrame, WindowRadius, ConfigFolder)

		local ResizeHandles = AttachResize(DragController, {
			MainFrame = MainFrame,
			MinimumSize = MinSize,
			Mirrored = true,
			LockedPosition = true,
			GetDPIScale = GetDPIScale,
		})

		local BottomDragBar = Interface.New("Frame", {
			Name = "BottomDragBar",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 6),
			Size = UDim2.fromOffset(160, 4),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.78,
			ZIndex = 99,
			UICorner = { CornerRadius = Radius.Pill },
			Parent = MainFrame,
		})
		local BottomDragHitbox = Interface.New("TextButton", {
			Name = "Hitbox",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, 16, 1, 14),
			BackgroundTransparency = 1,
			Text = "",
			Active = true,
			ZIndex = 100,
			Parent = BottomDragBar,
		})
		BottomDragHitbox.MouseEnter:Connect(function()
			Services.TweenService
				:Create(BottomDragBar, DefaultTweenInfo, {
					Size = UDim2.fromOffset(180, 4),
					BackgroundTransparency = 0.35,
				})
				:Play()
		end)
		BottomDragHitbox.MouseLeave:Connect(function()
			Services.TweenService
				:Create(BottomDragBar, DefaultTweenInfo, {
					Size = UDim2.fromOffset(160, 4),
					BackgroundTransparency = 0.78,
				})
				:Play()
		end)
		DragController.Setup(MainFrame, BottomDragHitbox, nil, { GetDPIScale = GetDPIScale })

		local ResizeCorner = Interface.New("Frame", {
			Name = "ResizeIndicator",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(1, 1),
			Size = UDim2.fromOffset(32, 32),
			BackgroundTransparency = 1,
			ZIndex = 99,
			Parent = MainFrame,
		})
		local ResizeCornerImg = Interface.New("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, -16, 0.5, -16),
			Size = UDim2.fromOffset(96, 96),
			BackgroundTransparency = 1,
			Image = "rbxassetid://120997033468887",
			ImageColor3 = Color3.new(1, 1, 1),
			ImageTransparency = 0.78,
			ZIndex = 99,
			Parent = ResizeCorner,
		})
		if ResizeHandles and ResizeHandles.RightBottom then
			ResizeHandles.RightBottom.AnchorPoint = Vector2.new(0.5, 0.5)
			ResizeHandles.RightBottom.Position = UDim2.new(1, 2, 1, 2)
			ResizeHandles.RightBottom.Size = UDim2.fromOffset(36, 36)
			ResizeHandles.RightBottom.MouseEnter:Connect(function()
				Services.TweenService
					:Create(ResizeCornerImg, DefaultTweenInfo, { ImageTransparency = 0.25 })
					:Play()
			end)
			ResizeHandles.RightBottom.MouseLeave:Connect(function()
				Services.TweenService
					:Create(ResizeCornerImg, DefaultTweenInfo, { ImageTransparency = 0.78 })
					:Play()
			end)
		end

		local OpenButtonEnabled = true
		local OpenButtonDraggable = true
		local OpenButtonCustomTitle = false

		local topInset = 0
		pcall(function()
			local topLeftInset = Services.GuiService:GetGuiInset()
			topInset = topLeftInset.Y
		end)
		local topMargin = if topInset >= 50 then 12 elseif topInset > 0 then 4 else 12
		local defaultButtonY = topMargin - topInset

		local ShowButtonHost = Interface.New("Frame", {
			Name = "OpenButton",
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 0, 0, defaultButtonY),
			Size = UDim2.fromOffset(0, 44),
			Active = true,
			Visible = OpenButtonEnabled,
			ZIndex = 20000,
			Parent = OpenButtonGui,
		})

		local ShowButtonScale = Interface.New("UIScale", {
			Scale = 1,
		})
		local ShowButtonCorner = Interface.New("UICorner", {
			CornerRadius = Radius.Pill,
		})
		local ShowButtonGradient = Interface.New("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(220, 220, 220), Color3.fromRGB(70, 70, 70)),
		})
		local ShowButtonStroke = Interface.New("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Color3.new(1, 1, 1),
			Thickness = 1.25,
			Transparency = 0,
		})
		ShowButtonGradient.Parent = ShowButtonStroke

		local ShowButtonPill = Interface.New("Frame", {
			Name = "Pill",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Color3.fromRGB(15, 15, 15),
			BackgroundTransparency = 0.15,
			Size = UDim2.fromOffset(0, 44),
			ZIndex = 99,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 4),
			},
			UIPadding = {
				PaddingLeft = UDim.new(0, 4),
				PaddingRight = UDim.new(0, 4),
			},
			Parent = ShowButtonHost,
		})
		ShowButtonScale.Parent = ShowButtonPill
		ShowButtonCorner.Parent = ShowButtonPill
		ShowButtonStroke.Parent = ShowButtonPill

		local DragHandle = Interface.New("Frame", {
			Name = "Drag",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(36, 36),
			LayoutOrder = 1,
			Active = true,
			ZIndex = 100,
			Parent = ShowButtonPill,
		})
		local DragHandleIcon = Interface.NewIcon("move", {
			Name = "MoveIcon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(17, 17),
			IconTransparency = 0.35,
			ZIndex = 101,
			Parent = DragHandle,
		})
		DragHandle.MouseEnter:Connect(function()
			Services.TweenService
				:Create(
					DragHandleIcon,
					DefaultTweenInfo,
					Icons.ResolveProperties(DragHandleIcon.ClassName, { IconTransparency = 0.05 })
				)
				:Play()
		end)
		DragHandle.MouseLeave:Connect(function()
			Services.TweenService
				:Create(
					DragHandleIcon,
					DefaultTweenInfo,
					Icons.ResolveProperties(DragHandleIcon.ClassName, { IconTransparency = 0.35 })
				)
				:Play()
		end)

		local OpenButtonDivider = Interface.New("Frame", {
			Name = "Divider",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.88,
			Size = UDim2.new(0, 1, 0, 22),
			LayoutOrder = 2,
			ZIndex = 100,
			Parent = ShowButtonPill,
		})

		local ShowButtonActionCorner = Interface.New("UICorner", {
			CornerRadius = Radius.Pill,
		})
		local ShowButtonActionPadding = Interface.New("UIPadding", {
			PaddingLeft = UDim.new(0, 11),
			PaddingRight = UDim.new(0, 11),
		})
		local ShowButton = Interface.New("TextButton", {
			Name = "Action",
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, 36),
			Text = "",
			Active = true,
			LayoutOrder = 3,
			ZIndex = 100,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
			},
			Parent = ShowButtonPill,
		})
		ShowButtonActionCorner.Parent = ShowButton
		ShowButtonActionPadding.Parent = ShowButton

		local ShowButtonIcon = Interface.NewIcon(ToggleIcon, {
			Name = "Logo",
			Size = UDim2.fromOffset(20, 20),
			LayoutOrder = 1,
			ZIndex = 101,
			Parent = ShowButton,
		})
		local ShowButtonLabel = Language.New("TextLabel", {
			Name = "Title",
			Text = Title,
			TextSize = 15,
			FontFace = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium),
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			TextYAlignment = Enum.TextYAlignment.Center,
			LayoutOrder = 2,
			ZIndex = 101,
			Parent = ShowButton,
		})

		ShowButtonPill:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local s = ShowButtonScale.Scale
			if s > 0 then
				ShowButtonHost.Size =
					UDim2.fromOffset(ShowButtonPill.AbsoluteSize.X / s, ShowButtonPill.AbsoluteSize.Y / s)
			end
		end)
		ShowButton.MouseEnter:Connect(function()
			Services.TweenService
				:Create(
					ShowButton,
					TweenInfo.new(0.12, Enum.EasingStyle.Quad),
					{ BackgroundTransparency = 0.92 }
				)
				:Play()
		end)
		ShowButton.MouseLeave:Connect(function()
			Services.TweenService
				:Create(
					ShowButton,
					TweenInfo.new(0.12, Enum.EasingStyle.Quad),
					{ BackgroundTransparency = 1 }
				)
				:Play()
		end)

		local NotificationWrapper = Interface.New("Frame", {
			Name = "Sonner",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 285, 1, 0),
			Position = UDim2.fromScale(1, 1),
			AnchorPoint = Vector2.new(1, 1),
			ZIndex = 5000,
			ClipsDescendants = true,
			Parent = ScreenGui,
		})
		local Sonner = CreateSonner(NotificationWrapper)
		local TopToastGui = Instance.new("ScreenGui")
		TopToastGui.Name = "StealthxTopNotify"
		TopToastGui:SetAttribute("StealthxUI_WindowKey", WindowKey)
		TopToastGui.ResetOnSpawn = false
		TopToastGui.IgnoreGuiInset = true
		TopToastGui.DisplayOrder = 500010
		TopToastGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		Interface.ProtectGui(TopToastGui)
		TopToastGui.Parent = ScreenGui.Parent or Interface.GetScreenParent()
		local TopToast = CreateTopToast(TopToastGui)
		function Sonner.top(optsOrText: any, duration: number?, icon: string?)
			return TopToast:Show(optsOrText, duration, icon)
		end

		local ContextMenu = CreateContextMenuController(ScreenGui, {
			GetDPIScale = GetDPIScale,
			Connections = WindowConnections,
		})
		local Unloaded = false
		local function overlayAlpha()
			return if AcrylicEnabled then math.clamp(AcrylicTransparency * 0.25, 0, 0.16) else 0
		end
		local ColorPickerPopup = {}
		function ColorPickerPopup:Get(create)
			if not self.controller then
				self.controller = create(ScreenGui, GetDPIScale, WindowConnections)
				self.Popup = self.controller.Popup
				self.Popup.BackgroundTransparency = overlayAlpha()
			end
			return self.controller
		end
		function ColorPickerPopup:Close()
			if self.controller then
				self.controller:Close()
			end
		end
		local ModalController = CreateModalController(MainFrame, ContextMenu, DragController, GetDPIScale)
		local DialogClass = CreateDialogFactory(MainFrame)
		local DropdownOverlay = {}
		function DropdownOverlay:Open(settings)
			if not self.controller then
				self.controller = CreateDropdownOverlay(MainFrame, WindowRadius)
				self.Panel = self.controller.Panel
				self.Panel.BackgroundTransparency = overlayAlpha()
			end
			return self.controller:Open(settings)
		end
		function DropdownOverlay:Close()
			if self.controller then
				self.controller:Close()
			end
		end
		local WindowElements: { any } = {}
		local WindowLockedAll = false
		local WindowLockedReason: string? = nil

		local SectionClass = CreateSectionBuilder({
			ContextMenu = ContextMenu,
			ColorPickerPopup = ColorPickerPopup,
			ConfigStore = ConfigStore,
			Flags = Flags,
			ConnectionBucket = WindowConnections,
			RegisterSearch = function(entry)
				table.insert(SearchIndex, entry)
			end,
			DropdownOverlay = DropdownOverlay,
			DefaultDropdownStyle = Options.DropdownStyle or "Modal",
			GetElementSpacing = GetElementSpacing,
			TrackSpacingLayout = TrackSpacingLayout,
			RegisterElement = function(element)
				table.insert(WindowElements, element)
			end,
			GetWindowLockState = function()
				return WindowLockedAll, WindowLockedReason
			end,
			Language = Language,
		})
		local header = createHeader(MainFrame, Language, Options, WindowRadius, AcrylicEnabled, Title, Logo)
		local AnnounceController = CreateAnnouncementController(ScreenGui, TopToast, function()
			return Unloaded
		end)
		local WindowAPI = {
			ScreenGui = ScreenGui,
			MainFrame = MainFrame,
			IsActive = true,
			WindowKey = WindowKey,
			Flags = Flags,
			Notify = Sonner,
			Sonner = Sonner,
			TopToast = TopToast,
			Announcements = AnnounceController,
			ContextMenu = ContextMenu,
			ModalController = ModalController,
			Highlighter = Highlighter,
			Interface = Interface,
			Tabs = {},
			CurrentTab = nil,
		}

		local WindowCleanupCallbacks: { () -> () } = {}

		function WindowAPI:OnUnload(callback: () -> ())
			if type(callback) == "function" then
				table.insert(WindowCleanupCallbacks, callback)
			end
		end

		Language.Install(WindowAPI, header.Buttons, ContextMenu, header.TitleHolder, header.AddButton)
		function WindowAPI:Unload()
			if Unloaded then
				return
			end
			Unloaded = true
			local index = table.find(StealthxUI.Windows, self)
			if index then
				table.remove(StealthxUI.Windows, index)
			end
			Background:Destroy()
			header:Destroy()
			self.IsActive = false

			for _, callback in ipairs(WindowCleanupCallbacks) do
				pcall(callback)
			end
			table.clear(WindowCleanupCallbacks)
			TopToast:ClearAll()
			if TopToastGui and TopToastGui.Parent then
				TopToastGui:Destroy()
			end
			AnnounceController:Destroy()
			ClearConnections(WindowConnections)
			if Options.OnUnload then
				pcall(Options.OnUnload)
			end
			pcall(function()
				OpenButtonGui:Destroy()
			end)
			if ScreenGui.Parent then
				ScreenGui:Destroy()
			end
		end
		WindowAPI.Destroy = WindowAPI.Unload
		ScreenGui.Destroying:Once(function()
			if not Unloaded then
				task.defer(function()
					WindowAPI:Unload()
				end)
			end
		end)

		function WindowAPI:Toggle(visible: boolean?)
			local nextState = if visible ~= nil then visible else not MainFrame.Visible
			MainFrame.Visible = nextState
			ShowButtonHost.Visible = OpenButtonEnabled
			if not nextState then
				ColorPickerPopup:Close()
				DropdownOverlay:Close()
				if ContextMenu.CurrentContext then
					ContextMenu.CurrentContext.Close()
				end
			end
		end

		function WindowAPI:SetTitle(newTitle: string)
			header.Title.Text = newTitle
			if not OpenButtonCustomTitle then
				ShowButtonLabel.Text = newTitle
			end
		end
		function WindowAPI:SetLogoAnimated(value: boolean)
			header.LogoAnimation:Set(value == true)
		end
		function WindowAPI:SetLogo(newLogo: string | number, newToggleIcon: (string | number)?)
			header.LogoAnimation:Set(false)
			local resolvedLogo = NormalizeIcon(newLogo)
			header.Icon = Interface.SetIcon(header.Icon, resolvedLogo)
			if newToggleIcon ~= nil then
				ShowButtonIcon = Interface.SetIcon(ShowButtonIcon, NormalizeIcon(newToggleIcon))
			else
				ShowButtonIcon = Interface.SetIcon(ShowButtonIcon, resolvedLogo)
			end
		end
		WindowAPI.SetIcon = WindowAPI.SetLogo
		function WindowAPI:SetToggleIcon(newToggleIcon: string | number)
			ShowButtonIcon = Interface.SetIcon(ShowButtonIcon, NormalizeIcon(newToggleIcon))
		end
		function WindowAPI:EditOpenButton(settings: {
			Title: string?,
			Icon: (string | number)?,
			Enabled: boolean?,
			Position: UDim2?,
			OnlyIcon: boolean?,
			Draggable: boolean?,
			CornerRadius: UDim?,
			StrokeThickness: number?,
			Scale: number?,
			Color: (ColorSequence | Color3)?,
			BackgroundColor3: Color3?,
			BackgroundTransparency: number?,
		})
			if type(settings) ~= "table" then
				return
			end
			if settings.Enabled ~= nil then
				OpenButtonEnabled = settings.Enabled
				ShowButtonHost.Visible = OpenButtonEnabled
			end
			if settings.Draggable ~= nil then
				OpenButtonDraggable = settings.Draggable
				DragHandle.Visible = OpenButtonDraggable
				OpenButtonDivider.Visible = OpenButtonDraggable
			end
			if settings.Position ~= nil then
				ShowButtonHost.Position = settings.Position
			end
			if settings.OnlyIcon ~= nil then
				ShowButtonLabel.Visible = not settings.OnlyIcon
				local pad = if settings.OnlyIcon then UDim.new(0, 8) else UDim.new(0, 11)
				ShowButtonActionPadding.PaddingLeft = pad
				ShowButtonActionPadding.PaddingRight = pad
			end
			if settings.Title ~= nil then
				OpenButtonCustomTitle = true
				ShowButtonLabel.Text = settings.Title
			end
			if settings.Icon ~= nil then
				ShowButtonIcon = Interface.SetIcon(ShowButtonIcon, NormalizeIcon(settings.Icon))
			end
			if settings.Color ~= nil then
				if typeof(settings.Color) == "ColorSequence" then
					ShowButtonGradient.Color = settings.Color
				elseif typeof(settings.Color) == "Color3" then
					ShowButtonGradient.Color = ColorSequence.new(settings.Color)
				end
			end
			if settings.CornerRadius ~= nil then
				ShowButtonCorner.CornerRadius = settings.CornerRadius
				ShowButtonActionCorner.CornerRadius =
					UDim.new(settings.CornerRadius.Scale, math.max(0, settings.CornerRadius.Offset - 4))
			end
			if settings.StrokeThickness ~= nil then
				ShowButtonStroke.Thickness = settings.StrokeThickness
			end
			if settings.Scale ~= nil then
				ShowButtonScale.Scale = math.clamp(settings.Scale, 0.5, 2)
			end
			if settings.BackgroundColor3 ~= nil then
				ShowButtonPill.BackgroundColor3 = settings.BackgroundColor3
			end
			if settings.BackgroundTransparency ~= nil then
				ShowButtonPill.BackgroundTransparency = settings.BackgroundTransparency
			end
		end
		function WindowAPI:SetToggleKey(key: Enum.KeyCode?)
			ToggleKey = key
		end

		if type(Options.OpenButton) == "table" then
			WindowAPI:EditOpenButton(Options.OpenButton)
		end

		local ApplyResponsiveLayout: (() -> ())? = nil
		WindowAPI.IsMobile = isMobile

		function WindowAPI:SetDPIScale(scale: number | string)
			if type(scale) == "string" then
				local cleaned = (scale:gsub("%%", ""))
				scale = (tonumber(cleaned) or 100) / 100
			end
			UserDPIScale = math.clamp(tonumber(scale) or 1, 0.5, 2)
			if ApplyResponsiveLayout then
				ApplyResponsiveLayout()
			else
				UIScale.Scale = UserDPIScale
			end
		end

		function WindowAPI:SetAutoScale(enabled: boolean)
			AutoScaleEnabled = enabled == true
			if ApplyResponsiveLayout then
				ApplyResponsiveLayout()
			end
		end

		function WindowAPI:SetMobileScale(scale: number)
			MobileScale = math.clamp(tonumber(scale) or 0.90, 0.4, 1)
			if ApplyResponsiveLayout then
				ApplyResponsiveLayout()
			end
		end

		TrackConnection(
			Services.UserInputService.InputBegan:Connect(function(inputEvent, gpe)
				if gpe or not ToggleKey then
					return
				end
				if inputEvent.KeyCode == ToggleKey then
					WindowAPI:Toggle()
				end
			end),
			WindowConnections
		)

		header.AddButton("minus", 999, function()
			WindowAPI:Toggle(false)
		end)
		local closeConfirmDialog = nil
		header.AddButton("x", 1000, function()
			if Unloaded then
				return
			end
			if closeConfirmDialog and closeConfirmDialog.Root and closeConfirmDialog.Root.Parent then
				return
			end
			closeConfirmDialog = DialogClass.new({
				Title = "Close Menu?",
				Description = "Closing " .. tostring(Title) .. " will stop all active features.",
				Icon = "triangle-alert",
				Footer = {
					Cancel = {
						Type = "Secondary",
						Text = "Cancel",
						LayoutOrder = 1,
						Action = function(d)
							closeConfirmDialog = nil
							d:Dismiss()
						end,
					},
					Confirm = {
						Type = "Primary",
						Text = "Close",
						LayoutOrder = 2,
						Action = function(d)
							closeConfirmDialog = nil
							d:Dismiss()
							WindowAPI:Unload()
						end,
					},
				},
			})
			if closeConfirmDialog and closeConfirmDialog.Root then
				closeConfirmDialog.Root.AncestryChanged:Connect(function(_, parent)
					if not parent then
						closeConfirmDialog = nil
					end
				end)
			end
		end)

		DragController.Setup(MainFrame, header.Frame, nil, { GetDPIScale = GetDPIScale })
		local function HandleOpenButtonDrag(info, input: InputObject)
			if not OpenButtonDraggable then
				return
			end
			local delta = input.Position - info.StartPosition
			local framePosition: UDim2 = info.FramePosition
			local viewport = GetViewportSize()
			local maxOffsetX = math.max(120, math.floor(viewport.X * 0.45))
			local minOffsetY = -topInset
			local maxOffsetY = math.max(40, math.floor(viewport.Y - topInset - 48))
			ShowButtonHost.Position = UDim2.new(
				framePosition.X.Scale,
				math.clamp(framePosition.X.Offset + delta.X, -maxOffsetX, maxOffsetX),
				framePosition.Y.Scale,
				math.clamp(framePosition.Y.Offset + delta.Y, minOffsetY, maxOffsetY)
			)
		end
		DragController.Setup(ShowButtonHost, DragHandle, HandleOpenButtonDrag, { GetDPIScale = GetDPIScale })
		local ShowDrag = DragController.Setup(
			ShowButtonHost,
			ShowButton,
			HandleOpenButtonDrag,
			{ GetDPIScale = GetDPIScale }
		)
		TrackConnection(
			ShowButton.Activated:Connect(function()
				if not ShowDrag.Moved then
					WindowAPI:Toggle()
				end
			end),
			WindowConnections
		)

		local ShowFooter = Options.Footer ~= false
		local FooterHeight = if ShowFooter then 38 else 0
		local Body = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, header.Height),
			Size = UDim2.new(1, 0, 1, -(header.Height + FooterHeight)),
			ZIndex = 2,
			Parent = MainFrame,
		})

		installFooter(WindowAPI, MainFrame, Options, ShowFooter, WindowConnections)
		local BaseSidebarWidth = tonumber(Options.SidebarWidth) or 156
		local SidebarWidth = BaseSidebarWidth
		local SidebarBox = Interface.New("Frame", {
			Name = "SidebarBox",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, SidebarWidth, 1, 0),
			ClipsDescendants = true,
			Parent = Body,
		})
		local Sidebar = Interface.New("ScrollingFrame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.new(1, -2, 1, -8),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			UIPadding = {
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 8),
				PaddingTop = UDim.new(0, 4),
				PaddingBottom = UDim.new(0, 4),
			},
			UIListLayout = { Padding = UDim.new(0, 4) },
			Parent = SidebarBox,
		})

		local SidebarDivider = Interface.New("Frame", {
			Name = "SidebarDivider",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.91,
			Position = UDim2.fromOffset(SidebarWidth, 0),
			Size = UDim2.new(0, 1, 1, 0),
			ZIndex = 3,
			Parent = Body,
		})

		local ContentHost = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(SidebarWidth + 1, 0),
			Size = UDim2.new(1, -(SidebarWidth + 1), 1, 0),
			ClipsDescendants = true,
			Parent = Body,
		})

		ApplyResponsiveLayout = function()
			if Unloaded or not MainFrame or not MainFrame.Parent then
				return
			end
			local viewport = GetViewportSize()
			local guiSize = ScreenGui.AbsoluteSize
			-- The root size already includes the selected inset policy. Do not
			-- subtract the Roblox top inset a second time.
			if guiSize.X <= 0 or guiSize.Y <= 0 then
				guiSize = viewport
				if not ScreenGui.IgnoreGuiInset then
					pcall(function()
						local topLeftInset = Services.GuiService:GetGuiInset()
						guiSize = Vector2.new(viewport.X, math.max(1, viewport.Y - topLeftInset.Y))
					end)
				end
			end
			local compact = IsMobileDevice() or viewport.X < 740 or viewport.Y < 460
			WindowAPI.IsMobile = compact

			local targetSidebar = if compact then math.min(130, BaseSidebarWidth) else BaseSidebarWidth
			if SidebarWidth ~= targetSidebar then
				SidebarWidth = targetSidebar
				SidebarBox.Size = UDim2.new(0, SidebarWidth, 1, 0)
				SidebarDivider.Position = UDim2.fromOffset(SidebarWidth, 0)
				ContentHost.Position = UDim2.fromOffset(SidebarWidth + 1, 0)
				ContentHost.Size = UDim2.new(1, -(SidebarWidth + 1), 1, 0)
			end

			ShowButtonScale.Scale = if compact then 0.88 else 1

			local targetWidth = if compact then MobileTargetW else DesktopTargetW
			local targetHeight = if compact then MobileTargetH else DesktopTargetH
			MainFrame.Size = UDim2.fromOffset(targetWidth, targetHeight)

			if AutoScaleEnabled then
				local marginX = if compact then 20 else 36
				local marginY = if compact then 16 else 36
				local fitSize = guiSize
				if ScreenGui.IgnoreGuiInset then
					-- Keep the centered window clear of physical cutouts when possible,
					-- without shifting its center toward the larger safe margin.
					pcall(function()
						local full = Services.GuiService:GetInsetArea(Enum.ScreenInsets.None)
						local safe = Services.GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)
						local center = (full.Min + full.Max) * 0.5
						local halfW = math.min(center.X - safe.Min.X, safe.Max.X - center.X)
						local halfH = math.min(center.Y - safe.Min.Y, safe.Max.Y - center.Y)
						if halfW > 0 and halfH > 0 then
							fitSize =
								Vector2.new(math.min(guiSize.X, halfW * 2), math.min(guiSize.Y, halfH * 2))
						end
					end)
				end
				local usableWidth = math.max(240, fitSize.X - marginX)
				local usableHeight = math.max(180, fitSize.Y - marginY)
				local fitScale = math.min(usableWidth / targetWidth, usableHeight / targetHeight, 1)
				local targetScale = if compact then math.min(MobileScale, fitScale) else fitScale
				UIScale.Scale = math.clamp(UserDPIScale * targetScale, 0.4, 2)
			else
				UIScale.Scale = UserDPIScale
			end
		end

		TrackConnection(
			ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				if ApplyResponsiveLayout then
					ApplyResponsiveLayout()
				end
			end),
			WindowConnections
		)
		ApplyResponsiveLayout()
		local viewportConnection: RBXScriptConnection? = nil
		local function BindCameraViewport()
			if viewportConnection then
				pcall(viewportConnection.Disconnect, viewportConnection)
				viewportConnection = nil
			end
			local world = Services.Workspace or workspace
			local camera = world and world.CurrentCamera
			if camera then
				viewportConnection = TrackConnection(
					camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
						if ApplyResponsiveLayout then
							ApplyResponsiveLayout()
						end
					end),
					WindowConnections
				)
			end
		end
		BindCameraViewport()
		local worldService = Services.Workspace or workspace
		if worldService then
			TrackConnection(
				worldService:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
					BindCameraViewport()
					if ApplyResponsiveLayout then
						ApplyResponsiveLayout()
					end
				end),
				WindowConnections
			)
		end

		local function ApplyAcrylicSurface()
			local baseTransparency = if AcrylicEnabled then AcrylicTransparency else 0
			MainFrame.BackgroundTransparency = baseTransparency
			header:SetAcrylic(AcrylicEnabled)
			local sectionTransparency = if AcrylicEnabled then GetSectionTransparency() else 0
			for _, sectionFrame in ipairs(SectionFrames) do
				if sectionFrame and sectionFrame.Parent then
					local customColor = sectionFrame:GetAttribute("CustomBoxColor")
					local customTransparency = sectionFrame:GetAttribute("CustomBoxTrans")
					sectionFrame.BackgroundColor3 = customColor or Color3.fromRGB(18, 18, 18)
					sectionFrame.BackgroundTransparency = if customTransparency ~= nil
						then customTransparency
						else sectionTransparency
				end
			end
			local overlayTransparency = overlayAlpha()
			ModalController.DefaultTransparency = overlayTransparency
			for _, modalFrame in ipairs(ModalController.Frames) do
				if modalFrame and modalFrame.Parent then
					modalFrame.BackgroundTransparency = overlayTransparency
				end
			end
			if DropdownOverlay.Panel then
				DropdownOverlay.Panel.BackgroundTransparency = overlayTransparency
			end
			if ContextMenu.Frame then
				ContextMenu.Frame.BackgroundTransparency = overlayTransparency
			end
			if ColorPickerPopup.Popup then
				ColorPickerPopup.Popup.BackgroundTransparency = overlayTransparency
			end
			if Sonner.SetTransparency then
				Sonner:SetTransparency(baseTransparency)
			end
			if TopToast.SetTransparency then
				TopToast:SetTransparency(overlayTransparency)
			end
		end
		ApplyAcrylicSurface()

		function WindowAPI:TopNotify(optsOrText: any, duration: number?, icon: string?)
			return TopToast:Show(optsOrText, duration, icon)
		end
		function WindowAPI:ShowAnnouncement(opts: {
			Title: string?,
			Content: string?,
			Type: string?,
			Code: string?,
			Image: string?,
			Link: string?,
			LinkTitle: string?,
			Transparency: number?,
			OnClosed: (() -> ())?,
		})
			return AnnounceController:ShowPopup(opts)
		end
		function WindowAPI:StartAnnouncements(customUrl: string?, fallbackUrl: string?)
			AnnounceController:StartPolling(customUrl, fallbackUrl)
		end
		function WindowAPI:LockAll(reason: string?)
			WindowLockedAll = true
			WindowLockedReason = reason
			for _, element in ipairs(WindowElements) do
				if
					type(element) == "table"
					and element.Frame
					and element.Frame.Parent
					and type(element.Lock) == "function"
				then
					element:Lock(reason)
				end
			end
		end
		function WindowAPI:UnlockAll()
			WindowLockedAll = false
			WindowLockedReason = nil
			for _, element in ipairs(WindowElements) do
				if
					type(element) == "table"
					and element.Frame
					and element.Frame.Parent
					and type(element.Unlock) == "function"
				then
					element:Unlock()
				end
			end
		end
		function WindowAPI:ShowStatus(settings)
			return StealthxUI:ShowStatus(settings)
		end
		function WindowAPI:ShowRateLimit(settings)
			return StealthxUI:ShowRateLimit(settings)
		end
		function WindowAPI:ShowAlert(settings)
			return StealthxUI:ShowAlert(settings)
		end
		function WindowAPI:ShowWarning(settings)
			return StealthxUI:ShowWarning(settings)
		end
		function WindowAPI:ShowError(settings)
			return StealthxUI:ShowError(settings)
		end
		function WindowAPI:ShowExecutionRejected(settings)
			return StealthxUI:ShowExecutionRejected(settings)
		end
		function WindowAPI:CreateLoadingScreen(settings)
			return StealthxUI:CreateLoadingScreen(settings)
		end
		if Options.AnnouncePopup == true or (Options :: any).Announcements == true then
			AnnounceController:StartPolling(Options.AnnouncementUrl, Options.AnnouncementFallbackUrl)
		end

		function WindowAPI:SetAcrylic(enabled: boolean)
			AcrylicEnabled = enabled
			ApplyAcrylicSurface()
		end

		function WindowAPI:SetAcrylicTransparency(value: number)
			AcrylicTransparency = math.clamp(tonumber(value) or 0.28, 0, 0.95)
			ApplyAcrylicSurface()
		end
		WindowAPI.SetTransparency = WindowAPI.SetAcrylicTransparency

		WindowAPI.BackgroundImage = Background.Image
		WindowAPI.DarkOverlay = Background.Overlay
		function WindowAPI:SetBgAnimated(enabled: boolean)
			Background:SetAnimated(enabled)
		end
		WindowAPI.SetBackgroundAnimated = WindowAPI.SetBgAnimated
		function WindowAPI:SetBackgroundImage(image: (string | number | boolean)?)
			Background:SetImage(image)
		end
		function WindowAPI:SetBackgroundImageEnabled(enabled: boolean)
			Background:SetImage(enabled == true)
		end
		function WindowAPI:SetBackgroundImageTransparency(value: number)
			Background.Image.ImageTransparency = math.clamp(tonumber(value) or 0.15, 0, 1)
		end
		function WindowAPI:SetOverlayTransparency(value: number)
			Background.Overlay.BackgroundTransparency = math.clamp(tonumber(value) or 0.45, 0, 1)
		end
		function WindowAPI:SetElementSpacing(px: number)
			ElementSpacing = math.clamp(tonumber(px) or 6, 0, 24)
			for _, entry in ipairs(SpacingLayouts) do
				if entry.Layout and entry.Layout.Parent then
					entry.Layout.Padding = UDim.new(0, ElementSpacing)
					if entry.OnChange then
						entry.OnChange()
					end
				end
			end
		end
		WindowAPI.SetFeatureSpacing = WindowAPI.SetElementSpacing

		local TopButtonOrder = 0
		function WindowAPI:AddTopButton(IconName: string, Callback: () -> ())
			TopButtonOrder += 1
			return header.AddButton(IconName, TopButtonOrder, Callback)
		end

		function WindowAPI:CreateModal(ModalTitle: string, ModalIcon: string?)
			return ModalController:CreateModal(ModalTitle, ModalIcon)
		end

		function WindowAPI:CreateDialog(DialogProps)
			return DialogClass.new(DialogProps)
		end

		function WindowAPI:WrapSection(ParentFrame: GuiObject, SavePrefix: string?)
			return SectionClass.new(ParentFrame, SavePrefix)
		end

		local navigation = {
			Options = Options,
			Language = Language,
			Sidebar = Sidebar,
			ContentHost = ContentHost,
			SectionClass = SectionClass,
			SectionFrames = SectionFrames,
			MainFrame = MainFrame,
			TrackSpacingLayout = TrackSpacingLayout,
			GetElementSpacing = GetElementSpacing,
			WindowConnections = WindowConnections,
			GetDPIScale = GetDPIScale,
			TopButtons = header.Buttons,
			HeaderMedium = header.Medium,
			HeaderSemiBold = header.SemiBold,
			SearchIndex = SearchIndex,
			ConfigFolder = ConfigFolder,
			Flags = Flags,
			Sonner = Sonner,
			ModalController = ModalController,
			GetSectionTransparency = GetSectionTransparency,
			isAcrylic = function()
				return AcrylicEnabled
			end,
			getTransparency = function()
				return AcrylicTransparency
			end,
			getToggleKey = function()
				return ToggleKey
			end,
			createChatTab = createChatBuilder(WindowAPI, ContentHost, Language),
		}
		function WindowAPI:AddChatTab(options)
			return navigation.createChatTab(Sidebar, options)
		end
		installSheet(WindowAPI, MainFrame, WindowRadius, Language, SectionClass, GetElementSpacing)
		installProfiles(WindowAPI, navigation)
		installTabs(WindowAPI, navigation)
		installTabGroups(WindowAPI, navigation)
		installSearch(WindowAPI, navigation)

		table.insert(StealthxUI.Windows, WindowAPI)
		return WindowAPI
	end
end
