local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services

local Animations = {
	TweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Exponential),
	Exclusions = setmetatable({}, { __mode = "k" }),
	Expectations = {
		In = setmetatable({}, { __mode = "k" }),
		Out = setmetatable({}, { __mode = "k" }),
	},
}

local function GetTransparencyProperties(object: Instance)
	if Animations.Exclusions[object] then
		return nil
	end
	if object:IsA("TextButton") or object:IsA("TextLabel") or object:IsA("TextBox") then
		return { "TextTransparency" }
	elseif object:IsA("CanvasGroup") then
		return { "GroupTransparency" }
	elseif object:IsA("Frame") then
		return { "BackgroundTransparency" }
	elseif object:IsA("ScrollingFrame") then
		return { "ScrollBarImageTransparency" }
	elseif object:IsA("ImageLabel") or object:IsA("ImageButton") then
		return { "ImageTransparency", "BackgroundTransparency" }
	elseif object:IsA("UIStroke") then
		return { "Transparency" }
	end
	return nil
end

local function BuildFadeProps(properties, direction, object)
	if Animations.Expectations[direction][object] then
		return Animations.Expectations[direction][object]
	end
	local result = {}
	for _, p in ipairs(properties) do
		result[p] = if direction == "In" then 0 else 1
	end
	return result
end

function Animations.SetFadeExpectation(
	direction: "In" | "Out",
	object: Instance,
	properties: { [string]: any }
)
	Animations.Expectations[direction][object] = properties
end

local FadeTweenCache: { [number]: TweenInfo } = {}
local function GetFadeTweenInfo(duration: number?): TweenInfo
	if not duration then
		return Animations.TweenInfo
	end
	local cached = FadeTweenCache[duration]
	if not cached then
		cached = TweenInfo.new(duration, Enum.EasingStyle.Exponential)
		FadeTweenCache[duration] = cached
	end
	return cached
end

local function NeedsFadeTween(element: Instance, goal: { [string]: any }): boolean
	for k, target in pairs(goal) do
		if (element :: any)[k] ~= target then
			return true
		end
	end
	return false
end

function Animations.FadeOut(object: Instance, duration: number?)
	local tweenInfo = GetFadeTweenInfo(duration)
	local tweenService = Services.TweenService
	local properties = GetTransparencyProperties(object)
	if properties then
		local goal = BuildFadeProps(properties, "Out", object)
		if NeedsFadeTween(object, goal) then
			tweenService:Create(object, tweenInfo, goal):Play()
		end
	end
	if object:IsA("CanvasGroup") then
		-- GroupTransparency leaves direct UIStroke children unchanged.
		for _, child in ipairs(object:GetChildren()) do
			if child:IsA("UIStroke") and not Animations.Exclusions[child] then
				if not Animations.Expectations.In[child] then
					Animations.Expectations.In[child] = { Transparency = child.Transparency }
				end
				local goal = BuildFadeProps({ "Transparency" }, "Out", child)
				if NeedsFadeTween(child, goal) then
					tweenService:Create(child, tweenInfo, goal):Play()
				end
			end
		end
		return
	end
	for _, child in ipairs(object:GetDescendants()) do
		local childProperties = GetTransparencyProperties(child)
		if childProperties then
			local goal = BuildFadeProps(childProperties, "Out", child)
			if NeedsFadeTween(child, goal) then
				tweenService:Create(child, tweenInfo, goal):Play()
			end
		end
	end
end

function Animations.FadeIn(object: Instance, duration: number?)
	local tweenInfo = GetFadeTweenInfo(duration)
	local tweenService = Services.TweenService
	local properties = GetTransparencyProperties(object)
	if properties then
		local goal = BuildFadeProps(properties, "In", object)
		if NeedsFadeTween(object, goal) then
			tweenService:Create(object, tweenInfo, goal):Play()
		end
	end
	if object:IsA("CanvasGroup") then
		for _, child in ipairs(object:GetChildren()) do
			if child:IsA("UIStroke") and not Animations.Exclusions[child] then
				if not Animations.Expectations.In[child] and child.Transparency < 1 then
					Animations.Expectations.In[child] = { Transparency = child.Transparency }
				end
				local goal = BuildFadeProps({ "Transparency" }, "In", child)
				if NeedsFadeTween(child, goal) then
					tweenService:Create(child, tweenInfo, goal):Play()
				end
			end
		end
		return
	end
	for _, child in ipairs(object:GetDescendants()) do
		local childProperties = GetTransparencyProperties(child)
		if childProperties then
			local goal = BuildFadeProps(childProperties, "In", child)
			if NeedsFadeTween(child, goal) then
				tweenService:Create(child, tweenInfo, goal):Play()
			end
		end
	end
end

return Animations
