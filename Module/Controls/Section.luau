local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local GetViewportSize = Runtime.GetViewportSize
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Parent.Core.Interface)
local Input = require(script.Parent.Parent.Core.Input)
local InputUtils = Input.InputUtils
local installLayout = require(script.Parent.Layout)
local installText = require(script.Parent.Text)
local installButton = require(script.Parent.Button)
local installToggle = require(script.Parent.Toggle)
local installMedia = require(script.Parent.Media)
local installDropdown = require(script.Parent.Dropdown)
local installInput = require(script.Parent.Input)
local installSlider = require(script.Parent.Slider)
local installKeybind = require(script.Parent.Keybind)
local installColorPicker = require(script.Parent.ColorPicker)
local installCodeView = require(script.Parent.CodeView)
local installViewport = require(script.Parent.Viewport)
local installPagination = require(script.Parent.Pagination)
local installTabs = require(script.Parent.Tabs)
local installAlert = require(script.Parent.Alert)
local installToggleGroup = require(script.Parent.ToggleGroup)
local installInputGroup = require(script.Parent.InputGroup)
local installBadge = require(script.Parent.Badge)
local installEmpty = require(script.Parent.Empty)
local installTable = require(script.Parent.Table)
local installStats = require(script.Parent.Stats)
local installRadioGroup = require(script.Parent.RadioGroup)
local installAccordion = require(script.Parent.Accordion)
local installSkeleton = require(script.Parent.Skeleton)

-- Each window owns its controls, flags and callbacks.
local function CreateSectionBuilder(context)
	local Section = {}
	local RegisterSearch = context.RegisterSearch
	local RegisterElement = context.RegisterElement
	local GetWindowLockState = context.GetWindowLockState
	local Language = context.Language

	Section.__index = Section
	local SemiBoldInter = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
	local MediumInter = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

	local function GetEdgeCompensatedFrame(frame: GuiObject)
		local pad = frame:FindFirstChildOfClass("UIPadding")
		local leftPadding = if pad then pad.PaddingLeft.Offset else 0
		local rightPadding = if pad then pad.PaddingRight.Offset else 0
		local topPadding = if pad then pad.PaddingTop.Offset else 0
		local bottomPadding = if pad then pad.PaddingBottom.Offset else 0
		local corner = frame:FindFirstChildOfClass("UICorner")
		local cornerRadius = if corner then corner.CornerRadius else Radius.Control
		return UDim2.new(0, -leftPadding, 0, -topPadding),
			UDim2.new(1, leftPadding + rightPadding, 1, topPadding + bottomPadding),
			cornerRadius
	end

	local function AttachElementHelpers(api: { [string]: any }, frame: GuiObject, options: any?)
		api.Frame = frame
		if api.Instance == nil then
			api.Instance = frame
		end
		api.Locked = false

		function api:Highlight(color: Color3?, duration: number?)
			if not frame or not frame.Parent then
				return self
			end
			local highlightColor = if typeof(color) == "Color3" then color else Color3.fromRGB(255, 255, 255)
			local durationSeconds = tonumber(duration) or 0.9
			local previousStroke = frame:FindFirstChild("ElementHighlightStroke")
			if previousStroke then
				previousStroke:Destroy()
			end
			local previousOverlay = frame:FindFirstChild("ElementHighlightOverlay")
			if previousOverlay then
				previousOverlay:Destroy()
			end

			local pos, size, cornerRadius = GetEdgeCompensatedFrame(frame)
			local highlightStroke = Instance.new("UIStroke")
			highlightStroke.Name = "ElementHighlightStroke"
			highlightStroke.Color = highlightColor
			highlightStroke.Thickness = 2
			highlightStroke.Transparency = 1
			highlightStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			highlightStroke.Parent = frame

			local highlightOverlay = Instance.new("Frame")
			highlightOverlay.Name = "ElementHighlightOverlay"
			highlightOverlay.Position = pos
			highlightOverlay.Size = size
			highlightOverlay.BackgroundColor3 = highlightColor
			highlightOverlay.BackgroundTransparency = 1
			highlightOverlay.BorderSizePixel = 0
			highlightOverlay.ZIndex = 20
			highlightOverlay.Parent = frame
			local highlightCorner = Instance.new("UICorner")
			highlightCorner.CornerRadius = cornerRadius
			highlightCorner.Parent = highlightOverlay

			Services.TweenService
				:Create(
					highlightStroke,
					TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Transparency = 0.15 }
				)
				:Play()
			Services.TweenService
				:Create(
					highlightOverlay,
					TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 0.84 }
				)
				:Play()
			task.delay(math.max(0.25, durationSeconds * 0.45), function()
				if not highlightStroke.Parent then
					return
				end
				local fadeOut = math.max(0.25, durationSeconds * 0.55)
				local strokeTween = Services.TweenService:Create(
					highlightStroke,
					TweenInfo.new(fadeOut, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Transparency = 1 }
				)
				local overlayTween = Services.TweenService:Create(
					highlightOverlay,
					TweenInfo.new(fadeOut, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 1 }
				)
				strokeTween:Play()
				overlayTween:Play()
				strokeTween.Completed:Connect(function()
					if highlightStroke.Parent then
						highlightStroke:Destroy()
					end
					if highlightOverlay.Parent then
						highlightOverlay:Destroy()
					end
				end)
			end)
			return self
		end

		function api:Lock(reason: string?)
			if not frame or not frame.Parent then
				return self
			end
			self.Locked = true
			if type(options) == "table" then
				options.Locked = true
			end
			local cover = frame:FindFirstChild("ElementLockCover")
			if not cover then
				local pos, size, cornerRadius = GetEdgeCompensatedFrame(frame)
				cover = Instance.new("TextButton")
				cover.Name = "ElementLockCover"
				cover.Position = pos
				cover.Size = size
				cover.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
				cover.BackgroundTransparency = 0.36
				cover.BorderSizePixel = 0
				cover.Text = ""
				cover.AutoButtonColor = false
				cover.Active = true
				cover.ZIndex = 35
				cover.Parent = frame
				local cCorner = Instance.new("UICorner")
				cCorner.CornerRadius = cornerRadius
				cCorner.Parent = cover
				local cStroke = Instance.new("UIStroke")
				cStroke.Color = Color3.fromRGB(255, 255, 255)
				cStroke.Transparency = 0.9
				cStroke.Thickness = 1
				cStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				cStroke.Parent = cover

				local row = Instance.new("Frame")
				row.Name = "LockRow"
				row.AnchorPoint = Vector2.new(0.5, 0.5)
				row.Position = UDim2.fromScale(0.5, 0.5)
				row.Size = UDim2.new(1, -16, 0, 18)
				row.BackgroundTransparency = 1
				row.ZIndex = 36
				row.Parent = cover
				local rowLayout = Instance.new("UIListLayout")
				rowLayout.FillDirection = Enum.FillDirection.Horizontal
				rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
				rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
				rowLayout.Padding = UDim.new(0, 6)
				rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
				rowLayout.Parent = row

				Interface.NewIcon("lock", {
					Size = UDim2.fromOffset(12, 12),
					IconColor3 = Color3.fromRGB(235, 235, 235),
					IconTransparency = 0.1,
					LayoutOrder = 1,
					ZIndex = 37,
					Parent = row,
				})
				local lbl = Instance.new("TextLabel")
				lbl.Name = "LockLabel"
				lbl.Size = UDim2.fromOffset(0, 18)
				lbl.AutomaticSize = Enum.AutomaticSize.X
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 11
				lbl.TextColor3 = Color3.fromRGB(235, 235, 235)
				lbl.TextTruncate = Enum.TextTruncate.AtEnd
				lbl.LayoutOrder = 2
				lbl.ZIndex = 37
				lbl.Parent = row
			end
			local lbl = cover:FindFirstChild("LockLabel", true)
			if lbl and lbl:IsA("TextLabel") then
				lbl.Text = if type(reason) == "string" and reason ~= "" then reason else "Locked"
			end
			cover.Visible = true
			for _, desc in ipairs(frame:GetDescendants()) do
				if desc:IsA("TextBox") then
					desc.TextEditable = false
				end
			end
			return self
		end

		function api:Unlock()
			self.Locked = false
			if type(options) == "table" then
				options.Locked = false
			end
			if frame then
				local cover = frame:FindFirstChild("ElementLockCover")
				if cover then
					cover:Destroy()
				end
				local legacyCover = frame:FindFirstChild("LockedCover")
				if legacyCover then
					legacyCover:Destroy()
				end
				for _, desc in ipairs(frame:GetDescendants()) do
					if desc:IsA("TextBox") then
						desc.TextEditable = true
					end
				end
			end
			return self
		end

		if type(api.Destroy) ~= "function" then
			function api:Destroy()
				if frame and frame.Parent then
					frame:Destroy()
				end
			end
		end

		local tooltipText: string? = if type(options) == "table"
				and type(options.Tooltip) == "string"
			then options.Tooltip
			else nil
		local tooltipActive = false
		local tooltipPopup: Frame? = nil
		local function hideTooltip()
			tooltipActive = false
			if tooltipPopup then
				tooltipPopup:Destroy()
				tooltipPopup = nil
			end
		end
		local function showTooltip()
			if not tooltipText or tooltipText == "" or not frame or not frame.Parent then
				return
			end
			hideTooltip()
			tooltipActive = true
			local gui = frame:FindFirstAncestorOfClass("ScreenGui")
			if not gui then
				return
			end
			local tip = Interface.New("Frame", {
				Name = "StealthxTooltip",
				BackgroundColor3 = Color3.fromRGB(16, 16, 16),
				BackgroundTransparency = 0.06,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromOffset(0, 0),
				ZIndex = 9999,
				UICorner = { CornerRadius = UDim.new(0, 7) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.84,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 9),
					PaddingRight = UDim.new(0, 9),
					PaddingTop = UDim.new(0, 5),
					PaddingBottom = UDim.new(0, 5),
				},
				Parent = gui,
			})
			Interface.New("TextLabel", {
				Text = Language.Translate(tooltipText),
				TextSize = 11,
				FontFace = Fonts.Inter,
				TextColor3 = Color3.fromRGB(235, 235, 235),
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromOffset(0, 0),
				ZIndex = 10000,
				Parent = tip,
			})
			tooltipPopup = tip
			task.defer(function()
				if not tooltipActive or not tip or not tip.Parent or not frame or not frame.Parent then
					return
				end
				local absolutePosition = frame.AbsolutePosition - InputUtils.GetLocalOrigin(gui)
				local absSize = frame.AbsoluteSize
				local tipSize = tip.AbsoluteSize
				local viewportSize = gui.AbsoluteSize
				if viewportSize.X <= 0 or viewportSize.Y <= 0 then
					viewportSize = GetViewportSize()
				end
				local x = math.clamp(
					absolutePosition.X + (absSize.X - tipSize.X) * 0.5,
					8,
					math.max(8, viewportSize.X - tipSize.X - 8)
				)
				local y = absolutePosition.Y - tipSize.Y - 6
				if y < 8 then
					y = absolutePosition.Y + absSize.Y + 6
				end
				tip.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
			end)
		end
		if frame:IsA("GuiObject") then
			frame.MouseEnter:Connect(function()
				if tooltipText and tooltipText ~= "" then
					showTooltip()
				end
			end)
			frame.MouseLeave:Connect(hideTooltip)
			frame.AncestryChanged:Connect(function(_, parent)
				if not parent then
					hideTooltip()
				end
			end)
		end
		function api:SetTooltip(newTip: string?)
			tooltipText = if type(newTip) == "string" and newTip ~= "" then newTip else nil
			if not tooltipText then
				hideTooltip()
			end
			return self
		end

		if type(api.SetVisible) ~= "function" then
			function api:SetVisible(visible: boolean)
				local vis = visible == true
				if frame then
					frame:SetAttribute("_StealthxHidden", if vis then nil else true)
					frame.Visible = vis
				end
				if not vis then
					hideTooltip()
				end
				return self
			end
		end
		if type(api.IsVisible) ~= "function" then
			function api:IsVisible(): boolean
				return if frame then frame.Visible else false
			end
		end
		if type(options) == "table" and options.Visible == false then
			api:SetVisible(false)
		end

		if type(RegisterElement) == "function" then
			RegisterElement(api)
		end

		if type(options) == "table" and options.Locked == true then
			api:Lock(options.LockReason)
		elseif type(GetWindowLockState) == "function" then
			local locked, winReason = GetWindowLockState()
			if locked then
				api:Lock(winReason)
			end
		end

		return api
	end

	local function CreateElementCard(
		parent: GuiObject,
		options: {
			Title: string?,
			Desc: string?,
			Icon: (string | number)?,
			IconSize: number?,
			IconAlign: Enum.VerticalAlignment?,
			TitleColor: Color3?,
			Clickable: boolean?,
			RightReserve: number?,
			MinHeight: number?,
			VerticalContent: boolean?,
		}
	)
		local className = if options.Clickable then "TextButton" else "Frame"
		local hasDesc = options.Desc ~= nil and options.Desc ~= ""
		local fixedHeight = options.MinHeight or 40
		local props: { [any]: any } = {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.955,
			Size = if hasDesc then UDim2.new(1, 0, 0, 0) else UDim2.new(1, 0, 0, fixedHeight),
			AutomaticSize = if hasDesc then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.91,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = {
				PaddingLeft = UDim.new(0, 11),
				PaddingRight = UDim.new(0, 11),
				PaddingTop = UDim.new(0, if hasDesc then 9 else 0),
				PaddingBottom = UDim.new(0, if hasDesc then 9 else 0),
			},
			Parent = parent,
		}
		if options.Clickable then
			props.Text = ""
		end
		local Card = Interface.New(className, props)
		Card:SetAttribute("_HasDesc", hasDesc)
		Card:SetAttribute("_FixedHeight", fixedHeight)

		if options.Clickable then
			Card.MouseEnter:Connect(function()
				Services.TweenService
					:Create(Card, DefaultTweenInfo, { BackgroundTransparency = 0.915 })
					:Play()
			end)
			Card.MouseLeave:Connect(function()
				Services.TweenService
					:Create(Card, DefaultTweenInfo, { BackgroundTransparency = 0.955 })
					:Play()
			end)
		end

		local rightReserve = options.RightReserve or 0
		local iconSize = options.IconSize or 17
		local iconGap = if iconSize >= 24 then 11 else 9
		local LeftGroup = Interface.New("Frame", {
			Name = "LeftGroup",
			AnchorPoint = if hasDesc then Vector2.new(0, 0) else Vector2.new(0, 0.5),
			Position = if hasDesc then UDim2.fromOffset(0, 0) else UDim2.fromScale(0, 0.5),
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -rightReserve, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = options.IconAlign or Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, iconGap),
			},
			Parent = Card,
		})

		local iconWidth = 0
		if options.Icon and options.Icon ~= "" then
			local iconObj = Interface.NewIcon(NormalizeIcon(options.Icon), {
				Size = UDim2.fromOffset(iconSize, iconSize),
				IconTransparency = if iconSize >= 24 then 0 else 0.15,
				LayoutOrder = 1,
				Parent = LeftGroup,
			})
			if iconSize >= 24 and iconObj and iconObj:IsA("ImageLabel") then
				Interface.New("UICorner", { CornerRadius = UDim.new(0, 7), Parent = iconObj })
			end
			iconWidth = iconSize + iconGap
		end

		local TextStack = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -iconWidth, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 2,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Vertical,
				Padding = UDim.new(0, 2),
			},
			Parent = LeftGroup,
		})

		local TitleLabel
		if options.Title and options.Title ~= "" then
			TitleLabel = Language.New("TextLabel", {
				Text = options.Title,
				TextSize = 14,
				FontFace = SemiBoldInter,
				TextColor3 = options.TitleColor or Color3.new(1, 1, 1),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				Parent = TextStack,
			})
		end

		local DescriptionLabel
		if options.Desc and options.Desc ~= "" then
			DescriptionLabel = Language.New("TextLabel", {
				Text = options.Desc,
				TextSize = 12,
				FontFace = MediumInter,
				TextColor3 = Color3.new(1, 1, 1),
				TextTransparency = 0.45,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 2,
				Parent = TextStack,
			})
		end

		return Card, TitleLabel, DescriptionLabel, LeftGroup
	end

	local function BindResponsiveCard(
		Card: GuiObject,
		LeftGroup: GuiObject,
		ControlFrame: GuiObject,
		options: {
			Threshold: number,
			RightReserve: number,
			WideSize: UDim2,
			CompactSize: UDim2?,
		}
	)
		local stackLayout: UIListLayout? = nil
		local lastCompact: boolean? = nil
		local function UpdateLayout()
			local w = Card.AbsoluteSize.X
			if w <= 0 then
				return
			end
			local isCompact = w < options.Threshold
			if isCompact == lastCompact then
				return
			end
			lastCompact = isCompact
			local cardPad = Card:FindFirstChildOfClass("UIPadding")
			local cardHasDesc = Card:GetAttribute("_HasDesc") == true
			local cardFixedH = tonumber(Card:GetAttribute("_FixedHeight")) or 40
			if isCompact then
				Card.AutomaticSize = Enum.AutomaticSize.Y
				Card.Size = UDim2.new(Card.Size.X.Scale, Card.Size.X.Offset, 0, 0)
				if cardPad then
					cardPad.PaddingTop = UDim.new(0, 9)
					cardPad.PaddingBottom = UDim.new(0, 9)
				end
				if not stackLayout then
					stackLayout = Interface.New("UIListLayout", {
						FillDirection = Enum.FillDirection.Vertical,
						Padding = UDim.new(0, 7),
						SortOrder = Enum.SortOrder.LayoutOrder,
						Parent = Card,
					})
				end
				LeftGroup.LayoutOrder = 1
				LeftGroup.AnchorPoint = Vector2.new(0, 0)
				LeftGroup.Position = UDim2.fromOffset(0, 0)
				LeftGroup.Size = UDim2.new(1, 0, 0, 0)
				ControlFrame.LayoutOrder = 2
				ControlFrame.AnchorPoint = Vector2.new(0, 0)
				ControlFrame.Position = UDim2.fromOffset(0, 0)
				ControlFrame.Size = options.CompactSize or UDim2.new(1, 0, 0, options.WideSize.Y.Offset)
			else
				if stackLayout then
					stackLayout:Destroy()
					stackLayout = nil
				end
				if cardHasDesc then
					Card.AutomaticSize = Enum.AutomaticSize.Y
					Card.Size = UDim2.new(Card.Size.X.Scale, Card.Size.X.Offset, 0, 0)
					if cardPad then
						cardPad.PaddingTop = UDim.new(0, 9)
						cardPad.PaddingBottom = UDim.new(0, 9)
					end
					LeftGroup.AnchorPoint = Vector2.new(0, 0)
					LeftGroup.Position = UDim2.fromOffset(0, 0)
				else
					Card.AutomaticSize = Enum.AutomaticSize.None
					Card.Size = UDim2.new(Card.Size.X.Scale, Card.Size.X.Offset, 0, cardFixedH)
					if cardPad then
						cardPad.PaddingTop = UDim.new(0, 0)
						cardPad.PaddingBottom = UDim.new(0, 0)
					end
					LeftGroup.AnchorPoint = Vector2.new(0, 0.5)
					LeftGroup.Position = UDim2.fromScale(0, 0.5)
				end
				LeftGroup.Size = UDim2.new(1, -options.RightReserve, 0, 0)
				ControlFrame.AnchorPoint = Vector2.new(1, 0.5)
				ControlFrame.Position = UDim2.new(1, 0, 0.5, 0)
				ControlFrame.Size = options.WideSize
			end
		end
		Card:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateLayout)
		task.defer(UpdateLayout)
	end

	function Section.new(
		Parent: GuiObject,
		Prefix: string?,
		Meta: { TabName: string?, SectionTitle: string? }?
	)
		return setmetatable({
			Parent = Parent,
			Prefix = Prefix or "",
			Meta = Meta or {},
		}, Section)
	end

	function Section:_IndexSearch(label: string, obj: GuiObject)
		if RegisterSearch and self.Meta.TabName then
			RegisterSearch({
				Label = label,
				TabName = self.Meta.TabName,
				SectionTitle = self.Meta.SectionTitle or "",
				Object = obj,
			})
		end
	end

	function Section:CreateRow(Padding: UDim?)
		local Row = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = self.Parent,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				Padding = Padding or UDim.new(0, 8),
			},
		})
		return Section.new(Row, self.Prefix, self.Meta)
	end

	context.AttachElementHelpers = AttachElementHelpers
	context.CreateElementCard = CreateElementCard
	context.BindResponsiveCard = BindResponsiveCard
	context.SemiBoldInter = SemiBoldInter
	context.MediumInter = MediumInter

	installAccordion(Section, context)
	installAlert(Section, context)
	installBadge(Section, context)
	installButton(Section, context)
	installCodeView(Section, context)
	installColorPicker(Section, context)
	installDropdown(Section, context)
	installEmpty(Section, context)
	installInput(Section, context)
	installInputGroup(Section, context)
	installKeybind(Section, context)
	installLayout(Section, context)
	installMedia(Section, context)
	installPagination(Section, context)
	installRadioGroup(Section, context)
	installSkeleton(Section, context)
	installSlider(Section, context)
	installStats(Section, context)
	installTable(Section, context)
	installTabs(Section, context)
	installText(Section, context)
	installToggle(Section, context)
	installToggleGroup(Section, context)
	installViewport(Section, context)
	Section._CreateElementCard = CreateElementCard
	return Section
end

return CreateSectionBuilder
