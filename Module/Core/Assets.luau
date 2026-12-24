local Host = require(script.Parent.Host)
local getCustomAsset = Host.getCustomAsset
local SafeHttpGet = Host.SafeHttpGet
local Storage = require(script.Parent.Storage)
local HasFS = Storage.HasFS
local SafeIsFile = Storage.SafeIsFile
local SafeReadFile = Storage.SafeReadFile
local SafeWriteFile = Storage.SafeWriteFile
local EnsureFolder = Storage.EnsureFolder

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

function Icons.Register(name: string, asset: string | number)
	assert(type(name) == "string" and name ~= "", "Expected an icon name")
	local uri = tostring(asset)
	if uri:match("^%d+$") then
		uri = "rbxassetid://" .. uri
	end
	assert(uri:match("^rbxasset") or uri:match("^rbxthumb"), "Expected a Roblox asset")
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

local function IsAssetUri(asset: any): boolean
	if typeof(asset) == "string" then
		return asset:match("^rbxasset") ~= nil
			or asset:match("^rbxthumb") ~= nil
			or asset:match("^https?://") ~= nil
	end
	return false
end

local ResolvedAssetCache: { [string]: string } = {}
local function ResolveAsset(asset: (string | number)?, cacheFolder: string?): string
	if asset == nil or asset == "" then
		return ""
	end
	if typeof(asset) == "number" then
		return "rbxassetid://" .. tostring(math.floor(asset))
	end
	local source = tostring(asset)
	if source == "" then
		return ""
	end
	if ResolvedAssetCache[source] then
		return ResolvedAssetCache[source]
	end
	if source:match("^%d+$") then
		return "rbxassetid://" .. source
	end
	if source:match("^rbxasset") or source:match("^rbxthumb") then
		return source
	end
	if source:match("^https?://") then
		if HasFS and getCustomAsset then
			local cleanUrl = source:match("^([^?#]+)") or source
			local rawName = (cleanUrl:match("([^/]+)$") or "asset.png"):gsub("[^%w_%.]", "")
			local extension = rawName:match("(%.%w+)$") or ".png"
			local hash = 0
			for i = 1, #source do
				hash = (hash * 31 + string.byte(source, i)) % 1000000007
			end
			local directory = (cacheFolder or "StealthxUI") .. "/Assets"
			local localPath = directory .. "/a_" .. tostring(hash) .. extension
			EnsureFolder(directory)

			local function isValidFile(path: string): boolean
				if not SafeIsFile(path) then
					return false
				end
				local readSuccess, data = SafeReadFile(path)
				if not readSuccess or type(data) ~= "string" or #data < 64 then
					return false
				end
				local head = data:sub(1, 25):lower()
				return not head:find("404") and not head:find("<html") and not head:find("<!doctype")
			end

			if not isValidFile(localPath) then
				local okFetch, body = SafeHttpGet(source)
				if okFetch and type(body) == "string" and #body >= 64 then
					local head = body:sub(1, 25):lower()
					if not head:find("404") and not head:find("<html") and not head:find("<!doctype") then
						SafeWriteFile(localPath, body)
					end
				end
			end

			if isValidFile(localPath) then
				local resolved, uri = pcall(getCustomAsset, localPath)
				if resolved and type(uri) == "string" and uri ~= "" then
					ResolvedAssetCache[source] = uri
					return uri
				end
			end
		end
		return source
	end
	if HasFS and getCustomAsset then
		local checked, exists = pcall(isfile, source)
		if checked and exists then
			local resolved, uri = pcall(getCustomAsset, source)
			if resolved and type(uri) == "string" and uri ~= "" then
				ResolvedAssetCache[source] = uri
				return uri
			end
		end
	end
	return source
end

local function NormalizeIcon(icon: (string | number)?): string
	if typeof(icon) == "number" then
		return "rbxassetid://" .. tostring(math.floor(icon))
	end
	if typeof(icon) == "string" then
		if icon:match("^%d+$") then
			return "rbxassetid://" .. icon
		end
		return icon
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
