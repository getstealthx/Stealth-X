local Host = require(script.Parent.Host)
local copyToClipboard = Host.copyToClipboard
local SafeHttpGet = Host.SafeHttpGet
local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services
local Radius = Runtime.Radius
local Assets = require(script.Parent.Assets)
local Fonts = Assets.Fonts
local ResolveAsset = Assets.ResolveAsset
local Interface = require(script.Parent.Interface)
local Notifications = require(script.Parent.Notifications)
local ParseHexColor = Notifications.ParseHexColor

local function CreateAnnouncementController(ParentGui: ScreenGui, TopToast, IsUnloadedFn: () -> boolean)
	local SemiBoldInter = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
	local MediumInter = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

	local Controller = {
		ActivePopup = nil :: GuiObject?,
		PollingStarted = false,
	}

	local function FetchJson(baseUrl: string): any
		if type(baseUrl) ~= "string" or baseUrl == "" then
			return nil
		end
		local ok, body = SafeHttpGet(baseUrl)
		if not ok or type(body) ~= "string" or body == "" then
			return nil
		end
		local decoded, data = pcall(function()
			return Services.HttpService:JSONDecode(body)
		end)
		if decoded and type(data) == "table" then
			return data
		end
		return nil
	end

	local function FetchPayload(primaryUrl: string, fallbackUrl: string?): any
		local payload = FetchJson(primaryUrl)
		if payload then
			return payload
		end
		return if fallbackUrl then FetchJson(fallbackUrl) else nil
	end

	function Controller:ShowPopup(options: {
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
		if not ParentGui or not ParentGui.Parent or IsUnloadedFn() then
			return { Close = function() end, Screen = nil }
		end
		if self.ActivePopup and self.ActivePopup.Parent then
			self.ActivePopup:Destroy()
			self.ActivePopup = nil
		end

		local isGiveaway = tostring(options.Type or ""):lower() == "giveaway"
		local badgeLabel = if isGiveaway then "GIVEAWAY" else "ANNOUNCEMENT"
		local headerIcon = if isGiveaway then "gift" else "megaphone"
		local titleText = tostring(options.Title or "Announcement")
		local bodyText = tostring(options.Content or "")
		local giveawayCode = if type(options.Code) == "string" and options.Code ~= ""
			then options.Code
			else nil
		local linkUrl = if type(options.Link) == "string" and options.Link:match("^https?://%S+$")
			then options.Link
			else nil
		local linkTitle = if type(options.LinkTitle) == "string" and options.LinkTitle:match("%S")
			then options.LinkTitle
			else "Copy Link"
		local cardTrans = if tonumber(options.Transparency) ~= nil
			then math.clamp(tonumber(options.Transparency) :: number, 0, 0.22)
			else 0.08

		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		local cardWidth = math.clamp(viewport.X - 28, 280, 440)
		local maxBodyHeight = math.clamp(viewport.Y - 240, 90, 240)

		local PopupGui = Instance.new("ScreenGui")
		PopupGui.Name = "StealthxAnnouncementPopup"
		PopupGui.ResetOnSpawn = false
		PopupGui.IgnoreGuiInset = true
		PopupGui.DisplayOrder = 500002
		PopupGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		pcall(function()
			(PopupGui :: any).ScreenInsets = Enum.ScreenInsets.None
		end)
		pcall(function()
			(PopupGui :: any).ClipToDeviceSafeArea = false
		end)
		Interface.ProtectGui(PopupGui)
		PopupGui.Parent = ParentGui.Parent or Interface.GetScreenParent()

		local Root = Interface.New("Frame", {
			Name = "PopupRoot",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ClipsDescendants = false,
			ZIndex = 9600,
			Parent = PopupGui,
		})
		self.ActivePopup = PopupGui

		local Backdrop = Interface.New("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(-120, -120),
			Size = UDim2.new(1, 240, 1, 240),
			ZIndex = 9601,
			Parent = Root,
		})

		local Card = Interface.New("CanvasGroup", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0, cardWidth, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.fromRGB(15, 15, 15),
			BackgroundTransparency = cardTrans,
			GroupTransparency = 1,
			ZIndex = 9602,
			UICorner = { CornerRadius = Radius.Modal },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.86,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = Root,
		})
		local CardScale = Interface.New("UIScale", { Scale = 0.94, Parent = Card })

		if type(options.Image) == "string" and options.Image:match("%S") then
			local imgAsset = ResolveAsset(options.Image, "announcement_bg.png")
			if imgAsset and imgAsset ~= "" then
				Interface.New("ImageLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Image = imgAsset,
					ImageTransparency = 0.55,
					ScaleType = Enum.ScaleType.Crop,
					ZIndex = 9602,
					Parent = Card,
				})
				Interface.New("Frame", {
					BackgroundColor3 = Color3.fromRGB(10, 10, 10),
					BackgroundTransparency = 0.35,
					Size = UDim2.fromScale(1, 1),
					ZIndex = 9603,
					Parent = Card,
				})
			end
		end

		local Body = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			ZIndex = 9604,
			UIPadding = {
				PaddingLeft = UDim.new(0, 16),
				PaddingRight = UDim.new(0, 16),
				PaddingTop = UDim.new(0, 16),
				PaddingBottom = UDim.new(0, 14),
			},
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 10) },
			Parent = Card,
		})

		local TopRow = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 24),
			LayoutOrder = 1,
			ZIndex = 9605,
			Parent = Body,
		})
		local Pill = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.92,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 22),
			ZIndex = 9605,
			UICorner = { CornerRadius = UDim.new(1, 0) },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.86,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 9) },
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 5),
			},
			Parent = TopRow,
		})
		Interface.NewIcon(headerIcon, {
			Size = UDim2.fromOffset(12, 12),
			IconTransparency = 0.1,
			LayoutOrder = 1,
			ZIndex = 9606,
			Parent = Pill,
		})
		Interface.New("TextLabel", {
			Text = badgeLabel,
			FontFace = SemiBoldInter,
			TextSize = 10,
			TextColor3 = Color3.fromRGB(235, 235, 235),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = 2,
			ZIndex = 9606,
			Parent = Pill,
		})
		local CloseIconBtn = Interface.New("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.95,
			Text = "",
			ZIndex = 9606,
			UICorner = { CornerRadius = UDim.new(0, 7) },
			Parent = TopRow,
		})
		Interface.NewIcon("x", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(13, 13),
			IconTransparency = 0.25,
			ZIndex = 9607,
			Parent = CloseIconBtn,
		})

		Interface.New("TextLabel", {
			Text = titleText,
			FontFace = SemiBoldInter,
			TextSize = 17,
			TextColor3 = Color3.fromRGB(250, 250, 250),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			LayoutOrder = 2,
			ZIndex = 9605,
			Parent = Body,
		})

		local ContentScroll = Interface.New("ScrollingFrame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			LayoutOrder = 3,
			ZIndex = 9605,
			Parent = Body,
		})
		local ContentLbl = Interface.New("TextLabel", {
			Text = bodyText,
			FontFace = MediumInter,
			TextSize = 13,
			TextColor3 = Color3.fromRGB(205, 205, 205),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextWrapped = true,
			RichText = true,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			ZIndex = 9605,
			Parent = ContentScroll,
		})
		local function SyncBodyHeight()
			local h = math.clamp(math.ceil(ContentLbl.TextBounds.Y) + 4, 20, maxBodyHeight)
			ContentScroll.Size = UDim2.new(1, 0, 0, h)
		end
		ContentLbl:GetPropertyChangedSignal("TextBounds"):Connect(SyncBodyHeight)
		task.defer(SyncBodyHeight)

		if giveawayCode then
			local CodeBox = Interface.New("Frame", {
				BackgroundColor3 = Color3.fromRGB(8, 8, 8),
				BackgroundTransparency = 0.25,
				Size = UDim2.new(1, 0, 0, 38),
				LayoutOrder = 4,
				ZIndex = 9605,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) },
				Parent = Body,
			})
			Interface.New("TextLabel", {
				Text = giveawayCode,
				FontFace = Fonts.Mono,
				TextSize = 13,
				TextColor3 = Color3.fromRGB(245, 245, 245),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Size = UDim2.new(1, -84, 1, 0),
				ZIndex = 9606,
				Parent = CodeBox,
			})
			local CopyCodeBtn = Interface.New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(76, 24),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.91,
				Text = "Copy Code",
				FontFace = MediumInter,
				TextSize = 11,
				TextColor3 = Color3.fromRGB(240, 240, 240),
				ZIndex = 9606,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				Parent = CodeBox,
			})
			CopyCodeBtn.MouseButton1Click:Connect(function()
				if copyToClipboard then
					pcall(copyToClipboard, giveawayCode)
				end
				CopyCodeBtn.Text = "Copied"
				task.delay(1.4, function()
					if CopyCodeBtn and CopyCodeBtn.Parent then
						CopyCodeBtn.Text = "Copy Code"
					end
				end)
			end)
		end

		local Footer = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 32),
			LayoutOrder = 5,
			ZIndex = 9605,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
			},
			Parent = Body,
		})

		local closing = false
		local function ClosePopup()
			if closing then
				return
			end
			closing = true
			if self.ActivePopup == PopupGui then
				self.ActivePopup = nil
			end
			Services.TweenService
				:Create(Backdrop, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
				:Play()
			Services.TweenService
				:Create(Card, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { GroupTransparency = 1 })
				:Play()
			Services.TweenService
				:Create(CardScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { Scale = 0.94 })
				:Play()
			task.delay(0.18, function()
				if PopupGui and PopupGui.Parent then
					PopupGui:Destroy()
				end
			end)
			if type(options.OnClosed) == "function" then
				pcall(options.OnClosed)
			end
		end

		local CloseBtn = Interface.New("TextButton", {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 30),
			BackgroundColor3 = Color3.fromRGB(22, 22, 22),
			BackgroundTransparency = 0,
			Text = "Close",
			FontFace = MediumInter,
			TextSize = 13,
			TextColor3 = Color3.fromRGB(215, 215, 215),
			LayoutOrder = 1,
			ZIndex = 9606,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.fromRGB(40, 40, 40),
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) },
			Parent = Footer,
		})

		if linkUrl then
			local LinkBtn = Interface.New("TextButton", {
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 30),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BackgroundTransparency = 0,
				Text = linkTitle,
				FontFace = SemiBoldInter,
				TextSize = 13,
				TextColor3 = Color3.fromRGB(10, 10, 10),
				LayoutOrder = 2,
				ZIndex = 9606,
				UICorner = { CornerRadius = Radius.Control },
				UIPadding = { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) },
				Parent = Footer,
			})
			LinkBtn.MouseButton1Click:Connect(function()
				if copyToClipboard then
					pcall(copyToClipboard, linkUrl)
				end
				LinkBtn.Text = "Copied"
				task.delay(1.4, function()
					if LinkBtn and LinkBtn.Parent then
						LinkBtn.Text = linkTitle
					end
				end)
			end)
		end

		Backdrop.Activated:Connect(ClosePopup)
		CloseIconBtn.MouseButton1Click:Connect(ClosePopup)
		CloseBtn.MouseButton1Click:Connect(ClosePopup)

		Services.TweenService
			:Create(Backdrop, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.55 })
			:Play()
		Services.TweenService
			:Create(
				Card,
				TweenInfo.new(0.24, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
				{ GroupTransparency = 0 }
			)
			:Play()
		Services.TweenService
			:Create(
				CardScale,
				TweenInfo.new(0.24, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
				{ Scale = 1 }
			)
			:Play()

		return { Close = ClosePopup, Screen = Root }
	end

	function Controller:StartPolling(customUrl: string?, fallbackUrl: string?)
		if self.PollingStarted or not customUrl or customUrl == "" then
			return
		end
		self.PollingStarted = true
		local shownPopups, activePopups, pendingPopups, processingPopup = {}, {}, {}, false
		local shownNotifies, activeNotifies, pendingNotifies, processingNotify = {}, {}, {}, false

		local function RunNotifyQueue()
			if processingNotify or #pendingNotifies == 0 then
				return
			end
			processingNotify = true
			task.spawn(function()
				while not IsUnloadedFn() and #pendingNotifies > 0 do
					local item = table.remove(pendingNotifies, 1)
					local entry, key, signature = item.entry, item.key, item.signature
					if activeNotifies[key] == signature then
						local finished = false
						local duration = tonumber(entry.duration)
						if not duration or duration <= 0 then
							duration = 4
						end
						local controller = TopToast:Show({
							Title = entry.title,
							Description = entry.description,
							TitleIcon = entry.icon,
							Content = entry.content,
							Color = ParseHexColor(entry.color),
							Transparency = entry.transparent,
							Duration = duration,
							OnClosed = function()
								finished = true
							end,
						})
						local deadline = os.clock() + duration + 2
						while not IsUnloadedFn() and not finished and os.clock() < deadline do
							if activeNotifies[key] ~= signature then
								if controller and controller.Close then
									controller.Close()
								end
								break
							end
							task.wait(0.15)
						end
						if not IsUnloadedFn() and #pendingNotifies > 0 then
							task.wait(0.3)
						end
					end
				end
				processingNotify = false
			end)
		end

		local function RunPopupQueue()
			if processingPopup or #pendingPopups == 0 then
				return
			end
			processingPopup = true
			task.spawn(function()
				while not IsUnloadedFn() and #pendingPopups > 0 do
					local item = table.remove(pendingPopups, 1)
					local entry, key, signature = item.entry, item.key, item.signature
					while
						not IsUnloadedFn()
						and activePopups[key] == signature
						and self.ActivePopup
						and self.ActivePopup.Parent
					do
						task.wait(0.2)
					end
					if IsUnloadedFn() then
						break
					end
					if activePopups[key] == signature then
						local content = tostring(entry.content or "")
						local code = nil
						if tostring(entry.type or ""):lower() == "giveaway" then
							if type(entry.code) == "string" then
								code = entry.code:match("^%s*(.-)%s*$")
								if code == "" then
									code = nil
								end
							end
							local firstLine = content:match("^[^\r\n]*") or ""
							local plainLine = firstLine:gsub("<[^>]*>", "")
							local parsed = plainLine:match("^%s*[Cc][Oo][Dd][Ee]%s*:%s*(.-)%s*$")
								or plainLine:match(
									"^%s*[Rr][Ee][Dd][Ee][Ee][Mm]%s+[Cc][Oo][Dd][Ee]%s*:%s*(.-)%s*$"
								)
							if parsed and parsed ~= "" and (not code or code == parsed) then
								code = parsed
								content = content:sub(#firstLine + 1):gsub("^%s+", "")
							end
						end
						local link = if type(entry.links) == "table" then entry.links[1] else entry.links
						local controller = self:ShowPopup({
							Title = entry.title,
							Content = content,
							Type = entry.type,
							Code = code,
							Image = entry.image,
							Link = link,
							LinkTitle = entry.linktitle,
							Transparency = entry.transparent,
						})
						while not IsUnloadedFn() and controller.Screen and controller.Screen.Parent do
							if activePopups[key] ~= signature then
								controller.Close()
							end
							task.wait(0.2)
						end
					end
				end
				processingPopup = false
			end)
		end

		local function applyPayload(payload)
			if IsUnloadedFn() or type(payload) ~= "table" then
				return
			end
			if type(payload.notify) == "table" then
				local current = {}
				for idx, entry in ipairs(payload.notify) do
					if type(entry) ~= "table" then
						continue
					end
					local placeId = tonumber(entry.placeid)
					if
						entry.enabled == true
						and (placeId == nil or placeId == 0 or placeId == game.PlaceId)
						and type(entry.title) == "string"
						and entry.title:match("%S")
						and type(entry.content) == "string"
						and entry.content:match("%S")
					then
						local key = tostring(entry.id or idx)
						local signature = Services.HttpService:JSONEncode({
							entry.title,
							entry.description or "",
							entry.content,
							entry.icon or "",
							entry.transparent or "",
							entry.duration or "",
						})
						current[key] = signature
						if shownNotifies[key] ~= signature then
							table.insert(pendingNotifies, { entry = entry, key = key, signature = signature })
						end
					end
				end
				activeNotifies = current
				shownNotifies = current
				RunNotifyQueue()
			end
			if type(payload.announcements) == "table" then
				local current = {}
				for idx, entry in ipairs(payload.announcements) do
					if type(entry) ~= "table" then
						continue
					end
					local placeId = tonumber(entry.placeid)
					if
						entry.enabled == true
						and (placeId == nil or placeId == 0 or placeId == game.PlaceId)
						and type(entry.title) == "string"
						and entry.title:match("%S")
						and type(entry.content) == "string"
						and entry.content:gsub("<[^>]*>", ""):match("%S")
					then
						local link = if type(entry.links) == "table" then entry.links[1] else entry.links
						local key = tostring(entry.id or idx)
						local signature = Services.HttpService:JSONEncode({
							entry.title,
							entry.content,
							entry.type or "",
							entry.code or "",
							entry.image or "",
							entry.transparent or "",
							link or "",
							entry.linktitle or "",
						})
						current[key] = signature
						if shownPopups[key] ~= signature then
							table.insert(pendingPopups, { entry = entry, key = key, signature = signature })
						end
					end
				end
				activePopups = current
				shownPopups = current
				RunPopupQueue()
			end
		end
		task.spawn(function()
			while not IsUnloadedFn() do
				applyPayload(FetchPayload(customUrl, fallbackUrl))
				for _ = 1, 60 do
					if IsUnloadedFn() then
						break
					end
					task.wait(1)
				end
			end
		end)
	end

	function Controller:Destroy()
		if self.ActivePopup and self.ActivePopup.Parent then
			self.ActivePopup:Destroy()
			self.ActivePopup = nil
		end
	end

	return Controller
end

return CreateAnnouncementController
