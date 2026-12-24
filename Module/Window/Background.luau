local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local Assets = require(script.Parent.Parent.Core.Assets)
local ResolveAsset = Assets.ResolveAsset
local Interface = require(script.Parent.Parent.Core.Interface)

local function CreateWindowBackground(options, frame, radius, folder)
	local source = options.BackgroundImage
	if source == nil then
		source = options.Background
	end
	local animated = options.bgAnimated == true
	local enabled = options.BackgroundImageEnabled
	if enabled == nil then
		enabled = animated or (source ~= false and source ~= nil)
	end
	if type(source) == "boolean" then
		source = nil
	end
	local image = Interface.New("ImageLabel", {
		Name = "WindowBgImage",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Crop,
		Image = "",
		Visible = false,
		ZIndex = 0,
		ImageTransparency = math.clamp(tonumber(options.BackgroundImageTransparency) or 0.15, 0, 1),
		UICorner = { CornerRadius = radius },
		Parent = frame,
	})
	local overlay = Interface.New("Frame", {
		Name = "DarkOverlay",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = math.clamp(tonumber(options.OverlayTransparency) or 0.45, 0, 1),
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 1,
		UICorner = { CornerRadius = radius },
		Parent = frame,
	})
	local controller = { Image = image, Overlay = overlay }
	local tween, disposed
	local revision = 0
	local function refresh()
		if disposed then
			return
		end
		image.Visible = enabled and (animated or image.Image ~= "")
		overlay.Visible = image.Visible
		if tween then
			if enabled and frame.Visible then
				tween:Play()
			else
				tween:Pause()
			end
		end
	end
	local function animate()
		if tween then
			tween:Cancel()
			tween = nil
		end
		image.BackgroundTransparency = if animated then 0 else 1
		image.BackgroundColor3 = Color3.fromRGB(18, 19, 24)
		image.ImageColor3 = Color3.new(1, 1, 1)
		if animated then
			tween = Services.TweenService:Create(
				image,
				TweenInfo.new(6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{
					BackgroundColor3 = Color3.fromRGB(48, 52, 64),
					ImageColor3 = Color3.fromRGB(185, 195, 220),
				}
			)
		end
		refresh()
	end
	local function loadImage(value)
		revision += 1
		local requestId = revision
		image.Image = ""
		if value == nil or value == "" then
			refresh()
			return
		end
		task.spawn(function()
			local uri = ResolveAsset(value, folder)
			-- Asset resolution may finish after the user changes the image.
			if disposed or requestId ~= revision then
				return
			end
			image.Image = uri
			refresh()
		end)
	end
	function controller:SetAnimated(value)
		if disposed then
			return
		end
		animated = value == true
		if animated then
			enabled = true
		end
		animate()
	end
	function controller:SetImage(value)
		if disposed then
			return
		end
		if type(value) == "boolean" then
			enabled = value
			refresh()
		else
			enabled = value ~= nil and value ~= ""
			animated = false
			animate()
			loadImage(value)
		end
	end
	local visibility = frame:GetPropertyChangedSignal("Visible"):Connect(refresh)
	function controller:Destroy()
		if disposed then
			return
		end
		disposed = true
		visibility:Disconnect()
		if tween then
			tween:Cancel()
		end
	end
	image.Destroying:Once(function()
		controller:Destroy()
	end)
	loadImage(source)
	animate()
	return controller
end

local function CreateLogoAnimation(frame, getIcon, initial)
	local controller = {}
	local tween, icon, disposed
	local function refresh()
		if not tween then
			return
		end
		if frame.Visible then
			tween:Play()
		else
			tween:Pause()
		end
	end
	function controller:Set(enabled)
		if disposed then
			return
		end
		if tween then
			tween:Cancel()
			tween = nil
			icon.Rotation = 0
		end
		if enabled then
			icon = getIcon()
			tween = Services.TweenService:Create(
				icon,
				TweenInfo.new(12, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
				{ Rotation = 360 }
			)
			refresh()
		end
	end
	local visibility = frame:GetPropertyChangedSignal("Visible"):Connect(refresh)
	function controller:Destroy()
		if disposed then
			return
		end
		self:Set(false)
		visibility:Disconnect()
		disposed = true
	end
	frame.Destroying:Once(function()
		controller:Destroy()
	end)
	controller:Set(initial)
	return controller
end

return {
	CreateWindowBackground = CreateWindowBackground,
	CreateLogoAnimation = CreateLogoAnimation,
}
