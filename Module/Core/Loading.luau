local Assets = require(script.Parent.Assets)
local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services
local Interface = require(script.Parent.Interface)
local makeStatusObj = require(script.Parent.Screen)

local DEFAULT_LOADING_STAGES = {
	{ key = "prepare", label = "Preparing interface", icon = "rbxassetid://138813829483190" },
	{ key = "load", label = "Loading assets", icon = "rbxassetid://95110638826999" },
	{ key = "ready", label = "Ready", icon = "rbxassetid://126174487049903" },
}
local DEFAULT_LOADER_SPLASH = "rbxassetid://132800388967463"
return function(StealthxUI)
	function StealthxUI:CreateLoadingScreen(config: { [string]: any }?)
		config = if type(config) == "table" then config else {}
		local stages = if type(config.Stages) == "table" and #config.Stages > 0
			then config.Stages
			else DEFAULT_LOADING_STAGES
		local COLORS = {
			white = Color3.fromRGB(245, 245, 245),
			muted = Color3.fromRGB(153, 153, 153),
			track = Color3.fromRGB(68, 68, 68),
		}

		local function tweenObj(object: Instance?, duration: number, properties: { [string]: any })
			if not object or not object.Parent then
				return nil
			end
			local ok, anim = pcall(function()
				return Services.TweenService:Create(
					object,
					TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
					properties
				)
			end)
			if ok and anim then
				anim:Play()
				return anim
			end
			return nil
		end

		local okParent, parent = pcall(Interface.GetScreenParent)
		if not okParent or not parent then
			return {
				Closed = true,
				SetStep = function() end,
				SetDetail = function() end,
				SetTarget = function() end,
				set = function() end,
				setTarget = function() end,
				Close = function() end,
				close = function() end,
			}
		end

		pcall(function()
			local previous = parent:FindFirstChild("StealthXNativeLoader")
			if previous then
				previous:Destroy()
			end
		end)

		local screen = makeStatusObj("ScreenGui", nil, {
			Name = "StealthXNativeLoader",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 1000000,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		}) :: ScreenGui
		Interface.ProtectGui(screen)
		screen.Parent = parent

		local root = makeStatusObj("Frame", screen, {
			Name = "Root",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Active = false,
			ZIndex = 1,
		})
		local loadingBackdrop = makeStatusObj("Frame", root, {
			Name = "LoadingBackdrop",
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0, 0),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Active = false,
			ZIndex = 2,
		})
		local splashImage = makeStatusObj("ImageLabel", root, {
			Name = "StealthXSplash",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.82, 0, 0, 150),
			BackgroundTransparency = 1,
			Image = Assets.ResolveAsset(config.SplashImage or DEFAULT_LOADER_SPLASH),
			ImageTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 3,
		}) :: ImageLabel
		makeStatusObj("UISizeConstraint", splashImage, {
			MinSize = Vector2.new(250, 90),
			MaxSize = Vector2.new(560, 170),
		})

		local targetText = makeStatusObj("TextLabel", root, {
			Name = "Target",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -52),
			Size = UDim2.new(0.84, 0, 0, 29),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = tostring(config.Target or "Finding your game"),
			TextColor3 = COLORS.white,
			TextTransparency = 1,
			TextSize = 21,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 5,
		}) :: TextLabel
		local detailText = makeStatusObj("TextLabel", root, {
			Name = "Detail",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, -24),
			Size = UDim2.new(0.84, 0, 0, 30),
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			Text = tostring(config.Detail or "Getting things ready…"),
			TextColor3 = COLORS.muted,
			TextTransparency = 1,
			TextSize = 12,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = 5,
		}) :: TextLabel

		local phaseRow = makeStatusObj("Frame", root, {
			Name = "PhaseRow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 12),
			Size = UDim2.new(0.84, 0, 0, 20),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 5,
		})
		makeStatusObj("UIListLayout", phaseRow, {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
		local phaseIcon = makeStatusObj("ImageLabel", phaseRow, {
			Name = "PhaseIcon",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			Image = Assets.ResolveAsset(stages[1].icon or ""),
			ImageColor3 = COLORS.white,
			ImageTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 5,
		}) :: ImageLabel
		local phaseText = makeStatusObj("TextLabel", phaseRow, {
			Name = "Phase",
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 20),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			Text = tostring(stages[1].label or "Loading"),
			TextColor3 = COLORS.white,
			TextTransparency = 1,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 5,
		}) :: TextLabel

		local progressGroup = makeStatusObj("Frame", root, {
			Name = "ProgressGroup",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.5, 38),
			Size = UDim2.new(0.76, 0, 0, 30),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 5,
		})
		makeStatusObj("UISizeConstraint", progressGroup, {
			MinSize = Vector2.new(210, 30),
			MaxSize = Vector2.new(360, 30),
		})
		local progressTrack = makeStatusObj("Frame", progressGroup, {
			Name = "ProgressTrack",
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(1, 0, 0, 3),
			BackgroundColor3 = COLORS.track,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 5,
		})
		makeStatusObj("UICorner", progressTrack, { CornerRadius = UDim.new(0, 2) })
		local progressFill = makeStatusObj("Frame", progressTrack, {
			Name = "ProgressFill",
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundColor3 = COLORS.white,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 6,
		})
		makeStatusObj("UICorner", progressFill, { CornerRadius = UDim.new(0, 2) })
		local stepCounter = makeStatusObj("TextLabel", progressGroup, {
			Name = "StepCounter",
			Position = UDim2.fromOffset(0, 12),
			Size = UDim2.new(0.5, 0, 0, 15),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			Text = string.format("STEP 01 / %02d", #stages),
			TextColor3 = COLORS.muted,
			TextTransparency = 1,
			TextSize = 9,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 5,
		}) :: TextLabel
		local percentLabel = makeStatusObj("TextLabel", progressGroup, {
			Name = "Percent",
			Position = UDim2.new(0.5, 0, 0, 12),
			Size = UDim2.new(0.5, 0, 0, 15),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			Text = "20%",
			TextColor3 = COLORS.white,
			TextTransparency = 1,
			TextSize = 9,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 5,
		}) :: TextLabel

		local controller: any = {
			stages = stages,
			stageKey = stages[1].key,
			stageIndex = 1,
			progress = 1 / #stages,
			targetName = tostring(config.Target or "Finding your game"),
			detail = tostring(config.Detail or "Getting things ready…"),
			Closed = false,
			Visible = false,
			Screen = screen,
		}

		local function updateProgress(animate: boolean)
			if controller.Closed then
				return
			end
			local fraction = math.clamp(controller.progress, 0, 1)
			percentLabel.Text = tostring(math.floor(fraction * 100 + 0.5)) .. "%"
			stepCounter.Text = string.format("STEP %02d / %02d", controller.stageIndex, #stages)
			local size = UDim2.new(fraction, 0, 1, 0)
			if animate and controller.Visible then
				tweenObj(progressFill, 0.3, { Size = size })
			else
				progressFill.Size = size
			end
		end

		function controller:SetDetail(value: string)
			if self.Closed then
				return
			end
			if type(value) == "string" and value ~= "" then
				self.detail = value
				detailText.Text = value
			end
		end

		function controller:SetStep(index: number, total: number?, label: string?)
			if self.Closed then
				return
			end
			local safeIndex = math.clamp(tonumber(index) or 1, 1, #self.stages)
			local stage = self.stages[safeIndex]
			self.stageIndex = safeIndex
			self.stageKey = stage.key
			self.progress = math.clamp(safeIndex / math.max(1, tonumber(total) or #self.stages), 0, 1)
			phaseText.Text = tostring(label or stage.label)
			phaseIcon.Image = Assets.ResolveAsset(stage.icon or "")
			if self.Visible then
				phaseIcon.ImageTransparency = 1
				tweenObj(phaseIcon, 0.2, { ImageTransparency = 0 })
			end
			updateProgress(true)
		end

		function controller:SetTarget(value: string)
			if self.Closed or type(value) ~= "string" or value == "" then
				return
			end
			self.targetName = value
			targetText.Text = value
			self:SetDetail("Getting things ready…")
		end

		function controller:Close(immediate: boolean?)
			if self.Closed then
				return
			end
			self.Closed = true
			if immediate or not screen.Parent then
				pcall(function()
					screen:Destroy()
				end)
				return
			end
			for _, object in ipairs(screen:GetDescendants()) do
				if object:IsA("TextLabel") then
					tweenObj(object, 0.18, { TextTransparency = 1 })
				elseif object:IsA("ImageLabel") then
					tweenObj(object, 0.18, { ImageTransparency = 1, BackgroundTransparency = 1 })
				elseif object:IsA("UIStroke") then
					tweenObj(object, 0.18, { Transparency = 1 })
				elseif object:IsA("Frame") then
					tweenObj(object, 0.18, { BackgroundTransparency = 1 })
				end
			end
			task.delay(0.23, function()
				pcall(function()
					screen:Destroy()
				end)
			end)
		end

		function controller:set(stageKey: string, detail: string?)
			if self.Closed then
				return
			end
			if self.stageKey == stageKey and detail == nil then
				return
			end
			for index, stage in ipairs(self.stages) do
				if stage.key == stageKey then
					self:SetStep(index, #self.stages, stage.label)
					if type(detail) == "string" and detail ~= "" then
						self:SetDetail(detail)
					end
					return
				end
			end
		end
		function controller:setTarget(value: string)
			self:SetTarget(value)
		end
		function controller:close(immediate: boolean?)
			self:Close(immediate)
		end

		updateProgress(false)

		task.spawn(function()
			if config.SkipSplash ~= true then
				tweenObj(splashImage, 0.65, { ImageTransparency = 0 })
				task.wait(0.9)
				if controller.Closed or not screen.Parent then
					return
				end
				tweenObj(splashImage, 0.48, { ImageTransparency = 1 })
				task.wait(0.52)
				if controller.Closed or not screen.Parent then
					return
				end
			end
			splashImage.Visible = false
			controller.Visible = true
			tweenObj(loadingBackdrop, 0.38, { BackgroundTransparency = 0.40 })
			local fadeObjects: { Instance } = {
				targetText,
				detailText,
				phaseIcon,
				phaseText,
				progressTrack,
				progressFill,
				stepCounter,
				percentLabel,
			}
			for _, object in ipairs(fadeObjects) do
				if object:IsA("ImageLabel") then
					tweenObj(object, 0.32, { ImageTransparency = 0 })
				elseif object:IsA("TextLabel") then
					tweenObj(object, 0.32, { TextTransparency = 0 })
				elseif object == progressTrack then
					tweenObj(object, 0.32, { BackgroundTransparency = 0 })
				elseif object == progressFill then
					tweenObj(object, 0.4, {
						Size = UDim2.new(math.clamp(controller.progress, 0, 1), 0, 1, 0),
						BackgroundTransparency = 0,
					})
				end
			end
		end)

		return controller
	end
end
