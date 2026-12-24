local Host = require(script.Parent.Host)
local getCustomAsset = Host.getCustomAsset
local Storage = require(script.Parent.Storage)
local SafeIsFile = Storage.SafeIsFile

local function SafeFontFromId(id: number, fallbackEnum: Enum.Font): Font
	local ok, font = pcall(Font.fromId, id)
	if ok and font then
		return font
	end
	local fallbackLoaded, fallbackFont = pcall(Font.fromEnum, fallbackEnum)
	if fallbackLoaded and fallbackFont then
		return fallbackFont
	end
	return Font.new("rbxasset://fonts/families/GothamSSm.json")
end

local Fonts = {
	Inter = SafeFontFromId(12187365364, Enum.Font.GothamMedium),
	Mono = SafeFontFromId(16658246179, Enum.Font.Code),
}
local DefaultLogo = "rbxassetid://91685317120520"

local Icons = {}
local glyphs = {
	x = "×",
	minus = "−",
	plus = "+",
	check = "✓",
	move = "✥",
	loader = "◔",
	copy = "▣",
	lock = "▣",
	search = "⚲",
	clock = "◷",
	info = "ⓘ",
	activity = "∿",
	cpu = "▤",
	globe = "◎",
	["chevron-left"] = "‹",
	["chevron-right"] = "›",
	["chevron-down"] = "⌄",
	["chevron-up"] = "⌃",
	["arrow-up"] = "↑",
	["arrow-down"] = "↓",
	["arrow-right"] = "→",
	["arrow-left"] = "←",
	["circle-check"] = "✓",
	["circle-x"] = "⊗",
	["circle-alert"] = "!",
	["triangle-alert"] = "⚠",
	["mouse-pointer-click"] = "↗",
	["app-window"] = "▤",
	["message-circle"] = "…",
	["message-square"] = "…",
	ban = "⊘",
	gauge = "◴",
	gift = "✧",
	megaphone = "◁",
	settings = "⚙",
	home = "⌂",
	star = "★",
	heart = "♥",
	user = "♙",
	users = "♟",
	trash = "×",
	terminal = ">_",
	code = "<>",
	folder = "▱",
	refresh = "↻",
	["refresh-cw"] = "↻",
	zap = "ϟ",
	list = "☰",
	menu = "☰",
	eye = "◉",
	bell = "♢",
	send = "➤",
	file = "▯",
	palette = "◐",
	keyboard = "⌨",
	save = "▣",
	download = "↓",
	upload = "↑",
	play = "▶",
	pause = "Ⅱ",
	square = "□",
	shield = "◇",
	["sliders-horizontal"] = "☷",
	layout = "▤",
}
local registered = {}

local function IsAssetUri(value: string): boolean
	return value:match("^rbxassetid://%d+$") ~= nil
		or value:match("^rbxasset://%S+$") ~= nil
		or value:match("^rbxgameasset://%S+$") ~= nil
		or value:match("^rbxthumb://%S+$") ~= nil
end

function Icons.Register(name: string, asset: string | number)
	assert(type(name) == "string" and name ~= "", "Expected an icon name")
	local uri = tostring(asset)
	if uri:match("^%d+$") then
		uri = "rbxassetid://" .. uri
	end
	assert(IsAssetUri(uri), "Expected a Roblox asset")
	registered[name:lower()] = uri
end

function Icons.GetAssetId(icon: string): string?
	return registered[tostring(icon):lower()]
end

local IconMappings = {
	Glyph = {
		ClassNames = { Label = "TextLabel", Button = "TextButton" },
		Properties = { IconColor3 = "TextColor3", IconTransparency = "TextTransparency" },
	},
	Image = {
		ClassNames = { Label = "ImageLabel", Button = "ImageButton" },
		Properties = { IconColor3 = "ImageColor3", IconTransparency = "ImageTransparency" },
	},
}
local ClassKinds = {}
for Kind, Mapping in pairs(IconMappings) do
	for _, ClassName in pairs(Mapping.ClassNames) do
		ClassKinds[ClassName] = Kind
	end
end
IconMappings.ClassKinds = ClassKinds
Icons.IconMappings = IconMappings

local function NormalizeIcon(icon: (string | number)?): string
	if typeof(icon) == "number" then
		return "rbxassetid://" .. tostring(math.floor(icon))
	end
	if typeof(icon) == "string" then
		if icon:match("^%d+$") then
			return "rbxassetid://" .. icon
		end
		if icon:find("://", 1, true) and not IsAssetUri(icon) then
			return ""
		end
		return icon
	end
	return ""
end

local function ResolveAsset(asset: (string | number)?): string
	local value = NormalizeIcon(asset)
	if IsAssetUri(value) then
		return value
	end
	if value ~= "" and getCustomAsset and SafeIsFile(value) then
		local ok, uri = pcall(getCustomAsset, value)
		if ok and type(uri) == "string" and IsAssetUri(uri) then
			return uri
		end
	end
	return ""
end

function Icons.GetIconData(icon: string)
	local value = NormalizeIcon(icon)
	if value == "" or IsAssetUri(value) or Icons.GetAssetId(value) then
		return "Image", IconMappings.Image
	end
	return "Glyph", IconMappings.Glyph
end

function Icons.GetClassName(Icon: string, Button: boolean?): string
	local _, mapping = Icons.GetIconData(Icon)
	return mapping.ClassNames[if Button then "Button" else "Label"]
end

function Icons.CanDisplay(Object: Instance, Icon: string): boolean
	return ClassKinds[Object.ClassName] == Icons.GetIconData(Icon)
end

function Icons.GetProperty(Object: Instance, Property: string): any
	local kind = ClassKinds[Object.ClassName]
	local prop = IconMappings[kind].Properties[Property] or Property
	return (Object :: any)[prop]
end

function Icons.ResolveProperties(ClassName: string, Properties: { [string]: any }): { [string]: any }
	local mapping = IconMappings[ClassKinds[ClassName]].Properties
	local resolved = {}
	for k, v in pairs(Properties) do
		resolved[mapping[k] or k] = v
	end
	return resolved
end

function Icons.SetProperties(Object: Instance, Properties: { [string]: any })
	for k, v in pairs(Icons.ResolveProperties(Object.ClassName, Properties)) do
		(Object :: any)[k] = v
	end
end

function Icons.SetIcon(object: Instance, icon: string)
	local value = NormalizeIcon(icon)
	if ClassKinds[object.ClassName] == "Glyph" then
		local label = object :: TextLabel
		label.TextScaled = true
		label.RichText = false
		label.Text = glyphs[value:lower()] or (if utf8.len(value) == 1 then value else "•")
	else
		local image = object :: ImageLabel
		image.Image = Icons.GetAssetId(value) or (if IsAssetUri(value) then value else "")
		image.ImageRectOffset = Vector2.zero
		image.ImageRectSize = Vector2.zero
	end
end

return {
	Fonts = Fonts,
	DefaultLogo = DefaultLogo,
	Icons = Icons,
	ResolveAsset = ResolveAsset,
	NormalizeIcon = NormalizeIcon,
}
