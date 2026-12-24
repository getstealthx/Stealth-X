-- StealthxUI | Generated from Module/ by build.py.
--[[
MIT License

Copyright (c) 2026 getstealthx

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]
local modules = {}

-- Module/Core/Signal.luau
modules["Core/Signal"] = (function()
	local Signal = {}
	Signal.__index = Signal

	function Signal.new()
		return setmetatable({ Connections = {} }, Signal)
	end

	function Signal:Connect(callback)
		local connection = { Connected = true, Enabled = true, Callback = callback }
		local connections = self.Connections
		function connection:Disconnect()
			if not self.Connected then
				return
			end
			self.Connected = false
			local index = table.find(connections, self)
			if index then
				table.remove(connections, index)
			end
		end
		function connection:Enable()
			self.Enabled = true
		end
		function connection:Disable()
			self.Enabled = false
		end
		table.insert(self.Connections, connection)
		return connection
	end

	function Signal:Once(callback)
		local connection
		connection = self:Connect(function(...)
			connection:Disconnect()
			callback(...)
		end)
		return connection
	end

	function Signal:Fire(...)
		for _, connection in ipairs(table.clone(self.Connections)) do
			if connection.Connected and connection.Enabled then
				task.spawn(connection.Callback, ...)
			end
		end
	end

	return Signal
end)()

-- Module/Core/Host.luau
modules["Core/Host"] = (function()
	-- Optional host functions are absent in a standard LocalScript.
	local protectGui = (type(syn) == "table" and typeof(syn.protect_gui) == "function" and syn.protect_gui)
		or (typeof(protect_gui) == "function" and protect_gui)
		or nil

	local httpRequest = (typeof(request) == "function" and request)
		or (typeof(http_request) == "function" and http_request)
		or (type(syn) == "table" and typeof(syn.request) == "function" and syn.request)
		or (type(http) == "table" and typeof(http.request) == "function" and http.request)
		or (type(fluxus) == "table" and typeof(fluxus.request) == "function" and fluxus.request)
		or nil

	local copyToClipboard = (typeof(setclipboard) == "function" and setclipboard)
		or (typeof(toclipboard) == "function" and toclipboard)
		or (typeof(set_clipboard) == "function" and set_clipboard)
		or (typeof(writeclipboard) == "function" and writeclipboard)
		or (type(Clipboard) == "table" and typeof(Clipboard.set) == "function" and Clipboard.set)
		or nil

	local getCustomAsset = (typeof(getcustomasset) == "function" and getcustomasset)
		or (typeof(getsynasset) == "function" and getsynasset)
		or nil

	local function IdentifyExecutorName(): string
		local getName = (typeof(identifyexecutor) == "function" and identifyexecutor)
			or (typeof(getexecutorname) == "function" and getexecutorname)
		if getName then
			local ok, name = pcall(getName)
			if ok and name and tostring(name) ~= "" then
				return tostring(name)
			end
		end
		return "Roblox"
	end

	local function SafeHttpGet(url: string): (boolean, string?)
		if type(url) ~= "string" or not url:match("^https?://%S+$") then
			return false, nil
		end
		if httpRequest then
			local success, response = pcall(httpRequest, { Url = url, Method = "GET" })
			if success and type(response) == "table" and type(response.Body) == "string" then
				local status = tonumber(response.StatusCode)
				if response.Success or (status and status >= 200 and status < 300) then
					return true, response.Body
				end
			end
		end
		local success, body = pcall(function()
			return game:HttpGet(url)
		end)
		if success and type(body) == "string" then
			return true, body
		end
		return false, nil
	end

	return {
		protectGui = protectGui,
		copyToClipboard = copyToClipboard,
		getCustomAsset = getCustomAsset,
		IdentifyExecutorName = IdentifyExecutorName,
		SafeHttpGet = SafeHttpGet,
	}
end)()

-- Module/Core/Runtime.luau
modules["Core/Runtime"] = (function()
	local Services = {
		Players = game:GetService("Players"),
		TweenService = game:GetService("TweenService"),
		UserInputService = game:GetService("UserInputService"),
		Workspace = game:GetService("Workspace"),
		GuiService = game:GetService("GuiService"),
		RunService = game:GetService("RunService"),
		TextService = game:GetService("TextService"),
		HttpService = game:GetService("HttpService"),
	}
	local LocalPlayer = assert(Services.Players.LocalPlayer, "Run StealthxUI in a LocalScript")
	local function IsMobileDevice(): boolean
		local input = Services.UserInputService
		if not input then
			return false
		end
		return input.TouchEnabled and not input.KeyboardEnabled and not input.MouseEnabled
	end

	local function GetViewportSize(): Vector2
		local camera = Services.Workspace.CurrentCamera
		if camera and camera.ViewportSize and camera.ViewportSize.X > 0 and camera.ViewportSize.Y > 0 then
			return camera.ViewportSize
		end
		return Vector2.new(1280, 720)
	end

	local DefaultTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Exponential)

	local Radius = {
		Window = UDim.new(0, 16),
		Modal = UDim.new(0, 16),
		Panel = UDim.new(0, 14),
		Control = UDim.new(0, 10),
		Tab = UDim.new(0, 10),
		Pill = UDim.new(1, 0),
	}

	local function TrackConnection(connection: RBXScriptConnection, connections: { RBXScriptConnection })
		table.insert(connections, connection)
		return connection
	end

	local function ClearConnections(connections: { RBXScriptConnection })
		for _, connection in ipairs(connections) do
			if connection and connection.Connected then
				pcall(connection.Disconnect, connection)
			end
		end
		table.clear(connections)
	end

	-- Rebind only after a hierarchy change. No ancestor scan in RenderStepped.
	local function watchVisibility(target, changed)
		local links, ancestors = {}, {}
		local disposed, last = false, nil
		local function evaluate()
			if disposed then
				return
			end
			local visible = target.Parent ~= nil
			for _, node in ipairs(ancestors) do
				if node:IsA("GuiObject") then
					if not node.Visible then
						visible = false
						break
					end
				elseif not node.Enabled then
					visible = false
					break
				end
			end
			if last ~= visible then
				last = visible
				changed(visible)
			end
		end
		local function bind()
			if disposed then
				return
			end
			ClearConnections(links)
			table.clear(ancestors)
			local node = target
			while node do
				local prop = if node:IsA("GuiObject")
					then "Visible"
					elseif node:IsA("LayerCollector") then "Enabled"
					else nil
				if prop then
					table.insert(ancestors, node)
					table.insert(links, node:GetPropertyChangedSignal(prop):Connect(evaluate))
				end
				node = node.Parent
			end
			evaluate()
		end
		local ancestry = target.AncestryChanged:Connect(bind)
		target.Destroying:Once(function()
			disposed = true
			ancestry:Disconnect()
			ClearConnections(links)
			table.clear(ancestors)
			changed(false)
		end)
		bind()
	end

	return {
		Services = Services,
		LocalPlayer = LocalPlayer,
		IsMobileDevice = IsMobileDevice,
		GetViewportSize = GetViewportSize,
		DefaultTweenInfo = DefaultTweenInfo,
		Radius = Radius,
		TrackConnection = TrackConnection,
		ClearConnections = ClearConnections,
		watchVisibility = watchVisibility,
	}
end)()

-- Module/Core/Storage.luau
modules["Core/Storage"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services

	local HasFS = (
		typeof(isfile) == "function"
		and typeof(isfolder) == "function"
		and typeof(makefolder) == "function"
		and typeof(readfile) == "function"
		and typeof(writefile) == "function"
	)

	local function SafeIsFolder(path: string): boolean
		if not HasFS then
			return false
		end
		local ok, result = pcall(isfolder, path)
		return ok and result == true
	end

	local function SafeIsFile(path: string): boolean
		if not HasFS then
			return false
		end
		local ok, result = pcall(isfile, path)
		return ok and result == true
	end

	local function SafeReadFile(path: string): (boolean, string?)
		if not HasFS then
			return false, nil
		end
		local ok, result = pcall(readfile, path)
		if ok and type(result) == "string" then
			return true, result
		end
		return false, nil
	end

	local function SafeWriteFile(path: string, data: string): (boolean, any)
		if not HasFS then
			return false, "FS unavailable"
		end
		return pcall(writefile, path, data)
	end

	local function SafeDelFile(path: string): boolean
		if not HasFS or typeof(delfile) ~= "function" then
			return false
		end
		local ok = pcall(delfile, path)
		return ok
	end

	local function SafeListFiles(path: string): { string }
		if not HasFS or typeof(listfiles) ~= "function" then
			return {}
		end
		local ok, files = pcall(listfiles, path)
		if ok and type(files) == "table" then
			return files
		end
		return {}
	end

	local function EnsureFolder(path: string)
		if not HasFS then
			return
		end
		local built = ""
		for part in path:gmatch("[^/\\]+") do
			built = if built == "" then part else (built .. "/" .. part)
			if not SafeIsFolder(built) then
				pcall(makefolder, built)
			end
		end
	end

	local function CreateConfigStore(folderName: string?, fileName: string?)
		local Store = {
			State = {},
			Folder = folderName,
			FilePath = if folderName then (folderName .. "/" .. (fileName or "Config.json")) else nil,
			CanPersist = folderName ~= nil and HasFS,
		}

		if Store.CanPersist and Store.FilePath and Store.Folder then
			pcall(function()
				EnsureFolder(Store.Folder)
				if SafeIsFile(Store.FilePath) then
					local readSuccess, raw = SafeReadFile(Store.FilePath)
					if readSuccess and raw then
						local decoded = Services.HttpService:JSONDecode(raw)
						if type(decoded) == "table" then
							Store.State = decoded
						end
					end
				else
					SafeWriteFile(Store.FilePath, "{}")
				end
			end)
		end

		function Store:Get(key: string, default: any)
			local value = self.State[key]
			if value == nil then
				return default
			end
			return value
		end

		function Store:Set(key: string, value: any)
			self.State[key] = value
			if self.CanPersist and self.FilePath then
				pcall(function()
					writefile(self.FilePath, Services.HttpService:JSONEncode(self.State))
				end)
			end
			return true
		end

		return Store
	end

	return {
		HasFS = HasFS,
		SafeIsFile = SafeIsFile,
		SafeReadFile = SafeReadFile,
		SafeWriteFile = SafeWriteFile,
		SafeDelFile = SafeDelFile,
		SafeListFiles = SafeListFiles,
		EnsureFolder = EnsureFolder,
		CreateConfigStore = CreateConfigStore,
	}
end)()

-- Module/Core/Assets.luau
modules["Core/Assets"] = (function()
	local Host = modules["Core/Host"]
	local getCustomAsset = Host.getCustomAsset
	local SafeHttpGet = Host.SafeHttpGet
	local Storage = modules["Core/Storage"]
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
end)()

-- Module/Core/Interface.luau
modules["Core/Interface"] = (function()
	local Host = modules["Core/Host"]
	local protectGui = Host.protectGui
	local Runtime = modules["Core/Runtime"]
	local LocalPlayer = Runtime.LocalPlayer
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Icons = Assets.Icons

	local Interface = {}
	local DefaultProperties = {
		Frame = { BorderSizePixel = 0 },
		ScrollingFrame = { BorderSizePixel = 0, ScrollBarThickness = 0, ScrollBarImageTransparency = 1 },
		ImageLabel = { BackgroundTransparency = 1, BorderSizePixel = 0 },
		ImageButton = { BackgroundTransparency = 1, BorderSizePixel = 0 },
		TextLabel = {
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			FontFace = Fonts.Inter,
			RichText = true,
			TextColor3 = Color3.new(1, 1, 1),
		},
		TextButton = {
			AutoButtonColor = false,
			BorderSizePixel = 0,
			FontFace = Fonts.Inter,
			RichText = true,
			TextColor3 = Color3.new(1, 1, 1),
		},
		TextBox = {
			BorderSizePixel = 0,
			FontFace = Fonts.Inter,
			ClipsDescendants = true,
			RichText = false,
			TextColor3 = Color3.new(1, 1, 1),
		},
		UIListLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
	}

	function Interface.New(ClassName: string, Properties: { [any]: any }?)
		local Object = Instance.new(ClassName)
		local defaults = DefaultProperties[ClassName]
		if defaults then
			for Key, Value in pairs(defaults) do
				if Properties == nil or Properties[Key] == nil then
					(Object :: any)[Key] = Value
				end
			end
		end

		local targetParent = nil
		if Properties then
			for Key, Value in pairs(Properties) do
				if Key == "Parent" then
					targetParent = Value
				elseif type(Value) == "table" then
					local child = Interface.New(Key, Value)
					child.Parent = Object
				elseif type(Key) ~= "string" and typeof(Value) == "Instance" then
					local child = Value:Clone()
					child.Parent = Object
				else
					(Object :: any)[Key] = Value
				end
			end
		end

		if targetParent ~= nil then
			Object.Parent = targetParent
		end
		return Object
	end

	local function CreateIcon(Icon: string, Button: boolean, Properties: { [string]: any }?)
		local ClassName = Icons.GetClassName(Icon, Button)
		local Resolved = { Name = "Icon", BackgroundTransparency = 1 }
		for Key, Value in pairs(Icons.ResolveProperties(ClassName, Properties or {})) do
			Resolved[Key] = Value
		end
		local Object = Interface.New(ClassName, Resolved)
		Icons.SetIcon(Object, Icon)
		return Object
	end

	function Interface.NewIcon(Icon: string, Properties: { [string]: any }?)
		return CreateIcon(Icon, false, Properties)
	end

	function Interface.NewIconButton(Icon: string, Properties: { [string]: any }?)
		return CreateIcon(Icon, true, Properties)
	end

	local CarriedIconProperties = {
		"Name",
		"AnchorPoint",
		"Position",
		"Size",
		"SizeConstraint",
		"AutomaticSize",
		"LayoutOrder",
		"ZIndex",
		"Rotation",
		"Visible",
		"Active",
		"BackgroundColor3",
		"BackgroundTransparency",
	}

	function Interface.SetIcon(Object: Instance, Icon: string)
		if Icons.CanDisplay(Object, Icon) then
			Icons.SetIcon(Object, Icon)
			return Object
		end

		local Properties = {
			IconColor3 = Icons.GetProperty(Object, "IconColor3"),
			IconTransparency = Icons.GetProperty(Object, "IconTransparency"),
		}
		for _, Prop in ipairs(CarriedIconProperties) do
			Properties[Prop] = (Object :: any)[Prop]
		end

		local Replacement = CreateIcon(Icon, Object:IsA("GuiButton"), Properties)
		for _, Child in ipairs(Object:GetChildren()) do
			Child.Parent = Replacement
		end
		Replacement.Parent = Object.Parent
		Object:Destroy()
		return Replacement
	end

	function Interface.ProtectGui(gui: Instance)
		if protectGui and gui then
			pcall(protectGui, gui)
		end
	end

	function Interface.GetScreenParent(): Instance
		return LocalPlayer:WaitForChild("PlayerGui")
	end

	return Interface
end)()

-- Module/Core/Utilities.luau
modules["Core/Utilities"] = (function()
	local function CreateLookupTable(value: any)
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for k, v in pairs(value) do
			if type(k) == "number" then
				copy[v] = true
			else
				copy[k] = v
			end
		end
		return copy
	end

	local function CloneDictionary(source: { [any]: any })
		local copy = {}
		for k, v in pairs(source) do
			copy[k] = v
		end
		return copy
	end

	local function FormatKeyName(key: EnumItem?): string
		if not key then
			return "None"
		end
		if key == Enum.UserInputType.MouseButton2 then
			return "MB2"
		end
		if key == Enum.UserInputType.MouseButton3 then
			return "MB3"
		end
		local name = key.Name
		local short = {
			RightControl = "RCtrl",
			LeftControl = "LCtrl",
			RightShift = "RShift",
			LeftShift = "LShift",
			RightAlt = "RAlt",
			LeftAlt = "LAlt",
			CapsLock = "Caps",
			Return = "Enter",
			Backspace = "Back",
		}
		return short[name] or name
	end

	local function ResolveKeyEnum(name: any): EnumItem?
		if typeof(name) == "EnumItem" then
			return name
		end
		if type(name) ~= "string" or name == "" or name == "None" then
			return nil
		end
		if name == "MouseButton2" or name == "MB2" then
			return Enum.UserInputType.MouseButton2
		end
		if name == "MouseButton3" or name == "MB3" then
			return Enum.UserInputType.MouseButton3
		end
		local ok, item = pcall(function()
			return (Enum.KeyCode :: any)[name]
		end)
		return if ok then item else nil
	end

	return {
		CreateLookupTable = CreateLookupTable,
		CloneDictionary = CloneDictionary,
		FormatKeyName = FormatKeyName,
		ResolveKeyEnum = ResolveKeyEnum,
	}
end)()

-- Module/Core/Highlighter.luau
modules["Core/Highlighter"] = (function()
	local Utilities = modules["Core/Utilities"]
	local CreateLookupTable = Utilities.CreateLookupTable

	local Highlighter = {
		Colors = {
			Keyword = "#f86d7c",
			String = "#adf195",
			Number = "#ffc600",
			Nil = "#ffc600",
			Boolean = "#ffc600",
			Text = "#ffffff",
			LocalMethod = "#fdfbac",
			LocalProperty = "#61a1f1",
			BuiltIn = "#84d6f7",
			Comment = "#666666",
		},
	}

	local LuaSet = CreateLookupTable({
		"and",
		"break",
		"or",
		"else",
		"elseif",
		"if",
		"then",
		"until",
		"repeat",
		"while",
		"do",
		"for",
		"in",
		"end",
		"local",
		"return",
		"function",
		"export",
		"not",
	})
	local RobloxSet = CreateLookupTable({
		"game",
		"workspace",
		"script",
		"math",
		"string",
		"table",
		"task",
		"wait",
		"select",
		"next",
		"Enum",
		"error",
		"warn",
		"tick",
		"assert",
		"shared",
		"require",
		"tonumber",
		"tostring",
		"type",
		"typeof",
		"unpack",
		"print",
		"Instance",
		"CFrame",
		"Vector3",
		"Vector2",
		"Color3",
		"UDim",
		"UDim2",
		"TweenInfo",
		"utf8",
		"pcall",
		"xpcall",
		"_G",
		"setmetatable",
		"getmetatable",
		"os",
		"pairs",
		"ipairs",
	})

	local function GetHighlightColor(tokens, index)
		local token = tokens[index]
		if tonumber(token) then
			return Highlighter.Colors.Number
		elseif token == "nil" then
			return Highlighter.Colors.Nil
		elseif token:sub(1, 2) == "--" then
			return Highlighter.Colors.Comment
		elseif LuaSet[token] then
			return Highlighter.Colors.Keyword
		elseif RobloxSet[token] then
			return Highlighter.Colors.BuiltIn
		elseif token:sub(1, 1) == '"' or token:sub(1, 1) == "'" then
			return Highlighter.Colors.String
		elseif token == "true" or token == "false" then
			return Highlighter.Colors.Boolean
		end
		if tokens[index + 1] == "(" then
			return Highlighter.Colors.LocalMethod
		end
		if tokens[index - 1] == "." then
			return if tokens[index - 2] == "Enum"
				then Highlighter.Colors.BuiltIn
				else Highlighter.Colors.LocalProperty
		end
		return nil
	end

	function Highlighter.Run(source: string): string
		local tokens = {}
		local currentToken = ""
		local inString: string | false = false
		local inComment = false
		local commentPersist = false
		local i, sourceLength = 1, #source

		while i <= sourceLength do
			local character = source:sub(i, i)
			if inComment then
				if character == "\n" and not commentPersist then
					table.insert(tokens, currentToken)
					table.insert(tokens, character)
					currentToken = ""
					inComment = false
				elseif commentPersist and source:sub(i, i + 1) == "]]" then
					currentToken ..= "]]"
					table.insert(tokens, currentToken)
					currentToken = ""
					inComment = false
					commentPersist = false
					i += 1
				else
					currentToken ..= character
				end
			elseif inString then
				if (character == inString and source:sub(i - 1, i - 1) ~= "\\") or character == "\n" then
					currentToken ..= character
					table.insert(tokens, currentToken)
					currentToken = ""
					inString = false
				else
					currentToken ..= character
				end
			else
				if source:sub(i, i + 1) == "--" then
					if currentToken ~= "" then
						table.insert(tokens, currentToken)
					end
					currentToken = "--"
					inComment = true
					commentPersist = source:sub(i + 2, i + 3) == "[["
					if commentPersist then
						currentToken = "--[["
						i += 3
					else
						i += 1
					end
				elseif character == '"' or character == "'" then
					if currentToken ~= "" then
						table.insert(tokens, currentToken)
					end
					currentToken = character
					inString = character
				elseif character:match("[%p]") and character ~= "_" then
					if currentToken ~= "" then
						table.insert(tokens, currentToken)
					end
					table.insert(tokens, character)
					currentToken = ""
				elseif character:match("[%w_]") then
					currentToken ..= character
				else
					if currentToken ~= "" then
						table.insert(tokens, currentToken)
					end
					table.insert(tokens, character)
					currentToken = ""
				end
			end
			i += 1
		end
		if currentToken ~= "" then
			table.insert(tokens, currentToken)
		end

		local output = table.create(#tokens)
		for idx, token in ipairs(tokens) do
			local color = GetHighlightColor(tokens, idx)
			local escaped = token:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
			output[idx] = if color then string.format('<font color="%s">%s</font>', color, escaped) else escaped
		end
		return table.concat(output)
	end

	return Highlighter
end)()

-- Module/Core/Animations.luau
modules["Core/Animations"] = (function()
	local Runtime = modules["Core/Runtime"]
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
end)()

-- Module/Core/Notifications.luau
modules["Core/Notifications"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Icons = Assets.Icons
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]
	local Animations = modules["Core/Animations"]

	local function CreateSonner(Wrapper: Frame)
		local Sonner = {
			Queue = {},
			PendingQueue = {},
			Processing = false,
			BackgroundTransparency = 0,
			TweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Exponential),
			Wrapper = Wrapper,
		}

		function Sonner:SetTransparency(trans: number)
			self.BackgroundTransparency = math.clamp(tonumber(trans) or 0, 0, 0.95)
			for _, item in ipairs(self.Queue) do
				if item and item.Parent then
					item.BackgroundTransparency = self.BackgroundTransparency
				end
			end
		end

		local NOTIF_WIDTH, NOTIF_MIN_HEIGHT, NOTIF_VPAD = 255, 50, 20

		local function GetHiddenPosition(Notif: GuiObject): UDim2
			return UDim2.new(0.5, 0, 1, math.max(NOTIF_MIN_HEIGHT, Notif.AbsoluteSize.Y + 4))
		end

		local function CreateNotifObject(zindex: number, icon: string?, text: string)
			local Template = Interface.New("CanvasGroup", {
				BackgroundColor3 = Color3.fromRGB(14, 14, 14),
				BackgroundTransparency = Sonner.BackgroundTransparency,
				AnchorPoint = Vector2.new(0.5, 1),
				Size = UDim2.fromOffset(NOTIF_WIDTH, NOTIF_MIN_HEIGHT),
				Position = UDim2.new(0.5, 0, 1, 500),
				ZIndex = zindex,
				UICorner = { CornerRadius = Radius.Panel },
				UIScale = {},
				UIPadding = { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) },
			})
			local NotifStroke = Interface.New("UIStroke", {
				Color = Color3.new(1, 1, 1),
				Transparency = 1,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = Template,
			})
			Animations.SetFadeExpectation("In", NotifStroke, { Transparency = 0.88 })

			local IconObj = Interface.NewIcon(icon or "", {
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				Size = UDim2.fromOffset(20, 20),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 22, 0.5, 0),
				Visible = icon ~= nil,
				ZIndex = zindex + 1,
				Parent = Template,
			})
			if IconObj:IsA("ImageLabel") then
				IconObj.ScaleType = Enum.ScaleType.Fit
			end

			Animations.SetFadeExpectation(
				"In",
				IconObj,
				Icons.ResolveProperties(IconObj.ClassName, {
					BackgroundTransparency = 1,
					IconTransparency = 0,
				})
			)

			local Frame = Interface.New("Frame", {
				Size = UDim2.new(1, if icon then -52 else -22, 1, 0),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -10, 0, 0),
				BackgroundTransparency = 1,
				ZIndex = zindex + 1,
				Parent = Template,
				UIListLayout = {
					VerticalAlignment = Enum.VerticalAlignment.Center,
					HorizontalAlignment = Enum.HorizontalAlignment.Left,
				},
			})

			local TextLabel = Interface.New("TextLabel", {
				TextSize = 14,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = text,
				ZIndex = zindex + 1,
				TextWrapped = true,
				Parent = Frame,
			})

			local function UpdateHeight()
				Template.Size = UDim2.fromOffset(
					NOTIF_WIDTH,
					math.max(NOTIF_MIN_HEIGHT, math.ceil(TextLabel.TextBounds.Y) + NOTIF_VPAD)
				)
			end
			TextLabel:GetPropertyChangedSignal("TextBounds"):Connect(UpdateHeight)
			UpdateHeight()
			return Template, IconObj, TextLabel
		end

		local function InternalToast(image, text, duration, removeCallback)
			if not Sonner.Wrapper or not Sonner.Wrapper.Parent then
				return
			end
			local timeLen = duration or 4.5
			local Notif, IconObj, TextLabel = CreateNotifObject(500, image, tostring(text))
			Notif.Parent = Sonner.Wrapper
			Services.RunService.Heartbeat:Wait()
			Notif.Position = GetHiddenPosition(Notif)

			table.insert(Sonner.Queue, Notif)
			local RemovalQueue = {}

			for idx, obj in ipairs(Sonner.Queue) do
				if obj == Notif then
					continue
				end
				obj.ZIndex = 500 - (#Sonner.Queue - idx)
				Services.TweenService
					:Create(obj.UIScale, Sonner.TweenInfo, { Scale = obj.UIScale.Scale * 0.9 })
					:Play()
				Services.TweenService
					:Create(obj, Sonner.TweenInfo, {
						Position = obj.Position - UDim2.fromOffset(0, obj.AbsoluteSize.Y * 0.35),
					})
					:Play()

				if ((#Sonner.Queue - idx) + 1) >= 4 then
					Animations.FadeOut(obj)
					task.delay(0.5, function()
						obj:Destroy()
					end)
					table.insert(RemovalQueue, obj)
				end
			end

			for _, obj in ipairs(RemovalQueue) do
				local index = table.find(Sonner.Queue, obj)
				if index then
					table.remove(Sonner.Queue, index)
				end
			end

			Services.TweenService:Create(Notif, Sonner.TweenInfo, { Position = UDim2.new(0.5, 0, 1, -20) }):Play()
			Animations.FadeIn(Notif)

			if removeCallback then
				task.spawn(removeCallback, Notif, IconObj, TextLabel, timeLen)
			else
				task.delay(timeLen, function()
					local index = table.find(Sonner.Queue, Notif)
					if not index then
						return
					end
					table.remove(Sonner.Queue, index)
					Animations.FadeOut(Notif, 0.35)
					Services.TweenService
						:Create(Notif, Sonner.TweenInfo, { Position = GetHiddenPosition(Notif) })
						:Play()
					task.wait(0.5)
					Notif:Destroy()
				end)
			end
		end

		local function ProcessQueue()
			if Sonner.Processing or not Sonner.Wrapper then
				return
			end
			Sonner.Processing = true
			while #Sonner.PendingQueue > 0 do
				local requestData = table.remove(Sonner.PendingQueue, 1)
				InternalToast(
					requestData.image,
					requestData.text,
					requestData.duration,
					requestData.removeCallback
				)
				task.wait(0.35)
			end
			Sonner.Processing = false
		end

		local function Enqueue(image, text, duration, removeCallback)
			table.insert(
				Sonner.PendingQueue,
				{ image = image, text = text, duration = duration, removeCallback = removeCallback }
			)
			task.spawn(ProcessQueue)
		end

		function Sonner.info(text: string, duration: number?)
			Enqueue("info", text, duration)
		end
		function Sonner.success(text: string, duration: number?)
			Enqueue("circle-check", text, duration)
		end
		function Sonner.warning(text: string, duration: number?)
			Enqueue("triangle-alert", text, duration)
		end
		function Sonner.error(text: string, duration: number?)
			Enqueue("circle-alert", text, duration)
		end
		function Sonner.toast(text: string, duration: number?)
			Enqueue(nil, text, duration)
		end
		function Sonner.rawtoast(opts: { image: string?, text: string?, time: number? })
			Enqueue(opts.image, opts.text or "No message", opts.time or 4.5)
		end

		function Sonner.promise(
			func: (updateText: (string) -> ()) -> any,
			options: {
				loadingText: string?,
				successText: (string | ((any) -> string))?,
				errorText: (string | ((any) -> string))?,
				time: number?,
			}?
		)
			options = options or {}
			local loadingText = options.loadingText or "Loading..."
			local successText = options.successText or "Done."
			local errorText = options.errorText or "Something went wrong. Try again."
			local duration = options.time or 4.5

			Enqueue("loader-circle", loadingText, duration, function(notif, iconObj, textLabel, timeLen)
				local done = false
				local spinner = task.spawn(function()
					while not done and iconObj and iconObj.Parent do
						Services.RunService.RenderStepped:Wait()
						iconObj.Rotation = (iconObj.Rotation + 4) % 360
					end
				end)

				local ok, result = pcall(func, function(newText: string)
					textLabel.Text = newText
				end)
				done = true

				task.spawn(function()
					Animations.FadeOut(iconObj, 0.15)
					Services.TweenService
						:Create(
							iconObj,
							TweenInfo.new(0.25, Enum.EasingStyle.Exponential),
							{ Size = UDim2.fromOffset(0, 0) }
						)
						:Play()
					task.wait(0.15)
					if coroutine.status(spinner) ~= "dead" then
						pcall(coroutine.close, spinner)
					end
					iconObj.Rotation = 0

					if ok then
						iconObj = Interface.SetIcon(iconObj, "check")
						local message = if type(successText) == "function"
							then successText(result)
							else tostring(successText)
						if message:find("%%s") then
							local fmtOk, formatted = pcall(string.format, message, tostring(result))
							textLabel.Text = if fmtOk then formatted else message
						else
							textLabel.Text = message
						end
					else
						iconObj = Interface.SetIcon(iconObj, "circle-alert")
						local message = if type(errorText) == "function"
							then errorText(result)
							else tostring(errorText)
						textLabel.Text = message
					end

					Animations.FadeIn(iconObj)
					Services.TweenService
						:Create(
							iconObj,
							TweenInfo.new(0.25, Enum.EasingStyle.Exponential),
							{ Size = UDim2.fromOffset(20, 20) }
						)
						:Play()

					task.delay(timeLen, function()
						local index = table.find(Sonner.Queue, notif)
						if not index then
							return
						end
						table.remove(Sonner.Queue, index)
						Animations.FadeOut(notif, 0.35)
						Services.TweenService
							:Create(notif, Sonner.TweenInfo, { Position = GetHiddenPosition(notif) })
							:Play()
						task.wait(0.5)
						notif:Destroy()
					end)
				end)
			end)
		end

		return Sonner
	end

	local function ParseHexColor(hex: any): Color3?
		if typeof(hex) == "Color3" then
			return hex
		end
		if type(hex) ~= "string" then
			return nil
		end
		local clean = hex:gsub("#", ""):gsub("%s+", "")
		if #clean == 6 then
			local r = tonumber(clean:sub(1, 2), 16)
			local g = tonumber(clean:sub(3, 4), 16)
			local b = tonumber(clean:sub(5, 6), 16)
			if r and g and b then
				return Color3.fromRGB(r, g, b)
			end
		end
		return nil
	end

	local function CreateTopToast(ParentGui: ScreenGui)
		local TextService = Services.TextService
		local isMobile = Services.UserInputService.TouchEnabled and not Services.UserInputService.KeyboardEnabled

		local TopToast = {
			Active = {},
			BackgroundTransparency = 0.05,
			TweenInfo = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		}

		local topInset = 0
		pcall(function()
			topInset = Services.GuiService:GetGuiInset().Y
		end)
		local topMargin = if topInset >= 50 then 12 elseif topInset > 0 then 4 else 12
		local ignoreInset = ParentGui and ParentGui:IsA("ScreenGui") and ParentGui.IgnoreGuiInset == true
		local openBtnBottom = if ignoreInset then (topMargin + 44) else ((topMargin - topInset) + 44)
		local toastTopY = openBtnBottom + 10

		local Container = Interface.New("Frame", {
			Name = "TopToastContainer",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, toastTopY),
			Size = UDim2.new(1, -20, 0, 420),
			BackgroundTransparency = 1,
			ZIndex = 9500,
			Parent = ParentGui,
		})
		TopToast.Container = Container

		local function Reflow()
			local y = 0
			for _, item in ipairs(TopToast.Active) do
				if item.Card and item.Card.Parent and not item.Closing then
					Services.TweenService
						:Create(item.Card, TopToast.TweenInfo, {
							Position = UDim2.new(0.5, 0, 0, y),
						})
						:Play()
					local h = item.Card.Size.Y.Offset
					if h < 38 then
						h = item.Card.AbsoluteSize.Y
					end
					if h < 38 then
						h = 52
					end
					y += h + 8
				end
			end
		end

		function TopToast:SetTransparency(trans: number)
			self.BackgroundTransparency = math.clamp(tonumber(trans) or 0.05, 0, 0.16)
			for _, item in ipairs(self.Active) do
				if item.Card and item.Card.Parent and not item.CustomTransparency then
					item.Card.BackgroundTransparency = self.BackgroundTransparency
				end
			end
		end

		function TopToast:Show(optsOrText: any, durationArg: number?, iconArg: string?)
			if not Container or not Container.Parent then
				return { Close = function() end }
			end
			local opts = if type(optsOrText) == "table"
				then optsOrText
				else {
					Title = "StealthxUI",
					Content = tostring(optsOrText or ""),
					Duration = durationArg,
					Icon = iconArg,
				}

			local rawTitle = tostring(opts.Title or "StealthxUI")
			local rawDesc = opts.Description
			local rawContent = opts.Content or opts.Text or ""
			if rawDesc == "Notification" and rawContent ~= "" then
				rawDesc = nil
			end
			if rawDesc == rawContent or rawDesc == "" then
				rawDesc = nil
			end

			local leftIcon = opts.Icon or opts.Image
			local titleIcon = opts.TitleIcon
			local accentColor = ParseHexColor(opts.Color) or Color3.fromRGB(205, 205, 205)
			local duration = tonumber(opts.Duration or opts.Delay or durationArg) or 4
			if duration <= 0 then
				duration = 4
			end
			local onClosed = opts.OnClosed or opts._OnClosed
			local customTrans = tonumber(opts.Transparency or opts.BackgroundTransparency)
			if customTrans and customTrans > 1 then
				customTrans = customTrans / 100
			end
			local cardTrans = if customTrans ~= nil
				then math.clamp(customTrans, 0, 0.25)
				else self.BackgroundTransparency

			local camera = workspace.CurrentCamera
			local viewportWidth = if camera then camera.ViewportSize.X else 1280
			local maxW = if isMobile then 260 else 300
			local cardWidth = math.min(maxW, math.max(220, viewportWidth - 20))

			local Card = Interface.New("CanvasGroup", {
				Name = "TopToastCard",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, -68),
				Size = UDim2.fromOffset(cardWidth, 60),
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = cardTrans,
				GroupTransparency = 1,
				ClipsDescendants = true,
				ZIndex = 9501,
				UICorner = { CornerRadius = UDim.new(0, 8) },
				Parent = Container,
			})
			local CardStroke = Interface.New("UIStroke", {
				Color = Color3.fromRGB(255, 255, 255),
				Transparency = 0.86,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = Card,
			})
			Interface.New("UIGradient", {
				Rotation = 90,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.25),
					NumberSequenceKeypoint.new(1, 0.85),
				}),
				Parent = CardStroke,
			})

			local Top = Interface.New("Frame", {
				Name = "Top",
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 32),
				ClipsDescendants = true,
				ZIndex = 9502,
				Parent = Card,
			})

			local titleOffset = 10
			if leftIcon and tostring(leftIcon) ~= "" then
				Interface.NewIcon(NormalizeIcon(tostring(leftIcon)), {
					Name = "NotifyIcon",
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 10, 0.5, 0),
					Size = UDim2.fromOffset(16, 16),
					IconColor3 = typeof(opts.IconColor) == "Color3" and opts.IconColor
						or Color3.fromRGB(255, 255, 255),
					IconTransparency = 0.05,
					ZIndex = 9503,
					Parent = Top,
				})
				titleOffset = 34
			end

			local CloseBtn = Interface.New("TextButton", {
				Name = "Close",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -6, 0.5, 0),
				Size = UDim2.fromOffset(22, 22),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Text = "",
				ZIndex = 9505,
				Parent = Top,
			})
			Interface.NewIcon("x", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(13, 13),
				IconColor3 = Color3.fromRGB(180, 180, 185),
				IconTransparency = 0.1,
				ZIndex = 9506,
				Parent = CloseBtn,
			})

			local TitleLabel = Interface.New("TextLabel", {
				Name = "Title",
				Font = Enum.Font.GothamBold,
				Text = rawTitle,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Enum.TextTruncate.AtEnd,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 9503,
				Parent = Top,
			})

			local titleBadge: GuiObject? = nil
			if titleIcon and tostring(titleIcon) ~= "" then
				titleBadge = Interface.NewIcon(NormalizeIcon(tostring(titleIcon)), {
					Name = "TitleIcon",
					AnchorPoint = Vector2.new(0, 0.5),
					Size = UDim2.fromOffset(15, 15),
					IconColor3 = if ParseHexColor(opts.Color) then accentColor else Color3.fromRGB(255, 255, 255),
					IconTransparency = 0,
					ZIndex = 9503,
					Parent = Top,
				}) :: GuiObject
				local function updateTitleBadge()
					if not titleBadge or not Top.Parent then
						return
					end
					local maxX =
						math.max(titleOffset, (Top.AbsoluteSize.X > 0 and Top.AbsoluteSize.X or cardWidth) - 48)
					titleBadge.Position =
						UDim2.new(0, math.min(titleOffset + TitleLabel.TextBounds.X + 4, maxX), 0.5, 0)
				end
				TitleLabel:GetPropertyChangedSignal("TextBounds"):Connect(updateTitleBadge)
				Top:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateTitleBadge)
				updateTitleBadge()
			end

			if rawDesc and tostring(rawDesc) ~= "" then
				TitleLabel.AutomaticSize = Enum.AutomaticSize.X
				TitleLabel.Size = UDim2.new(0, 0, 1, 0)
				TitleLabel.Position = UDim2.new(0, titleOffset, 0, 0)

				local DescLabel = Interface.New("TextLabel", {
					Name = "Description",
					Font = Enum.Font.Gotham,
					Text = tostring(rawDesc),
					TextColor3 = accentColor,
					TextSize = 12,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Center,
					TextTruncate = Enum.TextTruncate.AtEnd,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ZIndex = 9503,
					Parent = Top,
				})
				local function updateDescPos()
					if not Card.Parent then
						return
					end
					local frameW = if Card.AbsoluteSize.X > 0 then Card.AbsoluteSize.X else cardWidth
					local startX = titleOffset + TitleLabel.TextBounds.X + 8 + (if titleBadge then 19 else 0)
					local maxDescW = math.max(0, frameW - startX - 35)
					DescLabel.Position = UDim2.new(0, startX, 0, 0)
					DescLabel.Size = UDim2.new(0, maxDescW, 1, 0)
				end
				updateDescPos()
				TitleLabel:GetPropertyChangedSignal("TextBounds"):Connect(updateDescPos)
				Card:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateDescPos)
			else
				TitleLabel.AutomaticSize = Enum.AutomaticSize.None
				TitleLabel.Position = UDim2.new(0, titleOffset, 0, 0)
				TitleLabel.Size = UDim2.new(1, -(titleOffset + 35), 1, 0)
			end

			local contentText = tostring(rawContent or "")
			if contentText ~= "" then
				local ContentLabel = Interface.New("TextLabel", {
					Name = "Content",
					Font = Enum.Font.Gotham,
					TextColor3 = Color3.fromRGB(165, 165, 170),
					TextSize = 12,
					Text = contentText,
					TextWrapped = true,
					RichText = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Position = UDim2.new(0, 10, 0, 30),
					Size = UDim2.new(1, -20, 0, 14),
					ZIndex = 9503,
					Parent = Card,
				})
				local function updateContentSize()
					if not Card.Parent then
						return
					end
					local frameW = if Card.AbsoluteSize.X > 0 then Card.AbsoluteSize.X else cardWidth
					local availW = math.max(1, frameW - 20)
					local plain = contentText:gsub("<[^>]->", "")
					local measuredText, measured = pcall(function()
						return TextService:GetTextSize(plain, 12, Enum.Font.Gotham, Vector2.new(availW, 10000))
					end)
					local measuredY = if measuredText and measured then measured.Y else 16
					local contentH = math.ceil(math.max(14, measuredY, ContentLabel.TextBounds.Y))
					ContentLabel.Size = UDim2.new(1, -20, 0, contentH)
					Card.Size = UDim2.fromOffset(cardWidth, math.max(52, 30 + contentH + 14))
					Reflow()
				end
				Card:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateContentSize)
				ContentLabel:GetPropertyChangedSignal("TextBounds"):Connect(updateContentSize)
				updateContentSize()
			else
				Card.Size = UDim2.fromOffset(cardWidth, 38)
			end

			local ProgressFill: Frame? = nil
			if opts.ShowProgress ~= false and duration > 0 then
				local ProgressTrack = Interface.New("Frame", {
					Name = "DurationFrame",
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.new(0, 8, 1, -3),
					Size = UDim2.new(1, -16, 0, 2),
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BackgroundTransparency = 0.9,
					BorderSizePixel = 0,
					ClipsDescendants = true,
					ZIndex = 9504,
					UICorner = { CornerRadius = UDim.new(1, 0) },
					Parent = Card,
				})
				ProgressFill = Interface.New("Frame", {
					Name = "DurationFill",
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = if typeof(opts.ProgressColor) == "Color3"
						then opts.ProgressColor
						else Color3.fromRGB(255, 255, 255),
					BackgroundTransparency = 0.15,
					BorderSizePixel = 0,
					ZIndex = 9505,
					UICorner = { CornerRadius = UDim.new(1, 0) },
					Parent = ProgressTrack,
				}) :: Frame
			end

			local record = { Card = Card, Closing = false, CustomTransparency = customTrans ~= nil }
			table.insert(self.Active, 1, record)

			local function CloseToast()
				if record.Closing then
					return
				end
				record.Closing = true
				local index = table.find(self.Active, record)
				if index then
					table.remove(self.Active, index)
				end
				Reflow()
				if Card and Card.Parent then
					Services.TweenService
						:Create(Card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
							GroupTransparency = 1,
							Position = UDim2.new(0.5, 0, 0, -48),
						})
						:Play()
					task.delay(0.24, function()
						if Card and Card.Parent then
							Card:Destroy()
						end
					end)
				end
				if type(onClosed) == "function" then
					pcall(onClosed)
				end
			end

			CloseBtn.MouseButton1Click:Connect(CloseToast)

			while #self.Active > 3 do
				local oldest = self.Active[#self.Active]
				if oldest and oldest ~= record then
					table.remove(self.Active, #self.Active)
					oldest.Closing = true
					if oldest.Card and oldest.Card.Parent then
						oldest.Card:Destroy()
					end
				else
					break
				end
			end

			task.defer(function()
				if record.Closing or not Card or not Card.Parent then
					return
				end
				Services.TweenService:Create(Card, self.TweenInfo, { GroupTransparency = 0 }):Play()
				Reflow()
				if ProgressFill and ProgressFill.Parent then
					Services.TweenService
						:Create(
							ProgressFill,
							TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
							{
								Size = UDim2.new(0, 0, 1, 0),
							}
						)
						:Play()
				end
			end)
			task.delay(duration, CloseToast)

			return { Close = CloseToast, Instance = Card }
		end

		function TopToast:ClearAll()
			for _, item in ipairs(self.Active) do
				item.Closing = true
				if item.Card and item.Card.Parent then
					item.Card:Destroy()
				end
			end
			table.clear(self.Active)
		end

		return TopToast
	end

	return {
		CreateSonner = CreateSonner,
		ParseHexColor = ParseHexColor,
		CreateTopToast = CreateTopToast,
	}
end)()

-- Module/Core/Screen.luau
modules["Core/Screen"] = (function()
	local function makeStatusObj(className: string, parent: Instance?, properties: { [string]: any }?)
		local object = Instance.new(className)
		for key, value in pairs(properties or {}) do
			(object :: any)[key] = value
		end
		if parent then
			object.Parent = parent
		end
		return object
	end

	return makeStatusObj
end)()

-- Module/Window/Background.luau
modules["Window/Background"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Assets = modules["Core/Assets"]
	local ResolveAsset = Assets.ResolveAsset
	local Interface = modules["Core/Interface"]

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
end)()

-- Module/Core/Input.luau
modules["Core/Input"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local TrackConnection = Runtime.TrackConnection
	local Interface = modules["Core/Interface"]

	local InputUtils = {}
	-- AbsolutePosition/InputObject.Position use CoreUISafeInsets coordinates.
	-- Convert to the actual GUI parent's local coordinate space for pop-out UI.
	function InputUtils.GetLocalOrigin(Parent: Instance): Vector2
		if Parent:IsA("ScreenGui") then
			local ok, area = pcall(function()
				return Services.GuiService:GetInsetArea(Parent.ScreenInsets)
			end)
			if ok and typeof(area) == "Rect" then
				return area.Min
			end
		end
		return if Parent:IsA("GuiBase2d") then Parent.AbsolutePosition else Vector2.zero
	end

	function InputUtils.IsMouseOverFrame(Frame: GuiObject, Position: Vector3): boolean
		local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize
		return Position.X >= AbsPos.X
			and Position.X <= AbsPos.X + AbsSize.X
			and Position.Y >= AbsPos.Y
			and Position.Y <= AbsPos.Y + AbsSize.Y
	end

	function InputUtils.IsClickInput(InputObject: InputObject): boolean
		return InputObject.UserInputState == Enum.UserInputState.Begin
			and (
				InputObject.UserInputType == Enum.UserInputType.MouseButton1
				or InputObject.UserInputType == Enum.UserInputType.Touch
			)
	end

	function InputUtils.IsMoveInput(InputObject: InputObject): boolean
		return InputObject.UserInputState == Enum.UserInputState.Change
			and (
				InputObject.UserInputType == Enum.UserInputType.MouseMovement
				or InputObject.UserInputType == Enum.UserInputType.Touch
			)
	end

	InputUtils.LastResize = 0
	function InputUtils.IsResizing(): boolean
		return os.clock() - InputUtils.LastResize < 0.12
	end

	local function CreateDragController(connectionBucket: { RBXScriptConnection })
		local Drag = {
			Dragging = false,
			Frame = nil,
			FramePosition = nil,
			FrameSize = nil,
			StartPosition = nil,
			ActiveInput = nil,
			ChangedConnection = nil,
			EndedConnection = nil,
			Callback = nil,
			GetDPIScale = nil,
			Gesture = nil,
		}

		local function DefaultCallback(_, Input: InputObject)
			local scale = Drag.GetDPIScale and Drag.GetDPIScale() or 1
			local Delta = (Input.Position - Drag.StartPosition) / scale
			local FramePos: UDim2 = Drag.FramePosition
			Drag.Frame.Position = UDim2.new(
				FramePos.X.Scale,
				math.floor(FramePos.X.Offset + Delta.X + 0.5),
				FramePos.Y.Scale,
				math.floor(FramePos.Y.Offset + Delta.Y + 0.5)
			)
		end

		local pendingInput: InputObject? = nil
		local moveConn: RBXScriptConnection? = nil
		local stepConn: RBXScriptConnection? = nil

		local function StopActiveDrag()
			Drag.Dragging = false
			Drag.Frame = nil
			Drag.ActiveInput = nil
			Drag.Callback = nil
			Drag.GetDPIScale = nil
			pendingInput = nil
			if moveConn then
				pcall(moveConn.Disconnect, moveConn)
				moveConn = nil
			end
			if stepConn then
				pcall(stepConn.Disconnect, stepConn)
				stepConn = nil
			end
			if Drag.ChangedConnection and Drag.ChangedConnection.Connected then
				pcall(Drag.ChangedConnection.Disconnect, Drag.ChangedConnection)
				Drag.ChangedConnection = nil
			end
			if Drag.EndedConnection and Drag.EndedConnection.Connected then
				pcall(Drag.EndedConnection.Disconnect, Drag.EndedConnection)
				Drag.EndedConnection = nil
			end
		end

		function Drag.Setup(Frame: GuiObject, DragFrame: GuiObject, Callback, Options)
			Callback = Callback or DefaultCallback
			Options = Options or {}
			local Gesture = { Moved = false }

			TrackConnection(
				DragFrame.InputBegan:Connect(function(Input: InputObject)
					if not InputUtils.IsClickInput(Input) then
						return
					end

					StopActiveDrag()
					Drag.Dragging = true
					Gesture.Moved = false
					Drag.Gesture = Gesture
					Drag.Frame = Frame
					Drag.FramePosition = Frame.Position
					Drag.StartPosition = Input.Position
					Drag.ActiveInput = Input
					Drag.FrameSize = Frame.Size
					Drag.Callback = Callback
					Drag.GetDPIScale = Options.GetDPIScale

					moveConn = TrackConnection(
						Services.UserInputService.InputChanged:Connect(function(MoveInput: InputObject)
							if not (Drag.Dragging and Drag.Callback and InputUtils.IsMoveInput(MoveInput)) then
								return
							end
							local active = Drag.ActiveInput
							if
								active
								and active.UserInputType == Enum.UserInputType.Touch
								and MoveInput ~= active
							then
								return
							end
							if (MoveInput.Position - Drag.StartPosition).Magnitude > 6 then
								Drag.Gesture.Moved = true
							end
							pendingInput = MoveInput
						end),
						connectionBucket
					)

					stepConn = TrackConnection(
						Services.RunService.RenderStepped:Connect(function()
							local inputEvent = pendingInput
							if not inputEvent then
								return
							end
							pendingInput = nil
							if Drag.Dragging and Drag.Callback then
								Drag.Callback(Drag, inputEvent)
							end
						end),
						connectionBucket
					)

					Drag.ChangedConnection = TrackConnection(
						Input.Changed:Connect(function()
							if
								Input.UserInputState ~= Enum.UserInputState.End
								and Input.UserInputState ~= Enum.UserInputState.Cancel
							then
								return
							end
							StopActiveDrag()
						end),
						connectionBucket
					)

					Drag.EndedConnection = TrackConnection(
						Services.UserInputService.InputEnded:Connect(function(EndInput: InputObject)
							if not Drag.Dragging then
								return
							end
							if
								EndInput == Input
								or (
									Input.UserInputType == Enum.UserInputType.MouseButton1
									and EndInput.UserInputType == Enum.UserInputType.MouseButton1
								)
							then
								StopActiveDrag()
							end
						end),
						connectionBucket
					)
				end),
				connectionBucket
			)

			return Gesture
		end

		return Drag
	end

	local function AttachResize(
		DragController,
		Options: {
			MainFrame: GuiObject,
			MinimumSize: Vector2 | UDim2?,
			MaximumSize: UDim2?,
			HandleSize: number?,
			CornerHandleSize: number?,
			Mirrored: boolean?,
			LockedPosition: boolean | UDim2?,
			GetDPIScale: (() -> number)?,
		}
	)
		local MainFrame = Options.MainFrame
		local HandleSize = Options.HandleSize or 6
		local CornerHandleSize = Options.CornerHandleSize or 20
		local Mirrored = Options.Mirrored or false
		local LockedPosition = Options.LockedPosition
		local GetDPIScale = Options.GetDPIScale or function()
			return 1
		end
		local ScreenGui = MainFrame:FindFirstAncestorOfClass("ScreenGui")
		local Parent = MainFrame.Parent :: GuiObject

		local MinimumSize = if typeof(Options.MinimumSize) == "Vector2"
			then UDim2.fromOffset(Options.MinimumSize.X, Options.MinimumSize.Y)
			elseif typeof(Options.MinimumSize) == "UDim2" then Options.MinimumSize
			else UDim2.fromOffset(200, 150)
		local MaximumSize = Options.MaximumSize

		local function Calculate(initPos: UDim2, initSize: UDim2, delta: Vector2, rx: string?, ry: string?)
			if Mirrored then
				local parentSize = Parent.AbsoluteSize
				local ox, oy = initSize.X.Offset, initSize.Y.Offset
				if rx then
					local dx = if rx == "Right" then 2 * delta.X elseif rx == "Left" then -2 * delta.X else 0
					local minW = MinimumSize.X.Scale * parentSize.X + MinimumSize.X.Offset
					local maxW = if MaximumSize
						then (MaximumSize.X.Scale * parentSize.X + MaximumSize.X.Offset)
						else math.huge
					local scaledWidth = initSize.X.Scale * parentSize.X
					local rawX = math.clamp(initSize.X.Offset + dx, minW - scaledWidth, maxW - scaledWidth)
					ox = math.floor(rawX / 2 + 0.5) * 2
				end
				if ry then
					local dy = if ry == "Bottom" then 2 * delta.Y elseif ry == "Top" then -2 * delta.Y else 0
					local minH = MinimumSize.Y.Scale * parentSize.Y + MinimumSize.Y.Offset
					local maxHeight = if MaximumSize
						then (MaximumSize.Y.Scale * parentSize.Y + MaximumSize.Y.Offset)
						else math.huge
					local scaledHeight = initSize.Y.Scale * parentSize.Y
					local rawY = math.clamp(initSize.Y.Offset + dy, minH - scaledHeight, maxHeight - scaledHeight)
					oy = math.floor(rawY / 2 + 0.5) * 2
				end
				local finalPos = if typeof(LockedPosition) == "UDim2" then LockedPosition else initPos
				return UDim2.new(initSize.X.Scale, ox, initSize.Y.Scale, oy), finalPos
			else
				local screenSize = ScreenGui.AbsoluteSize
				local posOx, posOy = initPos.X.Offset, initPos.Y.Offset
				local initW = initSize.X.Scale * Parent.AbsoluteSize.X + initSize.X.Offset
				local initH = initSize.Y.Scale * Parent.AbsoluteSize.Y + initSize.Y.Offset
				local newW, newH = initW, initH

				local minW = MinimumSize.X.Scale * screenSize.X + MinimumSize.X.Offset
				local minH = MinimumSize.Y.Scale * screenSize.Y + MinimumSize.Y.Offset
				local maxW = if MaximumSize
					then (MaximumSize.X.Scale * screenSize.X + MaximumSize.X.Offset)
					else math.huge
				local maxHeight = if MaximumSize
					then (MaximumSize.Y.Scale * screenSize.Y + MaximumSize.Y.Offset)
					else math.huge

				local cx = screenSize.X * initPos.X.Scale + initPos.X.Offset
				local cy = screenSize.Y * initPos.Y.Scale + initPos.Y.Offset
				local leftEdge, rightEdge = cx - initSize.X.Offset / 2, cx + initSize.X.Offset / 2
				local topEdge, bottomEdge = cy - initSize.Y.Offset / 2, cy + initSize.Y.Offset / 2

				if rx == "Left" then
					local nextLeft = leftEdge + delta.X
					newW = math.clamp(rightEdge - nextLeft, minW, maxW)
					nextLeft = rightEdge - newW
					if not LockedPosition then
						posOx = (nextLeft + newW / 2) - screenSize.X * initPos.X.Scale
					end
				elseif rx == "Right" then
					local nextRight = rightEdge + delta.X
					newW = math.clamp(nextRight - leftEdge, minW, maxW)
					if not LockedPosition then
						posOx = (leftEdge + newW / 2) - screenSize.X * initPos.X.Scale
					end
				end

				if ry == "Top" then
					local nextTop = topEdge + delta.Y
					newH = math.clamp(bottomEdge - nextTop, minH, maxHeight)
					nextTop = bottomEdge - newH
					if not LockedPosition then
						posOy = (nextTop + newH / 2) - screenSize.Y * initPos.Y.Scale
					end
				elseif ry == "Bottom" then
					local nextBottom = bottomEdge + delta.Y
					newH = math.clamp(nextBottom - topEdge, minH, maxHeight)
					if not LockedPosition then
						posOy = (topEdge + newH / 2) - screenSize.Y * initPos.Y.Scale
					end
				end

				local finalSize = UDim2.new(
					initSize.X.Scale,
					math.floor(newW - (initSize.X.Scale * Parent.AbsoluteSize.X) + 0.5),
					initSize.Y.Scale,
					math.floor(newH - (initSize.Y.Scale * Parent.AbsoluteSize.Y) + 0.5)
				)
				local finalPos = if typeof(LockedPosition) == "UDim2"
					then LockedPosition
					elseif not LockedPosition then UDim2.new(
						initPos.X.Scale,
						math.floor(posOx + 0.5),
						initPos.Y.Scale,
						math.floor(posOy + 0.5)
					)
					else initPos
				return finalSize, finalPos
			end
		end

		local function makeHandler(rx: string?, ry: string?)
			return function(info, input: InputObject)
				InputUtils.LastResize = os.clock()
				local delta = (input.Position - info.StartPosition) / GetDPIScale()
				local newSize, newPos = Calculate(info.FramePosition, info.FrameSize, delta, rx, ry)
				if MainFrame.Size ~= newSize then
					MainFrame.Size = newSize
				end
				if MainFrame.Position ~= newPos then
					MainFrame.Position = newPos
				end
			end
		end

		local handles = {
			{
				UDim2.new(0, HandleSize, 1, -CornerHandleSize * 2),
				Vector2.new(0, 0.5),
				UDim2.fromScale(0, 0.5),
				9e6,
				"Left",
				nil,
			},
			{
				UDim2.new(0, HandleSize, 1, -CornerHandleSize * 2),
				Vector2.new(1, 0.5),
				UDim2.fromScale(1, 0.5),
				9e6,
				"Right",
				nil,
			},
			{
				UDim2.new(1, -CornerHandleSize * 2, 0, HandleSize),
				Vector2.new(0.5, 0),
				UDim2.fromScale(0.5, 0),
				9e6,
				nil,
				"Top",
			},
			{
				UDim2.new(1, -CornerHandleSize * 2, 0, HandleSize),
				Vector2.new(0.5, 1),
				UDim2.fromScale(0.5, 1),
				9e6,
				nil,
				"Bottom",
			},
			{
				UDim2.fromOffset(CornerHandleSize, CornerHandleSize),
				Vector2.new(0, 0),
				UDim2.fromScale(0, 0),
				9e6 + 1,
				"Left",
				"Top",
			},
			{
				UDim2.fromOffset(CornerHandleSize, CornerHandleSize),
				Vector2.new(1, 0),
				UDim2.fromScale(1, 0),
				9e6 + 1,
				"Right",
				"Top",
			},
			{
				UDim2.fromOffset(CornerHandleSize, CornerHandleSize),
				Vector2.new(0, 1),
				UDim2.fromScale(0, 1),
				9e6 + 1,
				"Left",
				"Bottom",
			},
			{
				UDim2.fromOffset(CornerHandleSize, CornerHandleSize),
				Vector2.new(1, 1),
				UDim2.fromScale(1, 1),
				9e6 + 1,
				"Right",
				"Bottom",
			},
		}

		local createdHandles: { [string]: GuiObject } = {}
		for _, h in ipairs(handles) do
			local frame = Interface.New("TextButton", {
				Text = "",
				AutoButtonColor = false,
				Active = true,
				Size = h[1],
				AnchorPoint = h[2],
				Position = h[3],
				BackgroundTransparency = 1,
				ZIndex = h[4],
				Parent = MainFrame,
			})
			DragController.Setup(MainFrame, frame, makeHandler(h[5], h[6]), { GetDPIScale = GetDPIScale })
			local key = (h[5] or "") .. (h[6] or "")
			createdHandles[key] = frame
		end
		return createdHandles
	end

	return {
		InputUtils = InputUtils,
		CreateDragController = CreateDragController,
		AttachResize = AttachResize,
	}
end)()

-- Module/Core/ContextMenu.luau
modules["Core/ContextMenu"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local TrackConnection = Runtime.TrackConnection
	local Interface = modules["Core/Interface"]
	local Input = modules["Core/Input"]
	local InputUtils = Input.InputUtils

	local function CreateContextMenuController(
		Parent: Instance,
		Options: {
			GetDPIScale: (() -> number)?,
			Connections: { RBXScriptConnection },
		}
	)
		local Controller = {
			CurrentContext = nil,
			GetDPIScale = Options.GetDPIScale or function()
				return 1
			end,
			TweenInfo = DefaultTweenInfo,
		}

		Controller.Frame = Interface.New("ScrollingFrame", {
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.fromRGB(14, 14, 14),
			BackgroundTransparency = 0.16,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollingEnabled = false,
			Size = UDim2.fromOffset(170, 0),
			ZIndex = 10000,
			Visible = false,
			UICorner = { CornerRadius = Radius.Panel },
			UIListLayout = {
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				Padding = UDim.new(0, 2),
			},
			UIPadding = {
				PaddingLeft = UDim.new(0, 4),
				PaddingRight = UDim.new(0, 7),
				PaddingTop = UDim.new(0, 4),
				PaddingBottom = UDim.new(0, 4),
			},
			UIStroke = {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
			},
			UISizeConstraint = { MaxSize = Vector2.new(100000, 100000) },
			Parent = Parent,
		})
		local MenuScale = Interface.New("UIScale", {
			Scale = 1,
			Parent = Controller.Frame,
		})

		TrackConnection(
			Services.UserInputService.InputBegan:Connect(function(InputObject: InputObject)
				if not InputUtils.IsClickInput(InputObject) then
					return
				end
				local Current = Controller.CurrentContext
				if not Current then
					return
				end
				local Anchor = Current.Anchor or Current.Parent
				local OverAnchor = Anchor.Parent ~= nil
					and InputUtils.IsMouseOverFrame(Anchor, InputObject.Position)
				if not (InputUtils.IsMouseOverFrame(Controller.Frame, InputObject.Position) or OverAnchor) then
					Current:Close()
				end
			end),
			Options.Connections
		)

		function Controller:Create(
			AnchorParent: GuiObject,
			MenuOptions: { any },
			MouseAtCursor: boolean?,
			DisplayOpts: {
				MaxHeight: number?,
				Searchable: boolean?,
				SearchPlaceholder: string?,
				MinWidth: number?,
				CompactWidth: number?,
			}?
		)
			local ContextData = {
				Parent = AnchorParent,
				Anchor = AnchorParent,
				Options = {},
				Owner = self,
				MouseOnCursorPosition = MouseAtCursor,
				DisplayOptions = DisplayOpts or {},
			}

			local SearchBox: TextBox? = nil
			if ContextData.DisplayOptions.Searchable then
				SearchBox = Interface.New("TextBox", {
					Name = "DropdownSearch",
					BackgroundColor3 = Color3.fromRGB(10, 10, 10),
					BackgroundTransparency = 0.35,
					PlaceholderColor3 = Color3.fromRGB(125, 125, 130),
					PlaceholderText = ContextData.DisplayOptions.SearchPlaceholder or "Search…",
					Text = "",
					TextSize = 13,
					TextXAlignment = Enum.TextXAlignment.Left,
					Size = UDim2.new(1, 0, 0, 26),
					LayoutOrder = -100,
					UICorner = { CornerRadius = Radius.Control },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.89,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
				})
				SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
					local q = (SearchBox :: TextBox).Text:lower()
					for Object, Data in pairs(ContextData.Options) do
						local rawText =
							tostring(if type(Data.Text) == "function" then Data.Text() else (Data.Text or ""))
						Object.Visible = (q == "" or rawText:lower():find(q, 1, true) ~= nil)
					end
				end)
			end

			local compact = ContextData.DisplayOptions.CompactWidth ~= nil
			local function Build(Items)
				for Order, Data in pairs(Items) do
					local Btn = Interface.New("TextButton", {
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = 1,
						LayoutOrder = Order,
						Size = UDim2.new(1, 0, 0, 30),
						Text = "",
						UICorner = { CornerRadius = Radius.Control },
						UIPadding = {
							PaddingBottom = UDim.new(0, if compact then 7 else 6),
							PaddingTop = UDim.new(0, if compact then 7 else 6),
							PaddingLeft = UDim.new(0, 8),
							PaddingRight = UDim.new(0, if compact then 8 else 10),
						},
					})

					local iconVal = if type(Data.Icon) == "function" then Data.Icon() else Data.Icon
					local ItemIcon = Interface.NewIcon(iconVal or "", {
						Size = UDim2.fromScale(1, 1),
						SizeConstraint = Enum.SizeConstraint.RelativeYY,
						Visible = Data.Icon ~= nil,
						Parent = Btn,
					})

					local textVal = if type(Data.Text) == "function" then Data.Text() else Data.Text
					local ItemText = Interface.New("TextLabel", {
						Position = UDim2.fromOffset(if Data.Icon == nil then 0 else 24, 0),
						Size = UDim2.new(1, if Data.Icon == nil then 0 else -24, 1, 0),
						Text = tostring(textVal or ""),
						TextSize = 14,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						Parent = Btn,
					})

					local function ApplyTextProps()
						if Data.TextProperties then
							local p = if type(Data.TextProperties) == "function"
								then Data.TextProperties()
								else Data.TextProperties
							for k, v in pairs(p) do
								(ItemText :: any)[k] = v
							end
						end
					end
					ApplyTextProps()

					Btn.MouseEnter:Connect(function()
						Services.TweenService:Create(Btn, self.TweenInfo, { BackgroundTransparency = 0.9 }):Play()
					end)
					Btn.MouseLeave:Connect(function()
						Services.TweenService:Create(Btn, self.TweenInfo, { BackgroundTransparency = 1 }):Play()
					end)
					Btn.MouseButton1Click:Connect(function()
						Btn.BackgroundTransparency = 1
						if Data.Callback then
							Data.Callback()
						end
						if Data.CloseOnClick ~= false then
							ContextData.Close()
						else
							for _, opt in pairs(ContextData.Options) do
								opt:Display()
							end
						end
					end)

					function Data:Display()
						if type(Data.Text) == "function" then
							ItemText.Text = tostring(Data.Text())
						end
						if type(Data.Icon) == "function" then
							ItemIcon = Interface.SetIcon(ItemIcon, Data.Icon())
						end
						ApplyTextProps()
					end

					ContextData.Options[Btn] = Data
				end
			end

			function ContextData.Open(InputPos: Vector2?, Anchor: GuiObject?)
				local Owner = ContextData.Owner
				if Owner.CurrentContext then
					Owner.CurrentContext.Close()
				end
				Owner.CurrentContext = ContextData
				ContextData.Anchor = Anchor or AnchorParent
				Owner.Frame.CanvasPosition = Vector2.zero

				local MaxHeight = ContextData.DisplayOptions.MaxHeight
				local dpi = math.max(0.1, Owner.GetDPIScale())
				MenuScale.Scale = dpi
				local anchorUnscaledW = if ContextData.Anchor
					then (ContextData.Anchor.AbsoluteSize.X / dpi)
					else 170
				local minMenuW = ContextData.DisplayOptions.MinWidth or 170
				local fixedWidth = math.clamp(math.floor(math.max(anchorUnscaledW, minMenuW)), minMenuW, 260)
				-- The shared frame must restore standard dropdown insets on the next open.
				local padding = Owner.Frame.UIPadding
				padding.PaddingRight = if compact then padding.PaddingLeft else UDim.new(0, 7)
				if compact then
					local available = math.max(1, math.floor((Parent.AbsoluteSize.X - 16) / dpi))
					fixedWidth = math.clamp(ContextData.DisplayOptions.CompactWidth, 1, available)
				end
				Owner.Frame.AutomaticSize = if MaxHeight then Enum.AutomaticSize.None else Enum.AutomaticSize.Y
				Owner.Frame.Size = UDim2.fromOffset(fixedWidth, 0)

				local ContentHeight = Owner.Frame.UIPadding.PaddingTop.Offset
					+ Owner.Frame.UIPadding.PaddingBottom.Offset
				local visibleCount = 0
				if SearchBox then
					SearchBox.Text = ""
					SearchBox.Size = UDim2.new(1, 0, 0, 26)
					SearchBox.Parent = Owner.Frame
					ContentHeight += SearchBox.Size.Y.Offset
					visibleCount += 1
				end
				for Object, Data in pairs(ContextData.Options) do
					if Data.Condition and not Data.Condition() then
						continue
					end
					Object.Visible = true
					Object.Parent = Owner.Frame
					ContentHeight += Object.Size.Y.Offset
					visibleCount += 1
					Data:Display()
				end
				if visibleCount > 1 then
					ContentHeight += (visibleCount - 1) * 2
				end

				local menuHeight = if MaxHeight then math.min(ContentHeight, MaxHeight) else ContentHeight
				if MaxHeight then
					Owner.Frame.ScrollingEnabled = ContentHeight > MaxHeight
					Owner.Frame.Size = UDim2.fromOffset(fixedWidth, menuHeight)
				else
					Owner.Frame.ScrollingEnabled = false
					Owner.Frame.Size = UDim2.fromOffset(fixedWidth, 0)
				end

				local renderedW = fixedWidth * dpi
				local renderedH = menuHeight * dpi
				local viewSize = if Parent:IsA("GuiBase2d") then Parent.AbsoluteSize else Vector2.new(1920, 1080)
				local posX: number
				local posY: number
				local origin = InputUtils.GetLocalOrigin(Parent)
				if ContextData.MouseOnCursorPosition then
					local cursor = InputPos
					if not cursor then
						local inset = Services.GuiService:GetGuiInset()
						cursor = Services.UserInputService:GetMouseLocation() - inset
					end
					posX = cursor.X - origin.X
					posY = cursor.Y - origin.Y
				else
					local anchorPos = ContextData.Anchor.AbsolutePosition - origin
					local anchorSize = ContextData.Anchor.AbsoluteSize
					posX = anchorPos.X + anchorSize.X - renderedW
					posY = anchorPos.Y + anchorSize.Y + 4
					if posY + renderedH > viewSize.Y - 8 and (anchorPos.Y - renderedH - 4) >= 8 then
						posY = anchorPos.Y - renderedH - 4
					end
				end
				posX = math.clamp(posX, 8, math.max(8, viewSize.X - renderedW - 8))
				posY = math.clamp(posY, 8, math.max(8, viewSize.Y - renderedH - 8))
				Owner.Frame.Position = UDim2.fromOffset(posX, posY)
				Owner.Frame.Visible = true
			end

			function ContextData.Close()
				if ContextData.Owner.CurrentContext ~= ContextData then
					return
				end
				ContextData.Owner.Frame.Visible = false
				if SearchBox then
					SearchBox.Parent = nil
				end
				for Object in pairs(ContextData.Options) do
					Object.Parent = nil
				end
				ContextData.Anchor = AnchorParent
				ContextData.Owner.CurrentContext = nil
			end

			function ContextData.Toggle()
				if ContextData.Owner.CurrentContext == ContextData then
					ContextData.Close()
				else
					ContextData.Open()
				end
			end

			function ContextData:SetOptions(NewOptions)
				for Object in pairs(self.Options) do
					Object:Destroy()
				end
				table.clear(self.Options)
				Build(NewOptions)
			end

			Build(MenuOptions)
			return ContextData
		end

		return Controller
	end

	return CreateContextMenuController
end)()

-- Module/Core/Modal.luau
modules["Core/Modal"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Signal = modules["Core/Signal"]
	local Assets = modules["Core/Assets"]
	local Icons = Assets.Icons
	local Interface = modules["Core/Interface"]
	local Input = modules["Core/Input"]
	local AttachResize = Input.AttachResize

	local function CreateModalController(Parent: Frame, ContextMenu, DragController, GetDPIScale)
		local Controller = {
			OpenedModal = nil,
			Frames = {},
			DefaultTransparency = 0.14,
			TweenInfo = DefaultTweenInfo,
		}

		Controller.Background = Interface.New("TextButton", {
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.5,
			Size = UDim2.fromScale(1, 1),
			Text = "",
			Visible = false,
			ZIndex = 20,
			UICorner = { CornerRadius = Radius.Window },
			Parent = Parent,
		})

		Controller.Background.MouseButton1Click:Connect(function()
			Controller:Close()
		end)

		function Controller:Open(Frame: GuiObject)
			if self.OpenedModal and self.OpenedModal ~= Frame then
				self.OpenedModal.Visible = false
			end
			self.OpenedModal = Frame
			Frame.Visible = true
			self.Background.Visible = true
		end

		function Controller:Close()
			if self.OpenedModal then
				self.OpenedModal.Visible = false
				self.OpenedModal = nil
			end
			self.Background.Visible = false
		end

		function Controller:CreateTop(Title: string, Icon: string?, ModalFrame: GuiObject)
			local ModalTop = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 38),
				Parent = ModalFrame,
				UIPadding = {
					PaddingLeft = UDim.new(0, 8),
					PaddingRight = UDim.new(0, 8),
					PaddingTop = UDim.new(0, 6),
					PaddingBottom = UDim.new(0, 6),
				},
			})

			local ModalTitle = Interface.New("TextLabel", {
				Text = Title,
				TextSize = 16,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Size = UDim2.new(1, -64, 1, 0),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Parent = ModalTop,
			})

			local ModalIcon = Interface.NewIcon(Icon or "app-window", {
				IconTransparency = if Icon and Icons.GetIconData(Icon) == "Image" then 0 else 0.5,
				Size = UDim2.fromOffset(18, 18),
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 4, 0.5, 0),
				Parent = ModalTop,
			})

			local CloseBtn = Interface.New("ImageButton", {
				Size = UDim2.fromScale(1, 1),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Parent = ModalTop,
			})

			local CloseIcon = Interface.NewIcon("x", {
				IconTransparency = 0.5,
				Size = UDim2.fromOffset(18, 18),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Parent = CloseBtn,
			})

			CloseBtn.MouseEnter:Connect(function()
				Services.TweenService
					:Create(
						CloseIcon,
						self.TweenInfo,
						Icons.ResolveProperties(CloseIcon.ClassName, { IconTransparency = 0.15 })
					)
					:Play()
			end)
			CloseBtn.MouseLeave:Connect(function()
				Services.TweenService
					:Create(
						CloseIcon,
						self.TweenInfo,
						Icons.ResolveProperties(CloseIcon.ClassName, { IconTransparency = 0.5 })
					)
					:Play()
			end)
			CloseBtn.MouseButton1Click:Connect(function()
				self:Close()
			end)

			Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.91,
				Size = UDim2.new(1, 0, 0, 1),
				Position = UDim2.fromOffset(0, 38),
				Parent = ModalFrame,
			})

			return ModalTitle, ModalIcon
		end

		function Controller:CreateModal(Title: string, Icon: string?)
			local ModalFrame = Interface.New("TextButton", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.fromRGB(15, 15, 15),
				BackgroundTransparency = self.DefaultTransparency or 0.14,
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.7, 0.76),
				Text = "",
				Visible = false,
				Parent = self.Background,
				UICorner = { CornerRadius = Radius.Modal },
				UIStroke = {
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
				},
			})
			table.insert(self.Frames, ModalFrame)

			AttachResize(DragController, {
				MainFrame = ModalFrame,
				MaximumSize = UDim2.new(1, -12, 1, -12),
				MinimumSize = UDim2.fromScale(0.55, 0.55),
				Mirrored = true,
				LockedPosition = true,
				GetDPIScale = GetDPIScale,
			})

			self:CreateTop(Title, Icon, ModalFrame)

			local ContentScroll = Interface.New("ScrollingFrame", {
				AnchorPoint = Vector2.new(0, 1),
				BackgroundTransparency = 1,
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 1, -39),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.fromScale(0, 0),
				ScrollBarThickness = 0,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				Parent = ModalFrame,
				UIPadding = {
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					PaddingTop = UDim.new(0, 10),
					PaddingBottom = UDim.new(0, 10),
				},
				UIListLayout = { Padding = UDim.new(0, 10) },
			})

			local OnClose = Signal.new()
			local ClosedInternal = false
			ModalFrame:GetPropertyChangedSignal("Visible"):Connect(function()
				if not ModalFrame.Visible and not ClosedInternal then
					OnClose:Fire()
				end
				ClosedInternal = false
			end)

			local TabsState =
				{ Scroller = nil, Container = nil, Footer = nil, CurrentTab = nil, Buttons = {}, Contents = {} }
			local ModalAPI = { Frame = ModalFrame, Container = ContentScroll, OnClose = OnClose }

			function ModalAPI:Open()
				Controller:Open(ModalFrame)
			end
			function ModalAPI:Close()
				ClosedInternal = true
				Controller:Close()
				OnClose:Fire()
			end

			function ModalAPI:SelectTab(TabName: string)
				if not TabsState.Buttons[TabName] then
					return
				end
				for name, btn in pairs(TabsState.Buttons) do
					local active = name == TabName
					Services.TweenService
						:Create(btn, DefaultTweenInfo, {
							BackgroundTransparency = if active then 0.88 else 0.96,
						})
						:Play()
					TabsState.Contents[name].Visible = active
				end
				TabsState.CurrentTab = TabName
			end

			function ModalAPI:AddTab(TabName: string, TabIcon: string?)
				if not TabsState.Container then
					ContentScroll.Visible = false
					TabsState.Scroller = Interface.New("ScrollingFrame", {
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 8, 0, 44),
						Size = UDim2.new(1, -16, 0, 30),
						CanvasSize = UDim2.fromScale(0, 0),
						AutomaticCanvasSize = Enum.AutomaticSize.X,
						ScrollBarThickness = 0,
						ScrollingDirection = Enum.ScrollingDirection.X,
						Parent = ModalFrame,
					})
					TabsState.Container = Interface.New("Frame", {
						BackgroundTransparency = 1,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromScale(0, 1),
						Parent = TabsState.Scroller,
						UIListLayout = {
							Padding = UDim.new(0, 6),
							FillDirection = Enum.FillDirection.Horizontal,
							VerticalAlignment = Enum.VerticalAlignment.Center,
						},
						UIPadding = { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 10) },
					})
				end

				local TabContainer = Interface.New("Frame", {
					Position = UDim2.fromOffset(8, 78),
					Size = if TabsState.Footer then UDim2.new(1, -16, 1, -126) else UDim2.new(1, -16, 1, -86),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.96,
					ClipsDescendants = true,
					Visible = false,
					Parent = ModalFrame,
					UICorner = { CornerRadius = Radius.Panel },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.91,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
				})

				local TabScroll = Interface.New("ScrollingFrame", {
					Position = UDim2.fromOffset(0, 6),
					Size = UDim2.new(1, -3, 1, -12),
					BackgroundTransparency = 1,
					AutomaticCanvasSize = Enum.AutomaticSize.Y,
					CanvasSize = UDim2.fromScale(0, 0),
					ScrollBarThickness = 0,
					ScrollBarImageTransparency = 1,
					ScrollingDirection = Enum.ScrollingDirection.Y,
					Parent = TabContainer,
					UIPadding = {
						PaddingLeft = UDim.new(0, 10),
						PaddingRight = UDim.new(0, 10),
						PaddingTop = UDim.new(0, 2),
						PaddingBottom = UDim.new(0, 2),
					},
					UIListLayout = { Padding = UDim.new(0, 8) },
				})

				local TabBtn = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.96,
					Size = UDim2.fromOffset(0, 26),
					AutomaticSize = Enum.AutomaticSize.X,
					Text = "",
					Parent = TabsState.Container,
					UICorner = { CornerRadius = Radius.Control },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.9,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
				})
				local Wrapper = Interface.New("Frame", {
					BackgroundTransparency = 1,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromScale(0, 1),
					ZIndex = 2,
					Parent = TabBtn,
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 5),
					},
					UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
				})
				if TabIcon then
					Interface.NewIcon(
						TabIcon,
						{ Size = UDim2.fromOffset(14, 14), LayoutOrder = 1, ZIndex = 2, Parent = Wrapper }
					)
				end
				Interface.New("TextLabel", {
					Text = TabName,
					TextSize = 14,
					Size = UDim2.fromScale(0, 1),
					AutomaticSize = Enum.AutomaticSize.X,
					LayoutOrder = 2,
					ZIndex = 2,
					Parent = Wrapper,
				})

				TabsState.Buttons[TabName] = TabBtn
				TabsState.Contents[TabName] = TabContainer
				TabBtn.MouseButton1Click:Connect(function()
					ModalAPI:SelectTab(TabName)
				end)
				if not TabsState.CurrentTab then
					ModalAPI:SelectTab(TabName)
				end
				return TabScroll
			end

			function ModalAPI:AddFooterDropdown(BtnIcon: string, BtnTitle: string, Options: { any })
				if not TabsState.Footer then
					TabsState.Footer = Interface.New("Frame", {
						AnchorPoint = Vector2.new(0, 1),
						BackgroundTransparency = 1,
						Position = UDim2.new(0, 8, 1, -8),
						Size = UDim2.new(1, -16, 0, 32),
						Parent = ModalFrame,
						UIListLayout = {
							FillDirection = Enum.FillDirection.Horizontal,
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							Padding = UDim.new(0, 6),
						},
					})
					ContentScroll.Size = UDim2.new(1, 0, 1, -80)
					for _, c in pairs(TabsState.Contents) do
						c.Size = UDim2.new(1, -16, 1, -124)
					end
				end

				local Button = Interface.New("TextButton", {
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.94,
					Size = UDim2.fromScale(0, 1),
					Text = "",
					Parent = TabsState.Footer,
					UICorner = { CornerRadius = Radius.Control },
					UIPadding = {
						PaddingLeft = UDim.new(0, 10),
						PaddingRight = UDim.new(0, 10),
						PaddingTop = UDim.new(0, 6),
						PaddingBottom = UDim.new(0, 6),
					},
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.89,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					["TextLabel"] = {
						Text = BtnTitle,
						TextSize = 14,
						Size = UDim2.fromScale(0, 1),
						Position = UDim2.fromOffset(22, 0),
						AutomaticSize = Enum.AutomaticSize.X,
					},
				})
				Interface.NewIcon(BtnIcon, {
					Size = UDim2.fromScale(1, 1),
					SizeConstraint = Enum.SizeConstraint.RelativeYY,
					Parent = Button,
				})
				local Menu = ContextMenu:Create(Button, Options)
				Button.MouseEnter:Connect(function()
					Services.TweenService
						:Create(Button, DefaultTweenInfo, { BackgroundTransparency = 0.87 })
						:Play()
				end)
				Button.MouseLeave:Connect(function()
					Services.TweenService
						:Create(Button, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
						:Play()
				end)
				Button.MouseButton1Click:Connect(Menu.Toggle)
				return Button
			end

			return ModalAPI
		end

		return Controller
	end

	return CreateModalController
end)()

-- Module/Core/Dialog.luau
modules["Core/Dialog"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Icons = Assets.Icons
	local Interface = modules["Core/Interface"]

	local function CreateDialogFactory(MainFrame: Frame)
		local NextDialogId = 0
		local BackdropTweenInfo = TweenInfo.new(0.15, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
		local DialogTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

		local DialogClass = {}
		DialogClass.__index = DialogClass

		function DialogClass.new(props)
			NextDialogId += 1
			local self = setmetatable({
				DialogId = NextDialogId,
				DismissBehavior = props.DismissBehavior or "Destroy",
				ActiveTweens = {},
				AnimationId = 0,
				IsOpen = false,
				Destroyed = false,
				Buttons = {},
			}, DialogClass)

			local Root = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Visible = false,
				ZIndex = 30 + NextDialogId,
				Parent = MainFrame,
			})
			local Overlay = Interface.New("TextButton", {
				Text = "",
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 1,
				UICorner = { CornerRadius = Radius.Window },
				Parent = Root,
			})
			local Container = Interface.New("CanvasGroup", {
				BackgroundColor3 = Color3.fromRGB(16, 16, 16),
				BackgroundTransparency = 0.18,
				AnchorPoint = Vector2.new(0.5, 0.5),
				AutomaticSize = Enum.AutomaticSize.Y,
				GroupTransparency = 1,
				Size = UDim2.new(0.65, 0, 0, 120),
				Position = UDim2.new(0.5, 0, 0.5, 10),
				ZIndex = 2,
				UICorner = { CornerRadius = Radius.Modal },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Thickness = 1,
				},
				Parent = Root,
			})

			local InputSink = Interface.New("TextButton", {
				Text = "",
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.new(1, 0, 0, 0),
				Parent = Container,
			})
			local Body = Interface.New("Frame", {
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.new(1, 0, 0, 0),
				BackgroundTransparency = 1,
				Parent = InputSink,
				UIPadding = {
					PaddingTop = UDim.new(0, 16),
					PaddingRight = UDim.new(0, 14),
					PaddingLeft = UDim.new(0, 16),
					PaddingBottom = UDim.new(0, 52),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6) },
			})

			local Header = Interface.New("Frame", {
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.new(1, 0, 0, 0),
				BackgroundTransparency = 1,
				Parent = Body,
			})
			local CloseBtn = Interface.NewIconButton("x", {
				IconTransparency = 0.5,
				AnchorPoint = Vector2.new(1, 0),
				Size = UDim2.fromOffset(15, 15),
				Position = UDim2.fromScale(1, 0),
				Parent = Header,
			})
			local TitleWrap = Interface.New("Frame", {
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.new(1, -20, 0, 0),
				BackgroundTransparency = 1,
				Parent = Header,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 6),
				},
			})
			local HeaderIcon
			if props.Icon then
				HeaderIcon = Interface.NewIcon(
					props.Icon,
					{ Size = UDim2.fromOffset(20, 20), LayoutOrder = 0, Parent = TitleWrap }
				)
			end
			local TitleLabel = Interface.New("TextLabel", {
				TextSize = 18,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, if props.Icon then -26 else 0, 0, 20),
				Text = "<b>" .. tostring(props.Title) .. "</b>",
				LayoutOrder = 1,
				Parent = TitleWrap,
			})
			if props.TitleColor then
				TitleLabel.TextColor3 = props.TitleColor
				if HeaderIcon then
					Icons.SetProperties(HeaderIcon, { IconColor3 = props.TitleColor })
				end
			end

			Interface.New("TextLabel", {
				TextSize = 14,
				TextColor3 = Color3.fromRGB(195, 195, 195),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Text = props.Description,
				Size = UDim2.new(1, 0, 0, 0),
				Position = UDim2.fromOffset(0, 26),
				TextWrapped = true,
				AutomaticSize = Enum.AutomaticSize.Y,
				Parent = Header,
			})

			self.MainContent = Interface.New("Frame", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.new(1, 0, 0, 0),
				LayoutOrder = 2,
				Parent = Body,
			})

			local Footer = Interface.New("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Size = UDim2.new(1, 0, 0, 42),
				Position = UDim2.fromScale(0, 1),
				BackgroundTransparency = 1,
				Parent = InputSink,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					Padding = UDim.new(0, 8),
				},
				UIPadding = {
					PaddingRight = UDim.new(0, 14),
					PaddingLeft = UDim.new(0, 14),
					PaddingBottom = UDim.new(0, 12),
				},
			})

			local btnIdx = 0
			for key, data in pairs(props.Footer or {}) do
				btnIdx += 1
				local isPrimary = data.Type == "Primary"
				local baseBg = if isPrimary then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(22, 22, 22)
				local txtCol = if isPrimary then Color3.fromRGB(0, 0, 0) else Color3.fromRGB(255, 255, 255)

				local Btn = Interface.New("ImageButton", {
					BackgroundColor3 = baseBg,
					BackgroundTransparency = 0,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.new(0, 0, 1, 0),
					LayoutOrder = data.LayoutOrder or btnIdx,
					UICorner = { CornerRadius = Radius.Control },
					UIStroke = {
						Color = Color3.fromRGB(34, 34, 34),
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					UIPadding = {
						PaddingTop = UDim.new(0, 6),
						PaddingBottom = UDim.new(0, 6),
						PaddingLeft = UDim.new(0, 12),
						PaddingRight = UDim.new(0, 12),
					},
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 6),
					},
					Parent = Footer,
				})
				local BtnIcon = Interface.NewIcon(data.Icon or "", {
					Visible = data.Icon ~= nil,
					IconColor3 = txtCol,
					Size = UDim2.fromOffset(14, 14),
					Parent = Btn,
				})
				local BtnText = Interface.New("TextLabel", {
					TextSize = 14,
					TextColor3 = txtCol,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.new(0, 0, 1, 0),
					Text = data.Text or "",
					LayoutOrder = 1,
					Parent = Btn,
				})

				local Ctrl = { Instance = Btn, Label = BtnText, Icon = BtnIcon, Disabled = false }
				local HoldGrad, HoldTween, Holding = nil, nil, false
				if data.HoldDuration and data.HoldDuration > 0 then
					Btn.AutoButtonColor = false
					local holdCol = if isPrimary
						then Color3.fromRGB(180, 180, 180)
						else Color3.fromRGB(60, 60, 60)
					Btn.BackgroundColor3 = Color3.new(1, 1, 1)
					HoldGrad = Interface.New("UIGradient", {
						Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, holdCol),
							ColorSequenceKeypoint.new(0.5, holdCol),
							ColorSequenceKeypoint.new(0.501, baseBg),
							ColorSequenceKeypoint.new(1, baseBg),
						}),
						Offset = Vector2.new(-0.5, 0),
						Parent = Btn,
					})
				end

				local function CancelHold()
					Holding = false
					if HoldTween then
						HoldTween:Cancel()
						HoldTween = nil
					end
					if HoldGrad then
						HoldGrad.Offset = Vector2.new(-0.5, 0)
					end
				end

				function Ctrl:SetDisabled(disabled: boolean)
					self.Disabled = disabled
					pcall(function()
						Btn.Interactable = not disabled
					end)
					Btn.BackgroundTransparency = if disabled then 0.45 else 0
					BtnText.TextTransparency = if disabled then 0.5 else 0
					Icons.SetProperties(BtnIcon, { IconTransparency = if disabled then 0.5 else 0 })
					if disabled then
						CancelHold()
					end
				end

				if type(key) == "string" then
					self.Buttons[key] = Ctrl
				end
				Ctrl:SetDisabled(data.Disabled == true)

				if data.Action then
					local function Run()
						if Ctrl.Disabled or self.Destroyed then
							return
						end
						if data.Action == "Dismiss" then
							self:Dismiss(self.DismissBehavior)
						else
							data.Action(self)
						end
					end
					if data.HoldDuration and data.HoldDuration > 0 then
						Btn.MouseButton1Down:Connect(function()
							if Ctrl.Disabled or Holding then
								return
							end
							Holding = true
							HoldTween = Services.TweenService:Create(
								HoldGrad,
								TweenInfo.new(data.HoldDuration),
								{ Offset = Vector2.new(0.5, 0) }
							)
							local activeTween = HoldTween
							activeTween.Completed:Once(function(state)
								if
									state ~= Enum.PlaybackState.Completed
									or not Holding
									or HoldTween ~= activeTween
								then
									return
								end
								Holding = false
								HoldTween = nil
								HoldGrad.Offset = Vector2.new(-0.5, 0)
								Run()
							end)
							activeTween:Play()
						end)
						Btn.MouseButton1Up:Connect(CancelHold)
						Btn.MouseLeave:Connect(CancelHold)
					else
						Btn.MouseButton1Click:Connect(Run)
					end
				end
			end

			self.Root = Root
			self.Overlay = Overlay
			self.Container = Container
			Overlay.MouseButton1Click:Connect(function()
				self:Dismiss(self.DismissBehavior)
			end)
			CloseBtn.MouseButton1Click:Connect(function()
				self:Dismiss(self.DismissBehavior)
			end)
			if props.AutoShow ~= false then
				self:Show()
			end
			return self
		end

		function DialogClass:_CancelAnim()
			self.AnimationId += 1
			for _, t in ipairs(self.ActiveTweens) do
				t:Cancel()
			end
			table.clear(self.ActiveTweens)
			return self.AnimationId
		end

		function DialogClass:Show()
			if self.Destroyed or self.IsOpen then
				return
			end
			local id = self:_CancelAnim()
			self.IsOpen = true
			self.Root.Visible = true
			self.Overlay.Active = true
			pcall(function()
				self.Container.Interactable = true
			end)

			self.Container.Position = UDim2.new(0.5, 0, 0.5, 10)
			local backdropTween =
				Services.TweenService:Create(self.Overlay, BackdropTweenInfo, { BackgroundTransparency = 0.25 })
			local opacityTween =
				Services.TweenService:Create(self.Container, DialogTweenInfo, { GroupTransparency = 0 })
			local positionTween = Services.TweenService:Create(
				self.Container,
				DialogTweenInfo,
				{ Position = UDim2.fromScale(0.5, 0.5) }
			)
			local stroke = self.Container:FindFirstChildOfClass("UIStroke")
			self.ActiveTweens = { backdropTween, opacityTween, positionTween }
			if stroke then
				local strokeTween = Services.TweenService:Create(stroke, DialogTweenInfo, { Transparency = 0.88 })
				table.insert(self.ActiveTweens, strokeTween)
				strokeTween:Play()
			end
			positionTween.Completed:Once(function()
				if self.AnimationId == id then
					table.clear(self.ActiveTweens)
				end
			end)
			backdropTween:Play()
			opacityTween:Play()
			positionTween:Play()
		end

		function DialogClass:Dismiss(behavior)
			if self.Destroyed or not self.IsOpen then
				return
			end
			local id = self:_CancelAnim()
			local mode = behavior or self.DismissBehavior
			self.IsOpen = false
			pcall(function()
				self.Container.Interactable = false
			end)

			local backdropTween =
				Services.TweenService:Create(self.Overlay, BackdropTweenInfo, { BackgroundTransparency = 1 })
			local opacityTween =
				Services.TweenService:Create(self.Container, DialogTweenInfo, { GroupTransparency = 1 })
			local positionTween = Services.TweenService:Create(
				self.Container,
				DialogTweenInfo,
				{ Position = UDim2.new(0.5, 0, 0.5, 10) }
			)
			local stroke = self.Container:FindFirstChildOfClass("UIStroke")
			self.ActiveTweens = { backdropTween, opacityTween, positionTween }
			if stroke then
				local strokeTween = Services.TweenService:Create(stroke, DialogTweenInfo, { Transparency = 1 })
				table.insert(self.ActiveTweens, strokeTween)
				strokeTween:Play()
			end
			positionTween.Completed:Once(function(state)
				if state ~= Enum.PlaybackState.Completed or self.AnimationId ~= id or self.IsOpen then
					return
				end
				table.clear(self.ActiveTweens)
				if mode == "Destroy" then
					self:Destroy()
				else
					self.Root.Visible = false
					self.Overlay.Active = false
				end
			end)
			backdropTween:Play()
			opacityTween:Play()
			positionTween:Play()
		end

		function DialogClass:Destroy()
			if self.Destroyed then
				return
			end
			self.Destroyed = true
			self:_CancelAnim()
			self.Root:Destroy()
		end

		return DialogClass
	end

	return CreateDialogFactory
end)()

-- Module/Core/DropdownOverlay.luau
modules["Core/DropdownOverlay"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Icons = Assets.Icons
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]

	local function NormalizeNumberText(Value: string): string
		if Value == "" then
			return ""
		end
		local chars, hasDigits, hasDecimal, signApplied = {}, false, false, false
		for i = 1, #Value do
			local character = Value:sub(i, i)
			local byte = string.byte(character)
			if character == "-" and not signApplied and not hasDigits and not hasDecimal then
				table.insert(chars, character)
				signApplied = true
			elseif character == "." and not hasDecimal then
				table.insert(chars, character)
				hasDecimal = true
				signApplied = true
			elseif byte and byte >= 48 and byte <= 57 then
				table.insert(chars, character)
				hasDigits = true
				signApplied = true
			end
		end
		local normalized = table.concat(chars)
		if normalized == "-" or normalized == "." or normalized == "-." then
			return ""
		end
		return normalized
	end

	local function CreateDropdownOverlay(MainFrame: GuiObject, WindowRadius: UDim)
		local SemiBold = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
		local Medium = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

		local Root = Interface.New("Frame", {
			Name = "DropdownOverlay",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 4000,
			Parent = MainFrame,
		})
		local Backdrop = Interface.New("TextButton", {
			Name = "Backdrop",
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 4000,
			UICorner = { CornerRadius = WindowRadius },
			Parent = Root,
		})
		local Panel = Interface.New("Frame", {
			Name = "Panel",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.58, 0, 0.74, 0),
			BackgroundColor3 = Color3.fromRGB(16, 16, 16),
			BackgroundTransparency = 0.14,
			ZIndex = 4001,
			UISizeConstraint = { MinSize = Vector2.new(250, 210), MaxSize = Vector2.new(420, 360) },
			UICorner = { CornerRadius = Radius.Panel },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = Root,
		})
		local PanelScale = Interface.New("UIScale", { Scale = 0.95, Parent = Panel })

		local Header = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 38),
			ZIndex = 4002,
			UIPadding = { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 10) },
			Parent = Panel,
		})
		Interface.New("Frame", {
			Position = UDim2.fromOffset(0, 38),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.91,
			ZIndex = 4002,
			Parent = Panel,
		})
		local TitleLabel = Interface.New("TextLabel", {
			Text = "Pick an Option",
			TextSize = 14,
			FontFace = SemiBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, -34, 1, 0),
			ZIndex = 4003,
			Parent = Header,
		})
		local CloseBtn = Interface.New("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.95,
			Text = "",
			ZIndex = 4003,
			UICorner = { CornerRadius = UDim.new(0, 7) },
			Parent = Header,
		})
		Interface.NewIcon("x", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(14, 14),
			IconTransparency = 0.25,
			ZIndex = 4004,
			Parent = CloseBtn,
		})

		local SearchWrap = Interface.New("Frame", {
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.2,
			Position = UDim2.fromOffset(10, 46),
			Size = UDim2.new(1, -20, 0, 30),
			ZIndex = 4002,
			UICorner = { CornerRadius = UDim.new(0, 8) },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.89,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
			Parent = Panel,
		})
		Interface.NewIcon("search", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(13, 13),
			IconTransparency = 0.45,
			ZIndex = 4003,
			Parent = SearchWrap,
		})
		local SearchBox = Interface.New("TextBox", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(20, 0),
			Size = UDim2.new(1, -20, 1, 0),
			Text = "",
			PlaceholderText = "Search…",
			PlaceholderColor3 = Color3.fromRGB(120, 120, 120),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			ZIndex = 4003,
			Parent = SearchWrap,
		})

		local List = Interface.New("ScrollingFrame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(10, 84),
			Size = UDim2.new(1, -13, 1, -94),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollBarThickness = 0,
			ScrollBarImageTransparency = 1,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ZIndex = 4002,
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 4) },
			UIPadding = { PaddingRight = UDim.new(0, 7), PaddingBottom = UDim.new(0, 4) },
			Parent = Panel,
		})

		local Overlay = { IsOpen = false, Panel = Panel }
		local ActiveRefresh: (() -> ())? = nil
		local ActiveRows: { { Frame: TextButton, Label: string, Refresh: () -> () } } = {}

		function Overlay:Close()
			if not self.IsOpen then
				return
			end
			self.IsOpen = false
			ActiveRefresh = nil
			Services.TweenService
				:Create(Backdrop, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
				:Play()
			Services.TweenService
				:Create(PanelScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { Scale = 0.95 })
				:Play()
			task.delay(0.16, function()
				if not self.IsOpen then
					Root.Visible = false
				end
			end)
		end

		Backdrop.MouseButton1Click:Connect(function()
			Overlay:Close()
		end)
		CloseBtn.MouseButton1Click:Connect(function()
			Overlay:Close()
		end)

		SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
			local query = SearchBox.Text:lower()
			for _, row in ipairs(ActiveRows) do
				row.Frame.Visible = (query == "" or row.Label:lower():find(query, 1, true) ~= nil)
			end
		end)

		function Overlay:Open(cfg: {
			Title: string,
			Multi: boolean,
			Searchable: boolean,
			SearchPlaceholder: string?,
			Items: { { Text: string, Value: any, Icon: string? } },
			IsSelected: (any) -> boolean,
			OnSelect: (any) -> (),
		})
			for _, child in ipairs(List:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			table.clear(ActiveRows)

			TitleLabel.Text = cfg.Title
			local showSearch = cfg.Searchable ~= false
			SearchWrap.Visible = showSearch
			SearchBox.PlaceholderText = cfg.SearchPlaceholder or "Search…"
			SearchBox.Text = ""
			List.Position = if showSearch then UDim2.fromOffset(10, 84) else UDim2.fromOffset(10, 46)
			List.Size = if showSearch then UDim2.new(1, -13, 1, -94) else UDim2.new(1, -13, 1, -56)
			List.CanvasPosition = Vector2.zero

			local function RefreshAll()
				for _, row in ipairs(ActiveRows) do
					row.Refresh()
				end
			end
			ActiveRefresh = RefreshAll

			for idx, item in ipairs(cfg.Items) do
				local RowBtn = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.96,
					Size = UDim2.new(1, 0, 0, 32),
					Text = "",
					LayoutOrder = idx,
					ZIndex = 4003,
					UICorner = { CornerRadius = UDim.new(0, 8) },
					UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
					Parent = List,
				})
				local leftOffset = 0
				if item.Icon and item.Icon ~= "" then
					Interface.NewIcon(NormalizeIcon(item.Icon), {
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.fromScale(0, 0.5),
						Size = UDim2.fromOffset(14, 14),
						IconTransparency = 0.2,
						ZIndex = 4004,
						Parent = RowBtn,
					})
					leftOffset = 22
				end
				local RowLbl = Interface.New("TextLabel", {
					Text = item.Text,
					TextSize = 13,
					FontFace = Medium,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.fromOffset(leftOffset, 0),
					Size = UDim2.new(1, -(leftOffset + 22), 1, 0),
					ZIndex = 4004,
					Parent = RowBtn,
				})
				local Check = Interface.NewIcon("check", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.fromScale(1, 0.5),
					Size = UDim2.fromOffset(14, 14),
					IconTransparency = 1,
					ZIndex = 4004,
					Parent = RowBtn,
				})

				local function Refresh()
					local selected = cfg.IsSelected(item.Value)
					RowBtn.BackgroundTransparency = if selected then 0.9 else 0.965
					RowLbl.TextTransparency = if selected then 0 else 0.35
					Icons.SetProperties(Check, { IconTransparency = if selected then 0.05 else 1 })
				end
				Refresh()

				RowBtn.MouseEnter:Connect(function()
					Services.TweenService
						:Create(RowBtn, DefaultTweenInfo, { BackgroundTransparency = 0.87 })
						:Play()
				end)
				RowBtn.MouseLeave:Connect(function()
					local selected = cfg.IsSelected(item.Value)
					Services.TweenService
						:Create(
							RowBtn,
							DefaultTweenInfo,
							{ BackgroundTransparency = if selected then 0.9 else 0.965 }
						)
						:Play()
				end)
				RowBtn.MouseButton1Click:Connect(function()
					if not cfg.Multi then
						Overlay:Close()
					end
					local ok, err = pcall(cfg.OnSelect, item.Value)
					if not ok then
						warn("[StealthxUI Dropdown] Callback error:", err)
					end
					if cfg.Multi then
						RefreshAll()
					end
				end)

				table.insert(ActiveRows, { Frame = RowBtn, Label = item.Text, Refresh = Refresh })
			end

			self.IsOpen = true
			Root.Visible = true
			Backdrop.BackgroundTransparency = 1
			PanelScale.Scale = 0.95
			Services.TweenService
				:Create(Backdrop, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.45 })
				:Play()
			Services.TweenService
				:Create(
					PanelScale,
					TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Scale = 1 }
				)
				:Play()
		end

		return Overlay
	end

	return {
		NormalizeNumberText = NormalizeNumberText,
		CreateDropdownOverlay = CreateDropdownOverlay,
	}
end)()

-- Module/Core/Language.luau
modules["Core/Language"] = (function()
	local Assets = modules["Core/Assets"]
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]

	-- Keep source strings separate from rendered text. Only explicit UI labels participate.
	local function CreateLanguageController(store)
		local api = {}
		local bindings, languages, order = {}, {}, {}
		local current, button, menu
		local preferred = store:Get("__StealthxLanguage", nil)

		function api.Translate(source)
			local active = languages[current]
			return (active and active.Texts[source]) or source
		end

		local function render(label, entry)
			entry.rendered = api.Translate(entry.source)
			if label.Text ~= entry.rendered then
				label.Text = entry.rendered
			end
		end

		function api.New(class, props)
			local label = Interface.New(class, props)
			local entry = { source = label.Text }
			bindings[label] = entry
			render(label, entry)
			-- Existing setters and direct label updates supply new source text.
			label:GetPropertyChangedSignal("Text"):Connect(function()
				if label.Text ~= entry.rendered then
					entry.source = label.Text
					render(label, entry)
				end
			end)
			label.Destroying:Connect(function()
				bindings[label] = nil
			end)
			return label
		end

		local observers = {}
		function api.Watch(owner, callback)
			observers[owner] = callback
			owner.Destroying:Connect(function()
				observers[owner] = nil
			end)
			callback()
		end

		function api.Install(window, parent, context, titleHolder, createTopButton)
			local globe, custom, displayed
			local function isEmoji(value)
				return type(value) == "string" and value:find("[\128-\255]") ~= nil
			end

			local function updateIcon()
				local value = languages[current].Icon
				if value == displayed then
					return
				end
				if custom then
					custom:Destroy()
					custom = nil
				end
				displayed = value
				if isEmoji(value) then
					custom = Interface.New("TextLabel", {
						Name = "LanguageEmoji",
						Text = value,
						TextSize = 18,
						BackgroundTransparency = 1,
						TextColor3 = Color3.new(1, 1, 1),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(24, 24),
						Parent = button,
					})
				elseif value and value ~= "" and value ~= "globe" then
					custom = Interface.NewIcon(NormalizeIcon(value), {
						Name = "LanguageIcon",
						Size = UDim2.fromScale(1, 1),
						IconTransparency = 0.12,
						Parent = button,
					})
					if custom:IsA("ImageLabel") and custom.Image == "" then
						custom:Destroy()
						custom = nil
					end
				end
				globe.Visible = custom == nil
			end

			local function refresh()
				updateIcon()
				for _, callback in pairs(observers) do
					callback()
				end
				for label, entry in pairs(bindings) do
					if label.Text ~= entry.rendered then
						entry.source = label.Text
					end
					render(label, entry)
				end
			end

			function window:GetLanguage()
				return current
			end
			function window:Translate(source: string)
				return api.Translate(source)
			end
			function window:SetLanguage(code: string)
				if not languages[code] then
					return false
				end
				current, preferred = code, code
				store:Set("__StealthxLanguage", code)
				menu.Close()
				refresh()
				return true
			end

			function window:AddLanguage(code: string, options)
				assert(type(code) == "string" and code ~= "", "Expected language code")
				assert(
					type(options) == "table" and type(options.Texts or {}) == "table",
					"Expected language options"
				)
				assert(
					options.Icon == nil or type(options.Icon) == "string" or type(options.Icon) == "number",
					"Expected emoji, icon name or asset ID"
				)
				local texts = options.Texts or {}
				for key, value in pairs(texts) do
					assert(type(key) == "string" and type(value) == "string", "Translations must be strings")
				end
				if not languages[code] then
					table.insert(order, code)
				end
				languages[code] = { Name = tostring(options.Name or code), Texts = texts, Icon = options.Icon }
				if not button then
					button, globe = createTopButton("globe", -11)
					button.Name = "LanguageDropdown"
					local layout = parent:FindFirstChildOfClass("UIListLayout")
					local function resize()
						local scale = context.GetDPIScale()
						local width = layout.AbsoluteContentSize.X / math.max(0.1, scale)
						titleHolder.Size = UDim2.new(1, -math.max(245, math.ceil(width) + 60), 0, 22)
					end
					layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resize)
					resize()
					menu = context:Create(button, {}, false, { MaxHeight = 220, MinWidth = 175 })
					button.MouseButton1Click:Connect(menu.Toggle)
					window:OnUnload(function()
						menu.Close()
						menu:SetOptions({})
						table.clear(bindings)
						table.clear(observers)
					end)
				end
				local items = {}
				for _, id in ipairs(order) do
					table.insert(items, {
						Text = function()
							local lang = languages[id]
							local prefix = if isEmoji(lang.Icon) then lang.Icon .. "  " else ""
							return prefix .. lang.Name .. (if current == id then "  ✓" else "")
						end,
						Callback = function()
							window:SetLanguage(id)
						end,
					})
				end
				menu.Close()
				menu:SetOptions(items)
				if not current or preferred == code or (options.Default and not languages[preferred]) then
					current = code
				end
				refresh()
				return self
			end
		end
		return api
	end

	return CreateLanguageController
end)()

-- Module/Core/Announcements.luau
modules["Core/Announcements"] = (function()
	local Host = modules["Core/Host"]
	local copyToClipboard = Host.copyToClipboard
	local SafeHttpGet = Host.SafeHttpGet
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local ResolveAsset = Assets.ResolveAsset
	local Interface = modules["Core/Interface"]
	local Notifications = modules["Core/Notifications"]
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
end)()

-- Module/Controls/Layout.luau
modules["Controls/Layout"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Radius = Runtime.Radius
	local Interface = modules["Core/Interface"]
	local Input = modules["Core/Input"]
	local InputUtils = Input.InputUtils

	return function(Section, context)
		local GetElementSpacing = context.GetElementSpacing
		local TrackSpacingLayout = context.TrackSpacingLayout

		function Section:AddHStack(Options: { Padding: number?, EqualWidth: boolean?, EqualHeight: boolean? }?)
			Options = Options or {}
			local useGlobal = Options.Padding == nil
			local pad = if useGlobal and GetElementSpacing then GetElementSpacing() else (Options.Padding or 6)
			local equalWidth = Options.EqualWidth ~= false
			local equalHeight = Options.EqualHeight ~= false

			local ListLayout = Interface.New("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				Padding = UDim.new(0, pad),
			})
			local Stack = Interface.New("Frame", {
				Name = "HStack",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Parent = self.Parent,
			})
			ListLayout.Parent = Stack

			local function getEffectiveScale(): number
				local current: Instance? = Stack
				local total = 1
				while current do
					local uiScale = current:FindFirstChildOfClass("UIScale")
					if uiScale and uiScale.Scale > 0 then
						total *= uiScale.Scale
					end
					current = current.Parent
				end
				return math.max(0.1, total)
			end

			local function measureNaturalHeight(child: GuiObject, scale: number): number
				local fixedAttr = tonumber(child:GetAttribute("_FixedHeight"))
				if child.AutomaticSize == Enum.AutomaticSize.None then
					return fixedAttr or child.Size.Y.Offset
				end
				local padding = child:FindFirstChildOfClass("UIPadding")
				local padY = if padding then (padding.PaddingTop.Offset + padding.PaddingBottom.Offset) else 0
				local innerList = child:FindFirstChildOfClass("UIListLayout")
				if innerList and innerList.FillDirection == Enum.FillDirection.Vertical then
					local contentH = innerList.AbsoluteContentSize.Y / scale
					if contentH > 0 then
						return math.ceil(contentH + padY)
					end
				end
				local leftGroup = child:FindFirstChild("LeftGroup")
				if leftGroup and leftGroup:IsA("GuiObject") and leftGroup.Visible then
					local leftHeight = leftGroup.AbsoluteSize.Y / scale
					if leftHeight > 0 then
						return math.ceil(leftHeight + padY)
					end
				end
				return math.ceil(child.AbsoluteSize.Y / scale)
			end

			local syncingHeight = false
			local function SyncHeights()
				if not equalHeight or syncingHeight then
					return
				end
				syncingHeight = true
				local scale = getEffectiveScale()
				local items = {}
				local maxHeight = 0
				for _, child in ipairs(Stack:GetChildren()) do
					if child:IsA("GuiObject") and child.Visible then
						table.insert(items, child)
						local childHeight = measureNaturalHeight(child, scale)
						if childHeight > maxHeight then
							maxHeight = childHeight
						end
					end
				end
				if #items > 1 and maxHeight > 0 then
					for _, child in ipairs(items) do
						if child.Size.Y.Offset ~= maxHeight then
							child.Size = UDim2.new(child.Size.X.Scale, child.Size.X.Offset, 0, maxHeight)
						end
					end
				elseif #items == 1 then
					local child = items[1]
					local targetY = if child.AutomaticSize == Enum.AutomaticSize.None
						then (tonumber(child:GetAttribute("_FixedHeight")) or 40)
						else 0
					if child.Size.Y.Offset ~= targetY then
						child.Size = UDim2.new(child.Size.X.Scale, child.Size.X.Offset, 0, targetY)
					end
				end
				syncingHeight = false
			end

			local heightQueued = false
			local function ScheduleSyncHeights()
				if not equalHeight or heightQueued then
					return
				end
				heightQueued = true
				task.defer(function()
					if InputUtils.IsResizing() then
						task.delay(0.12, function()
							heightQueued = false
							ScheduleSyncHeights()
						end)
						return
					end
					heightQueued = false
					SyncHeights()
				end)
			end

			local function Reflow()
				if equalWidth then
					local curPad = ListLayout.Padding.Offset
					local items = {}
					for _, child in ipairs(Stack:GetChildren()) do
						if child:IsA("GuiObject") and child.Visible then
							table.insert(items, child)
						end
					end
					local count = #items
					if count > 0 then
						local totalGap = curPad * (count - 1)
						local perGap = totalGap / count
						for _, child in ipairs(items) do
							child.Size =
								UDim2.new(1 / count, -math.ceil(perGap), child.Size.Y.Scale, child.Size.Y.Offset)
						end
					end
				end
				ScheduleSyncHeights()
			end

			if useGlobal and TrackSpacingLayout then
				TrackSpacingLayout(ListLayout, Reflow)
			end
			Stack.ChildAdded:Connect(function(child)
				if equalHeight and child:IsA("GuiObject") then
					child:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleSyncHeights)
					child:GetPropertyChangedSignal("Visible"):Connect(Reflow)
					local innerLayout = child:FindFirstChildOfClass("UIListLayout")
					if innerLayout then
						innerLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(ScheduleSyncHeights)
					end
				end
				task.defer(Reflow)
			end)
			Stack.ChildRemoved:Connect(function()
				task.defer(Reflow)
			end)
			Stack:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleSyncHeights)

			return Section.new(Stack, self.Prefix, self.Meta)
		end
		Section.AddGroup = Section.AddHStack
		Section.Group = Section.AddHStack

		function Section:AddVStack(Options: { Padding: number?, Box: boolean? }?)
			Options = Options or {}
			local isBoxed = Options.Box == true
			local useGlobal = Options.Padding == nil
			local pad = if useGlobal and GetElementSpacing then GetElementSpacing() else (Options.Padding or 6)
			local ListLayout = Interface.New("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				Padding = UDim.new(0, pad),
			})
			local Stack = Interface.New("Frame", {
				Name = "VStack",
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = if isBoxed then 0.965 else 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Parent = self.Parent,
			})
			ListLayout.Parent = Stack
			if useGlobal and TrackSpacingLayout then
				TrackSpacingLayout(ListLayout)
			end
			if isBoxed then
				Interface.New("UICorner", { CornerRadius = Radius.Control, Parent = Stack })
				Interface.New("UIStroke", {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Parent = Stack,
				})
				Interface.New("UIPadding", {
					PaddingLeft = UDim.new(0, 8),
					PaddingRight = UDim.new(0, 8),
					PaddingTop = UDim.new(0, 8),
					PaddingBottom = UDim.new(0, 8),
					Parent = Stack,
				})
			end
			return Section.new(Stack, self.Prefix, self.Meta)
		end
	end
end)()

-- Module/Controls/Text.luau
modules["Controls/Text"] = (function()
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local CreateElementCard = context.CreateElementCard
		local MediumInter = context.MediumInter

		function Section:AddLabel(Text: string, TextSize: number?)
			local label = Language.New("TextLabel", {
				Text = Text,
				TextSize = TextSize or 14,
				TextColor3 = Color3.fromRGB(210, 210, 210),
				Size = UDim2.new(1, 0, 0, 18),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Parent = self.Parent,
			})
			return AttachElementHelpers({
				Instance = label,
				SetText = function(_, newText: string)
					label.Text = newText
				end,
			}, label)
		end

		function Section:AddParagraph(Options: {
			Title: string,
			Content: string?,
			Desc: string?,
			Icon: (string | number)?,
			IconSize: number?,
		})
			local descText = Options.Content or Options.Desc or ""
			local Wrap, TitleLabel, ContentLbl = CreateElementCard(self.Parent, {
				Title = Options.Title,
				Desc = descText,
				Icon = Options.Icon,
				IconSize = Options.IconSize or 28,
				IconAlign = Enum.VerticalAlignment.Top,
				Clickable = false,
			})
			self:_IndexSearch(Options.Title, Wrap)
			return AttachElementHelpers({
				Instance = Wrap,
				SetTitle = function(_, t: string)
					if TitleLabel then
						TitleLabel.Text = t
					end
				end,
				SetContent = function(_, c: string)
					if ContentLbl then
						ContentLbl.Text = c
					end
				end,
				SetDesc = function(_, c: string)
					if ContentLbl then
						ContentLbl.Text = c
					end
				end,
			}, Wrap, Options)
		end

		function Section:AddDivider(Text: string?)
			local Holder = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, if Text and Text ~= "" then 20 else 8),
				Parent = self.Parent,
			})
			if Text and Text ~= "" then
				local LeftLine = Interface.New("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = UDim2.new(0.5, -36, 0, 1),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.9,
					Parent = Holder,
				})
				local RightLine = Interface.New("Frame", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.fromScale(1, 0.5),
					Size = UDim2.new(0.5, -36, 0, 1),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.9,
					Parent = Holder,
				})
				local Label = Language.New("TextLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					BackgroundTransparency = 1,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 16),
					Text = Text,
					TextSize = 11,
					FontFace = MediumInter,
					TextColor3 = Color3.new(1, 1, 1),
					TextTransparency = 0.5,
					ZIndex = 2,
					Parent = Holder,
				})
				Label:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
					local half = math.ceil(Label.AbsoluteSize.X / 2) + 8
					LeftLine.Size = UDim2.new(0.5, -half, 0, 1)
					RightLine.Size = UDim2.new(0.5, -half, 0, 1)
				end)
			else
				Interface.New("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = UDim2.new(1, 0, 0, 1),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.9,
					Parent = Holder,
				})
			end
			return Holder
		end

		function Section:AddSpacer(Height: number?)
			return Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, Height or 6),
				Parent = self.Parent,
			})
		end
	end
end)()

-- Module/Controls/Button.luau
modules["Controls/Button"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Assets = modules["Core/Assets"]
	local Icons = Assets.Icons
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local AttachElementHelpers = context.AttachElementHelpers
		local CreateElementCard = context.CreateElementCard

		function Section:AddButton(
			TextOrOptions: string | {
				Title: string?,
				Text: string?,
				Desc: string?,
				Icon: (string | number)?,
				Callback: (() -> ())?,
			},
			Callback: (() -> ())?,
			TextSize: number?
		)
			local buttonTitle, buttonDescription, buttonIcon, onClick
			if type(TextOrOptions) == "table" then
				buttonTitle = TextOrOptions.Title or TextOrOptions.Text or "Button"
				buttonDescription = TextOrOptions.Desc
				buttonIcon = TextOrOptions.Icon
				onClick = TextOrOptions.Callback or Callback
			else
				buttonTitle = TextOrOptions
				onClick = Callback
			end

			local Button, TitleLabel = CreateElementCard(self.Parent, {
				Title = buttonTitle,
				Desc = buttonDescription,
				Icon = buttonIcon,
				Clickable = true,
				RightReserve = 24,
			})
			if TextSize and TitleLabel then
				TitleLabel.TextSize = TextSize
			end

			local ActionIcon = Interface.NewIcon("mouse-pointer-click", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(15, 15),
				IconTransparency = 0.45,
				Parent = Button,
			})

			Button.MouseEnter:Connect(function()
				Services.TweenService
					:Create(
						ActionIcon,
						DefaultTweenInfo,
						Icons.ResolveProperties(ActionIcon.ClassName, { IconTransparency = 0.1 })
					)
					:Play()
			end)
			Button.MouseLeave:Connect(function()
				Services.TweenService
					:Create(
						ActionIcon,
						DefaultTweenInfo,
						Icons.ResolveProperties(ActionIcon.ClassName, { IconTransparency = 0.45 })
					)
					:Play()
			end)
			local ButtonAPI: any = { Instance = Button, Frame = Button, Loading = false }
			local savedTitle = buttonTitle
			local rotationConnection: RBXScriptConnection? = nil
			function ButtonAPI:SetLoading(isLoading: boolean, loadingText: string?)
				ButtonAPI.Loading = isLoading == true
				if rotationConnection then
					rotationConnection:Disconnect()
					rotationConnection = nil
				end
				if ButtonAPI.Loading then
					if TitleLabel then
						TitleLabel.Text = loadingText or "Loading…"
					end
					ActionIcon = Interface.SetIcon(ActionIcon, "loader")
					ActionIcon.Rotation = 0
					rotationConnection = Services.RunService.RenderStepped:Connect(function(dt)
						if ActionIcon and ActionIcon.Parent then
							ActionIcon.Rotation = (ActionIcon.Rotation + dt * 360) % 360
						elseif rotationConnection then
							rotationConnection:Disconnect()
							rotationConnection = nil
						end
					end)
				else
					if TitleLabel then
						TitleLabel.Text = savedTitle
					end
					ActionIcon = Interface.SetIcon(ActionIcon, "mouse-pointer-click")
					ActionIcon.Rotation = 0
				end
				return self
			end
			function ButtonAPI:SetTitle(newTitle: string)
				savedTitle = tostring(newTitle or "")
				if not ButtonAPI.Loading and TitleLabel then
					TitleLabel.Text = savedTitle
				end
				return self
			end
			Button.AncestryChanged:Connect(function(_, parent)
				if not parent and rotationConnection then
					rotationConnection:Disconnect()
					rotationConnection = nil
				end
			end)
			AttachElementHelpers(ButtonAPI, Button, if type(TextOrOptions) == "table" then TextOrOptions else nil)
			Button.MouseButton1Click:Connect(function()
				if ButtonAPI.Locked or ButtonAPI.Loading then
					return
				end
				if onClick then
					onClick()
				end
			end)
			setmetatable(ButtonAPI, {
				__index = function(_, key)
					local val = (Button :: any)[key]
					if type(val) == "function" then
						return function(_, ...)
							return val(Button, ...)
						end
					end
					return val
				end,
				__newindex = function(t, key, value)
					if rawget(t, key) ~= nil or key == "Locked" then
						rawset(t, key, value)
					else
						(Button :: any)[key] = value
					end
				end,
			})
			self:_IndexSearch(buttonTitle, Button)
			return ButtonAPI
		end
		Section.CreateButton = Section.AddButton
	end
end)()

-- Module/Controls/Toggle.luau
modules["Controls/Toggle"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Icons = Assets.Icons
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags
		local AttachElementHelpers = context.AttachElementHelpers
		local CreateElementCard = context.CreateElementCard

		function Section:AddToggle(
			flagName: string,
			Options: {
				Text: string?,
				Title: string?,
				Desc: string?,
				Icon: (string | number)?,
				Type: ("Toggle" | "Checkbox")?,
				Default: boolean?,
				Transient: boolean?,
				Risky: boolean?,
				PreSetCallback: ((boolean) -> boolean?)?,
				Callback: ((boolean) -> ())?,
			}
		)
			if Options.Type == "Checkbox" then
				return self:AddCheckbox(flagName, Options)
			end
			local flagKey = self.Prefix .. flagName
			local labelText = Options.Text or Options.Title or "Toggle"
			local Toggle = {
				Type = "Toggle",
				Idx = flagKey,
				Default = Options.Default or false,
				Value = if Options.Transient
					then Options.Default == true
					else ConfigStore:Get(flagKey, Options.Default or false),
				Risky = Options.Risky or false,
			}

			local UI, _, DescLabel = CreateElementCard(self.Parent, {
				Title = labelText,
				Desc = Options.Desc,
				Icon = Options.Icon,
				TitleColor = if Toggle.Risky then Color3.fromRGB(255, 145, 50) else Color3.new(1, 1, 1),
				Clickable = true,
				RightReserve = 46,
			})

			local OnColor = Color3.fromRGB(52, 199, 89)
			local OffColor = Color3.fromRGB(36, 36, 36)
			local KnobOnColor = Color3.new(1, 1, 1)
			local KnobOffColor = Color3.fromRGB(180, 180, 180)
			local Track = Interface.New("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(38, 22),
				BackgroundColor3 = OffColor,
				UICorner = { CornerRadius = Radius.Pill },
				Parent = UI,
			})
			local TrackStroke = Interface.New("UIStroke", {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.8,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = Track,
			})
			local Knob = Interface.New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = KnobOffColor,
				Size = UDim2.fromOffset(16, 16),
				UICorner = { CornerRadius = Radius.Pill },
				Parent = Track,
			})

			local function UpdateVisual(instant: boolean?)
				local color = if Toggle.Value then OnColor else OffColor
				local trackTransparency = if Toggle.Value then 0 else 0.15
				local strokeTransparency = if Toggle.Value then 1 else 0.8
				local knobColor = if Toggle.Value then KnobOnColor else KnobOffColor
				local position = if Toggle.Value then UDim2.new(1, -11, 0.5, 0) else UDim2.new(0, 11, 0.5, 0)
				local size = if Toggle.Value then UDim2.fromOffset(18, 18) else UDim2.fromOffset(16, 16)
				if instant then
					Track.BackgroundColor3 = color
					Track.BackgroundTransparency = trackTransparency
					TrackStroke.Transparency = strokeTransparency
					Knob.BackgroundColor3 = knobColor
					Knob.Position = position
					Knob.Size = size
					return
				end
				Services.TweenService
					:Create(
						Track,
						DefaultTweenInfo,
						{ BackgroundColor3 = color, BackgroundTransparency = trackTransparency }
					)
					:Play()
				Services.TweenService
					:Create(TrackStroke, DefaultTweenInfo, { Transparency = strokeTransparency })
					:Play()
				Services.TweenService
					:Create(
						Knob,
						DefaultTweenInfo,
						{ BackgroundColor3 = knobColor, Position = position, Size = size }
					)
					:Play()
			end

			function Toggle:SetValue(newValue: boolean)
				if Options.PreSetCallback and Options.PreSetCallback(newValue) == false then
					return
				end
				if not Options.Transient then
					ConfigStore:Set(flagKey, newValue)
				end
				Toggle.Value = newValue
				UpdateVisual()
				if Options.Callback then
					Options.Callback(Toggle.Value)
				end
			end
			function Toggle:SetDesc(text: string)
				if DescLabel then
					DescLabel.Text = text
				end
			end
			function Toggle:Reset()
				Toggle:SetValue(Toggle.Default)
			end
			function Toggle:Serialize()
				return Toggle.Value
			end
			function Toggle:Deserialize(v)
				if type(v) == "boolean" then
					Toggle:SetValue(v)
				end
			end

			AttachElementHelpers(Toggle, UI, Options)
			UI.MouseButton1Click:Connect(function()
				if Toggle.Locked then
					return
				end
				Toggle:SetValue(not Toggle.Value)
			end)
			UpdateVisual(true)
			if not Options.Transient then
				Flags[flagKey] = Toggle
			end
			self:_IndexSearch(labelText, UI)
			return Toggle
		end
		function Section:AddCheckbox(
			flagName: string,
			Options: {
				Text: string?,
				Title: string?,
				Desc: string?,
				Icon: (string | number)?,
				Type: ("Toggle" | "Checkbox")?,
				Default: boolean?,
				Risky: boolean?,
				PreSetCallback: ((boolean) -> boolean?)?,
				Callback: ((boolean) -> ())?,
			}
		)
			local flagKey = self.Prefix .. flagName
			local labelText = Options.Text or Options.Title or "Checkbox"
			local Checkbox = {
				Type = "Checkbox",
				Idx = flagKey,
				Default = Options.Default or false,
				Value = ConfigStore:Get(flagKey, Options.Default or false),
				Risky = Options.Risky or false,
			}

			local UI = CreateElementCard(self.Parent, {
				Title = labelText,
				Desc = Options.Desc,
				Icon = Options.Icon,
				TitleColor = if Checkbox.Risky then Color3.fromRGB(255, 145, 50) else Color3.new(1, 1, 1),
				Clickable = true,
				RightReserve = 30,
			})

			local OnColor = Color3.fromRGB(240, 240, 240)
			local OffColor = Color3.fromRGB(18, 18, 18)
			local Box = Interface.New("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(20, 20),
				BackgroundColor3 = OffColor,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				Parent = UI,
			})
			local BoxStroke = Interface.New("UIStroke", {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.8,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = Box,
			})
			local CheckIcon = Interface.NewIcon("check", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(13, 13),
				IconColor3 = Color3.fromRGB(12, 12, 12),
				IconTransparency = 1,
				Parent = Box,
			})

			local function UpdateVisual(instant: boolean?)
				local color = if Checkbox.Value then OnColor else OffColor
				local boxTransparency = if Checkbox.Value then 0 else 0.72
				local strokeTransparency = if Checkbox.Value then 0.2 else 0.8
				local iconTransparency = if Checkbox.Value then 0 else 1
				local iconSize = if Checkbox.Value then UDim2.fromOffset(13, 13) else UDim2.fromOffset(8, 8)
				if instant then
					Box.BackgroundColor3 = color
					Box.BackgroundTransparency = boxTransparency
					BoxStroke.Transparency = strokeTransparency
					Icons.SetProperties(CheckIcon, { IconTransparency = iconTransparency })
					CheckIcon.Size = iconSize
					return
				end
				Services.TweenService
					:Create(
						Box,
						DefaultTweenInfo,
						{ BackgroundColor3 = color, BackgroundTransparency = boxTransparency }
					)
					:Play()
				Services.TweenService
					:Create(BoxStroke, DefaultTweenInfo, { Transparency = strokeTransparency })
					:Play()
				local iconProps =
					Icons.ResolveProperties(CheckIcon.ClassName, { IconTransparency = iconTransparency })
				iconProps.Size = iconSize
				Services.TweenService:Create(CheckIcon, DefaultTweenInfo, iconProps):Play()
			end

			function Checkbox:SetValue(newValue: boolean)
				if Options.PreSetCallback and Options.PreSetCallback(newValue) == false then
					return
				end
				ConfigStore:Set(flagKey, newValue)
				Checkbox.Value = newValue
				UpdateVisual()
				if Options.Callback then
					Options.Callback(Checkbox.Value)
				end
			end
			function Checkbox:Reset()
				Checkbox:SetValue(Checkbox.Default)
			end
			function Checkbox:Serialize()
				return Checkbox.Value
			end
			function Checkbox:Deserialize(v)
				if type(v) == "boolean" then
					Checkbox:SetValue(v)
				end
			end

			AttachElementHelpers(Checkbox, UI, Options)
			UI.MouseButton1Click:Connect(function()
				if Checkbox.Locked then
					return
				end
				Checkbox:SetValue(not Checkbox.Value)
			end)
			UpdateVisual(true)
			Flags[flagKey] = Checkbox
			self:_IndexSearch(labelText, UI)
			return Checkbox
		end
		Section.CreateCheckbox = Section.AddCheckbox
	end
end)()

-- Module/Controls/Media.luau
modules["Controls/Media"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddProgressBar(
			flagName: string,
			Options: {
				Text: string?,
				Title: string?,
				Desc: string?,
				Icon: (string | number)?,
				Min: number?,
				Max: number?,
				Default: number?,
				Value: number?,
				Suffix: string?,
				ShowPercentage: boolean?,
				Color: Color3?,
			}
		)
			local labelText = Options.Text or Options.Title or "Progress"
			local Min = Options.Min or 0
			local Max = Options.Max or 100
			local Suffix = Options.Suffix
			local ShowPct = Options.ShowPercentage ~= false
			local initialValue = math.clamp(Options.Value or Options.Default or Min, Min, Max)

			local Bar = {
				Type = "ProgressBar",
				Idx = self.Prefix .. flagName,
				Min = Min,
				Max = Max,
				Value = initialValue,
			}

			local Container = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.955,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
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
					PaddingTop = UDim.new(0, 9),
					PaddingBottom = UDim.new(0, 10),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 8) },
				Parent = self.Parent,
			})

			local Header = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				Parent = Container,
			})
			local TitleStack = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -72, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = Header,
			})
			local TitleLabel = Language.New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = labelText,
				TextSize = 14,
				FontFace = SemiBoldInter,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = TitleStack,
			})
			local DescriptionLabel
			if Options.Desc and Options.Desc ~= "" then
				DescriptionLabel = Language.New("TextLabel", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Text = Options.Desc,
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.45,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = TitleStack,
				})
			end
			local ValueLabel = Interface.New("TextLabel", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, 68, 0, 18),
				Text = "",
				TextSize = 13,
				FontFace = MediumInter,
				TextTransparency = 0.3,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = Header,
			})

			local Track = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.86,
				Size = UDim2.new(1, 0, 0, 6),
				LayoutOrder = 2,
				UICorner = { CornerRadius = Radius.Pill },
				Parent = Container,
			})
			local Fill = Interface.New("Frame", {
				BackgroundColor3 = Options.Color or Color3.fromRGB(240, 240, 240),
				Size = UDim2.fromScale(0, 1),
				UICorner = { CornerRadius = Radius.Pill },
				Parent = Track,
			})

			local function Render(instant: boolean?)
				local fraction = if Bar.Max == Bar.Min
					then 0
					else math.clamp((Bar.Value - Bar.Min) / (Bar.Max - Bar.Min), 0, 1)
				if Suffix ~= nil then
					ValueLabel.Text = tostring(Bar.Value) .. Suffix
				elseif ShowPct then
					ValueLabel.Text = string.format("%d%%", math.floor(fraction * 100 + 0.5))
				else
					ValueLabel.Text = string.format("%s / %s", tostring(Bar.Value), tostring(Bar.Max))
				end
				if instant then
					Fill.Size = UDim2.fromScale(fraction, 1)
				else
					Services.TweenService
						:Create(Fill, DefaultTweenInfo, { Size = UDim2.fromScale(fraction, 1) })
						:Play()
				end
			end

			function Bar:SetValue(v: number)
				Bar.Value = math.clamp(v, Bar.Min, Bar.Max)
				Render(false)
			end
			function Bar:SetMax(m: number)
				Bar.Max = m
				Bar.Value = math.clamp(Bar.Value, Bar.Min, Bar.Max)
				Render(false)
			end
			function Bar:SetTitle(t: string)
				TitleLabel.Text = t
			end
			function Bar:SetDesc(d: string)
				if DescriptionLabel then
					DescriptionLabel.Text = d
				end
			end

			AttachElementHelpers(Bar, Container, Options)
			Render(true)
			self:_IndexSearch(labelText, Container)
			return Bar
		end

		function Section:AddImage(Options: {
			Title: string?,
			Desc: string?,
			Image: string | number,
			Height: number?,
			AspectRatio: number?,
			ScaleType: Enum.ScaleType?,
			CornerRadius: UDim?,
		})
			local Card = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.955,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 9),
					PaddingRight = UDim.new(0, 9),
					PaddingTop = UDim.new(0, 9),
					PaddingBottom = UDim.new(0, 9),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6) },
				Parent = self.Parent,
			})

			local TitleLabel, DescriptionLabel
			if (Options.Title and Options.Title ~= "") or (Options.Desc and Options.Desc ~= "") then
				local Header = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = 1,
					UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
					Parent = Card,
				})
				if Options.Title and Options.Title ~= "" then
					TitleLabel = Language.New("TextLabel", {
						Text = Options.Title,
						TextSize = 14,
						FontFace = SemiBoldInter,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = true,
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Parent = Header,
					})
				end
				if Options.Desc and Options.Desc ~= "" then
					DescriptionLabel = Language.New("TextLabel", {
						Text = Options.Desc,
						TextSize = 12,
						FontFace = MediumInter,
						TextTransparency = 0.45,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = true,
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Parent = Header,
					})
				end
			end

			local Img = Interface.New("ImageLabel", {
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.4,
				Size = UDim2.new(1, 0, 0, Options.Height or 130),
				Image = NormalizeIcon(Options.Image),
				ScaleType = Options.ScaleType or Enum.ScaleType.Crop,
				ClipsDescendants = true,
				LayoutOrder = 2,
				UICorner = { CornerRadius = Options.CornerRadius or UDim.new(0, 8) },
				Parent = Card,
			})
			if Options.AspectRatio then
				Interface.New("UIAspectRatioConstraint", { AspectRatio = Options.AspectRatio, Parent = Img })
			end

			if Options.Title then
				self:_IndexSearch(Options.Title, Card)
			end
			return AttachElementHelpers({
				Instance = Card,
				ImageLabel = Img,
				SetImage = function(_, newImg: string | number)
					Img.Image = NormalizeIcon(newImg)
				end,
				SetTitle = function(_, t: string)
					if TitleLabel then
						TitleLabel.Text = t
					end
				end,
				SetDesc = function(_, d: string)
					if DescriptionLabel then
						DescriptionLabel.Text = d
					end
				end,
			}, Card, Options)
		end
	end
end)()

-- Module/Controls/Dropdown.luau
modules["Controls/Dropdown"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Utilities = modules["Core/Utilities"]
	local CreateLookupTable = Utilities.CreateLookupTable
	local CloneDictionary = Utilities.CloneDictionary
	local Assets = modules["Core/Assets"]
	local Icons = Assets.Icons
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local ContextMenu = context.ContextMenu
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags
		local DropdownOverlay = context.DropdownOverlay
		local DefaultDropdownStyle = context.DefaultDropdownStyle
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local CreateElementCard = context.CreateElementCard
		local BindResponsiveCard = context.BindResponsiveCard

		function Section:AddDropdown(
			flagName: string,
			Options: {
				Text: string?,
				Title: string?,
				Desc: string?,
				Icon: (string | number)?,
				Style: ("Modal" | "Menu")?,
				TranslateValues: boolean?,
				Values: { [any]: any },
				Default: any?,
				Multi: boolean?,
				AllowNull: boolean?,
				Searchable: boolean?,
				SearchPlaceholder: string?,
				Width: number?,
				Callback: ((any) -> ())?,
			}
		)
			local flagKey = self.Prefix .. flagName
			local labelText = Options.Text or Options.Title or "Options"
			local isMulti = Options.Multi == true
			local defaultValue
			if Options.Default ~= nil then
				defaultValue = if isMulti then CreateLookupTable(Options.Default) else Options.Default
			else
				defaultValue = if isMulti then {} else Options.Values[1]
			end

			local Dropdown = {
				Type = "Dropdown",
				Idx = flagKey,
				Values = Options.Values or {},
				Default = defaultValue,
				Value = ConfigStore:Get(flagKey, if isMulti then CloneDictionary(defaultValue) else defaultValue),
				Multi = isMulti,
				Callback = Options.Callback,
			}

			local dropWidth = Options.Width or 116
			local UI, _, _, DropLeftGroup = CreateElementCard(self.Parent, {
				Title = labelText,
				Desc = Options.Desc,
				Icon = Options.Icon,
				Clickable = true,
				RightReserve = dropWidth + 8,
			})

			local Display = Interface.New("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.58,
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(dropWidth, 26),
				UICorner = { CornerRadius = UDim.new(0, 8) },
				UIStroke = {
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
				Parent = UI,
			})
			BindResponsiveCard(UI, DropLeftGroup, Display, {
				Threshold = dropWidth + 110,
				RightReserve = dropWidth + 8,
				WideSize = UDim2.fromOffset(dropWidth, 26),
				CompactSize = UDim2.new(1, 0, 0, 26),
			})

			local ValueLabel = Interface.New("TextLabel", {
				Size = UDim2.new(1, -16, 1, 0),
				Text = "Select…",
				TextSize = 13,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextTransparency = 0.45,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = Display,
			})

			local Chevron = Interface.NewIcon("chevron-down", {
				AnchorPoint = Vector2.new(1, 0.5),
				IconTransparency = 0.25,
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(12, 12),
				Parent = Display,
			})

			local function Iterate(callback)
				for index, obj in pairs(Dropdown.Values) do
					local val = if type(index) == "number" then obj else index
					callback(val, tostring(val))
				end
			end

			local function displayValue(value)
				local raw = tostring(value)
				return if Options.TranslateValues then Language.Translate(raw) else raw
			end
			local function UpdateLabel()
				local text, transparency = "Select…", 0.45
				if Dropdown.Multi then
					local selected = {}
					Iterate(function(v, label)
						if Dropdown.Value[v] then
							table.insert(selected, displayValue(label))
						end
					end)
					if #selected == 0 then
						text = "None"
					else
						table.sort(selected)
						text = if #selected <= 2
							then table.concat(selected, ", ")
							else string.format("%s, +%d", selected[1], #selected - 1)
						transparency = 0
					end
				elseif Dropdown.Value == nil or Dropdown.Value == "" then
					text = "None"
				else
					text = displayValue(Dropdown.Value)
					transparency = 0
				end
				ValueLabel.Text = if transparency == 0 then text else Language.Translate(text)
				ValueLabel.TextTransparency = transparency
			end

			local Menu
			local function ApplyValue(newValue, closeMenu: boolean?)
				ConfigStore:Set(flagKey, newValue)
				if closeMenu ~= false and Menu then
					Menu:Close()
				end
				Dropdown.Value = if Dropdown.Multi then CloneDictionary(newValue) else newValue
				UpdateLabel()
				if Dropdown.Callback then
					Dropdown.Callback(Dropdown.Value)
				end
			end

			local function BuildMenuOptions()
				local items = {}
				for index, obj in pairs(Dropdown.Values) do
					local isArray = type(index) == "number"
					local itemValue = if isArray then obj else index
					table.insert(items, {
						Text = if isArray then tostring(obj) else tostring(index),
						Icon = if not isArray then obj else nil,
						CloseOnClick = not Dropdown.Multi,
						Callback = function()
							if Dropdown.Multi then
								local copy = CloneDictionary(Dropdown.Value)
								copy[itemValue] = not (copy[itemValue] or false)
								ApplyValue(copy, false)
							else
								ApplyValue(itemValue, true)
							end
						end,
						TextProperties = function()
							local selected = if Dropdown.Multi
								then Dropdown.Value[itemValue]
								else Dropdown.Value == itemValue
							return { TextTransparency = if selected then 0 else 0.5 }
						end,
					})
				end
				return items
			end

			function Dropdown:SetValue(newValue)
				ApplyValue(newValue, true)
			end
			function Dropdown:SetValues(newValues)
				Dropdown.Values = newValues
				if Menu then
					Menu:SetOptions(BuildMenuOptions())
				end
				UpdateLabel()
			end
			function Dropdown:Reset()
				Dropdown:SetValue(if Dropdown.Multi then CloneDictionary(Dropdown.Default) else Dropdown.Default)
			end
			function Dropdown:Serialize()
				return Dropdown.Value
			end
			function Dropdown:Deserialize(v)
				if Dropdown.Multi and type(v) == "table" then
					Dropdown:SetValue(v)
				elseif not Dropdown.Multi and v ~= nil then
					Dropdown:SetValue(v)
				end
			end

			UI.MouseEnter:Connect(function()
				Services.TweenService:Create(Display, DefaultTweenInfo, { BackgroundTransparency = 0.42 }):Play()
				Services.TweenService
					:Create(
						Chevron,
						DefaultTweenInfo,
						Icons.ResolveProperties(Chevron.ClassName, { IconTransparency = 0.05 })
					)
					:Play()
			end)
			UI.MouseLeave:Connect(function()
				Services.TweenService:Create(Display, DefaultTweenInfo, { BackgroundTransparency = 0.58 }):Play()
				Services.TweenService
					:Create(
						Chevron,
						DefaultTweenInfo,
						Icons.ResolveProperties(Chevron.ClassName, { IconTransparency = 0.25 })
					)
					:Play()
			end)

			local style = Options.Style or DefaultDropdownStyle or "Modal"
			if style == "Modal" and DropdownOverlay then
				local function BuildOverlayItems()
					local items = {}
					local keys = {}
					local isArray = true
					for k in pairs(Dropdown.Values) do
						if type(k) ~= "number" then
							isArray = false
							break
						end
					end
					if isArray then
						for _, v in ipairs(Dropdown.Values) do
							table.insert(items, { Text = displayValue(v), Value = v, Icon = nil })
						end
					else
						for k in pairs(Dropdown.Values) do
							table.insert(keys, k)
						end
						table.sort(keys, function(a, b)
							return tostring(a) < tostring(b)
						end)
						for _, k in ipairs(keys) do
							table.insert(items, { Text = displayValue(k), Value = k, Icon = Dropdown.Values[k] })
						end
					end
					return items
				end

				UI.MouseButton1Click:Connect(function()
					DropdownOverlay:Open({
						Title = Language.Translate(labelText),
						Multi = Dropdown.Multi,
						Searchable = Options.Searchable ~= false,
						SearchPlaceholder = Options.SearchPlaceholder or Language.Translate("Search…"),
						Items = BuildOverlayItems(),
						IsSelected = function(val)
							return if Dropdown.Multi
								then (Dropdown.Value[val] == true)
								else (Dropdown.Value == val)
						end,
						OnSelect = function(val)
							if Dropdown.Multi then
								local copy = CloneDictionary(Dropdown.Value)
								copy[val] = not (copy[val] or false)
								ApplyValue(copy, false)
							else
								ApplyValue(val, true)
							end
						end,
					})
				end)
			else
				Menu = ContextMenu:Create(Display, BuildMenuOptions(), false, {
					MaxHeight = 220,
					Searchable = Options.Searchable == true,
					SearchPlaceholder = Options.SearchPlaceholder,
				})
				UI.MouseButton1Click:Connect(Menu.Toggle)
			end
			AttachElementHelpers(Dropdown, UI, Options)
			Language.Watch(ValueLabel, UpdateLabel)
			Flags[flagKey] = Dropdown
			self:_IndexSearch(labelText, UI)
			return Dropdown
		end
		Section.CreateDropdown = Section.AddDropdown
	end
end)()

-- Module/Controls/Input.luau
modules["Controls/Input"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Radius = Runtime.Radius
	local Utilities = modules["Core/Utilities"]
	local CloneDictionary = Utilities.CloneDictionary
	local Interface = modules["Core/Interface"]
	local DropdownOverlay = modules["Core/DropdownOverlay"]
	local NormalizeNumberText = DropdownOverlay.NormalizeNumberText

	return function(Section, context)
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local CreateElementCard = context.CreateElementCard
		local BindResponsiveCard = context.BindResponsiveCard
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddInput(
			flagName: string,
			Options: {
				Text: string?,
				Title: string?,
				Desc: string?,
				Icon: (string | number)?,
				Type: ("Input" | "Textarea")?,
				MultiLine: boolean?,
				Height: number?,
				Default: any?,
				Placeholder: string?,
				Width: number?,
				NumericOnly: boolean?,
				ClearTextOnFocus: boolean?,
				Callback: ((any) -> ())?,
			}
		)
			local flagKey = self.Prefix .. flagName
			local labelText = Options.Text or Options.Title or "Input"
			local NumericOnly = Options.NumericOnly == true
			local isTextarea = Options.Type == "Textarea" or Options.MultiLine == true

			local function Normalize(v: any): string
				local text = tostring(v or "")
				return if NumericOnly then NormalizeNumberText(text) else text
			end

			local defaultValue = Normalize(Options.Default)
			local initialValue = Normalize(ConfigStore:Get(flagKey, defaultValue))

			local inputControl = {
				Type = "Input",
				Idx = flagKey,
				Default = defaultValue,
				Value = initialValue,
				Callback = Options.Callback,
			}

			local Container, Box
			if isTextarea then
				Container = Interface.New("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.955,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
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
						PaddingTop = UDim.new(0, 9),
						PaddingBottom = UDim.new(0, 10),
					},
					UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 7) },
					Parent = self.Parent,
				})
				local Header = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = 1,
					UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
					Parent = Container,
				})
				Language.New("TextLabel", {
					Text = labelText,
					TextSize = 14,
					FontFace = SemiBoldInter,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Parent = Header,
				})
				if Options.Desc and Options.Desc ~= "" then
					Language.New("TextLabel", {
						Text = Options.Desc,
						TextSize = 12,
						FontFace = MediumInter,
						TextTransparency = 0.45,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = true,
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Parent = Header,
					})
				end
				Box = Interface.New("TextBox", {
					BackgroundColor3 = Color3.fromRGB(10, 10, 10),
					BackgroundTransparency = 0.58,
					ClearTextOnFocus = Options.ClearTextOnFocus or false,
					MultiLine = true,
					TextWrapped = true,
					PlaceholderColor3 = Color3.fromRGB(130, 130, 130),
					PlaceholderText = Options.Placeholder or "",
					Size = UDim2.new(1, 0, 0, Options.Height or 76),
					Text = initialValue,
					TextSize = 13,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					LayoutOrder = 2,
					UICorner = { CornerRadius = UDim.new(0, 8) },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.88,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					UIPadding = {
						PaddingLeft = UDim.new(0, 9),
						PaddingRight = UDim.new(0, 9),
						PaddingTop = UDim.new(0, 7),
						PaddingBottom = UDim.new(0, 7),
					},
					Parent = Container,
				})
			else
				local boxWidth = Options.Width or 116
				local InputLeftGroup, _
				Container, _, _, InputLeftGroup = CreateElementCard(self.Parent, {
					Title = labelText,
					Desc = Options.Desc,
					Icon = Options.Icon,
					Clickable = false,
					RightReserve = boxWidth + 8,
				})
				Box = Interface.New("TextBox", {
					AnchorPoint = Vector2.new(1, 0.5),
					BackgroundColor3 = Color3.fromRGB(10, 10, 10),
					BackgroundTransparency = 0.58,
					ClearTextOnFocus = Options.ClearTextOnFocus or false,
					PlaceholderColor3 = Color3.fromRGB(130, 130, 130),
					PlaceholderText = Options.Placeholder or "",
					Position = UDim2.new(1, 0, 0.5, 0),
					Size = UDim2.fromOffset(boxWidth, 26),
					Text = initialValue,
					TextSize = 13,
					TextXAlignment = Enum.TextXAlignment.Left,
					UICorner = { CornerRadius = UDim.new(0, 8) },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.88,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
					Parent = Container,
				})
				BindResponsiveCard(Container, InputLeftGroup, Box, {
					Threshold = boxWidth + 110,
					RightReserve = boxWidth + 8,
					WideSize = UDim2.fromOffset(boxWidth, 26),
					CompactSize = UDim2.new(1, 0, 0, 26),
				})
			end

			local function Sync(value: string, fire: boolean?)
				inputControl.Value = value
				Box.Text = value
				if fire ~= false and inputControl.Callback then
					inputControl.Callback(if NumericOnly then tonumber(value) else value)
				end
			end

			function inputControl:SetValue(newValue: any)
				local prepared = Normalize(newValue)
				ConfigStore:Set(flagKey, prepared)
				Sync(prepared, true)
			end
			function inputControl:Reset()
				inputControl:SetValue(inputControl.Default)
			end
			function inputControl:Serialize()
				return inputControl.Value
			end
			function inputControl:Deserialize(v)
				if v ~= nil then
					inputControl:SetValue(v)
				end
			end

			AttachElementHelpers(inputControl, Container, Options)
			Box.FocusLost:Connect(function()
				inputControl:SetValue(Box.Text)
			end)
			Flags[flagKey] = inputControl
			self:_IndexSearch(labelText, Container)
			return inputControl
		end
		Section.CreateTextBox = Section.AddInput
		function Section:AddTextarea(flagName: string, Options: { [string]: any })
			local copy = CloneDictionary(Options or {})
			copy.Type = "Textarea"
			return self:AddInput(flagName, copy)
		end
	end
end)()

-- Module/Controls/Slider.luau
modules["Controls/Slider"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local TrackConnection = Runtime.TrackConnection
	local Interface = modules["Core/Interface"]
	local Input = modules["Core/Input"]
	local InputUtils = Input.InputUtils
	local DropdownOverlay = modules["Core/DropdownOverlay"]
	local NormalizeNumberText = DropdownOverlay.NormalizeNumberText

	return function(Section, context)
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags
		local ConnectionBucket = context.ConnectionBucket
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddSlider(
			flagName: string,
			Options: {
				Text: string?,
				Title: string?,
				Desc: string?,
				Icon: (string | number)?,
				Min: number,
				Max: number,
				Default: number?,
				Rounding: number?,
				Suffix: string?,
				Callback: ((number) -> ())?,
			}
		)
			local flagKey = self.Prefix .. flagName
			local labelText = Options.Text or Options.Title or "Value"
			local Min = Options.Min or 0
			local Max = Options.Max or 100
			local Rounding = Options.Rounding or 0
			local Suffix = Options.Suffix or ""
			local defaultValue = math.clamp(Options.Default or Min, Min, Max)
			local initialValue =
				math.clamp(tonumber(ConfigStore:Get(flagKey, defaultValue)) or defaultValue, Min, Max)

			local Slider = { Type = "Slider", Idx = flagKey, Default = defaultValue, Value = initialValue }

			local hasDesc = Options.Desc ~= nil and Options.Desc ~= ""
			local Container = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.955,
				Size = if hasDesc then UDim2.fromScale(1, 0) else UDim2.new(1, 0, 0, 40),
				AutomaticSize = if hasDesc then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				Parent = self.Parent,
			})
			local ContainerPad = Interface.New("UIPadding", {
				PaddingLeft = UDim.new(0, 11),
				PaddingRight = UDim.new(0, 12),
				PaddingTop = UDim.new(0, if hasDesc then 9 else 0),
				PaddingBottom = UDim.new(0, if hasDesc then 9 else 0),
				Parent = Container,
			})

			local TopRow = Interface.New("Frame", {
				Name = "SliderTopRow",
				BackgroundTransparency = 1,
				AnchorPoint = if hasDesc then Vector2.new(0, 0) else Vector2.new(0, 0.5),
				Position = if hasDesc then UDim2.fromOffset(0, 0) else UDim2.fromScale(0, 0.5),
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				Parent = Container,
			})

			local TitleStack = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -174, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = TopRow,
			})
			Language.New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = labelText,
				TextSize = 14,
				FontFace = SemiBoldInter,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = TitleStack,
			})
			if hasDesc then
				Language.New("TextLabel", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Text = Options.Desc,
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.45,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = TitleStack,
				})
			end

			local RightControls = Interface.New("Frame", {
				Name = "SliderControls",
				BackgroundTransparency = 1,
				AnchorPoint = if hasDesc then Vector2.new(1, 0) else Vector2.new(1, 0.5),
				Position = if hasDesc then UDim2.new(1, 0, 0, 2) else UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(166, 28),
				LayoutOrder = 2,
				Parent = Container,
			})

			local ValueBox = Interface.New("TextBox", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -118, 0.5, 0),
				Size = UDim2.fromOffset(48, 22),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				Text = tostring(initialValue) .. Suffix,
				TextSize = 12,
				FontFace = SemiBoldInter,
				TextColor3 = Color3.fromRGB(235, 235, 238),
				TextXAlignment = Enum.TextXAlignment.Right,
				ClearTextOnFocus = false,
				UICorner = { CornerRadius = UDim.new(0, 5) },
				Parent = RightControls,
			})

			local Track = Interface.New("Frame", {
				Name = "SliderFrame",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -4, 0.5, 0),
				Size = UDim2.fromOffset(104, 3),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.80,
				UICorner = { CornerRadius = Radius.Pill },
				Parent = RightControls,
			})
			local Fill = Interface.New("Frame", {
				Name = "SliderDraggable",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromScale(0, 1),
				BackgroundColor3 = Color3.fromRGB(240, 240, 240),
				UICorner = { CornerRadius = Radius.Pill },
				Parent = Track,
			})
			local Thumb = Interface.New("Frame", {
				Name = "SliderCircle",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(8, 8),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 2,
				UICorner = { CornerRadius = Radius.Pill },
				UIStroke = { Color = Color3.new(1, 1, 1), Transparency = 0.25, Thickness = 1 },
				Parent = Fill,
			})

			local TrackHitbox = Interface.New("TextButton", {
				Name = "SliderHitbox",
				Text = "",
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 1, 0.5, 0),
				Size = UDim2.fromOffset(114, 28),
				Active = true,
				ZIndex = 3,
				Parent = RightControls,
			})

			local sliderStackLayout: UIListLayout? = nil
			local sliderLastCompact: boolean? = nil
			local function UpdateSliderResponsive()
				local availableWidth = Container.AbsoluteSize.X
				if availableWidth <= 0 then
					return
				end
				local isCompact = availableWidth < 255
				if isCompact == sliderLastCompact then
					return
				end
				sliderLastCompact = isCompact
				if isCompact then
					Container.Size = UDim2.fromScale(1, 0)
					Container.AutomaticSize = Enum.AutomaticSize.Y
					ContainerPad.PaddingTop = UDim.new(0, 9)
					ContainerPad.PaddingBottom = UDim.new(0, 8)
					if not sliderStackLayout then
						sliderStackLayout = Interface.New("UIListLayout", {
							FillDirection = Enum.FillDirection.Vertical,
							Padding = UDim.new(0, 4),
							SortOrder = Enum.SortOrder.LayoutOrder,
							Parent = Container,
						})
					end
					TopRow.AnchorPoint = Vector2.new(0, 0)
					TopRow.Position = UDim2.fromOffset(0, 0)
					TitleStack.Size = UDim2.new(1, -56, 0, 0)
					ValueBox.Parent = TopRow
					ValueBox.AnchorPoint = Vector2.new(1, 0)
					ValueBox.Position = UDim2.new(1, 0, 0, -2)
					RightControls.AnchorPoint = Vector2.new(0, 0)
					RightControls.Position = UDim2.fromOffset(0, 0)
					RightControls.Size = UDim2.new(1, 0, 0, 22)
					Track.AnchorPoint = Vector2.new(0, 0.5)
					Track.Position = UDim2.new(0, 4, 0.5, 0)
					Track.Size = UDim2.new(1, -8, 0, 3)
					TrackHitbox.AnchorPoint = Vector2.new(0, 0.5)
					TrackHitbox.Position = UDim2.fromScale(0, 0.5)
					TrackHitbox.Size = UDim2.new(1, 0, 0, 24)
				else
					if sliderStackLayout then
						sliderStackLayout:Destroy()
						sliderStackLayout = nil
					end
					Container.Size = if hasDesc then UDim2.fromScale(1, 0) else UDim2.new(1, 0, 0, 40)
					Container.AutomaticSize = if hasDesc then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
					ContainerPad.PaddingTop = UDim.new(0, if hasDesc then 9 else 0)
					ContainerPad.PaddingBottom = UDim.new(0, if hasDesc then 9 else 0)
					TopRow.AnchorPoint = if hasDesc then Vector2.new(0, 0) else Vector2.new(0, 0.5)
					TopRow.Position = if hasDesc then UDim2.fromOffset(0, 0) else UDim2.fromScale(0, 0.5)
					TitleStack.Size = UDim2.new(1, -174, 0, 0)
					ValueBox.Parent = RightControls
					ValueBox.AnchorPoint = Vector2.new(1, 0.5)
					ValueBox.Position = UDim2.new(1, -118, 0.5, 0)
					RightControls.AnchorPoint = if hasDesc then Vector2.new(1, 0) else Vector2.new(1, 0.5)
					RightControls.Position = if hasDesc then UDim2.new(1, 0, 0, 2) else UDim2.fromScale(1, 0.5)
					RightControls.Size = UDim2.fromOffset(166, 28)
					Track.AnchorPoint = Vector2.new(1, 0.5)
					Track.Position = UDim2.new(1, -4, 0.5, 0)
					Track.Size = UDim2.fromOffset(104, 3)
					TrackHitbox.AnchorPoint = Vector2.new(1, 0.5)
					TrackHitbox.Position = UDim2.new(1, 1, 0.5, 0)
					TrackHitbox.Size = UDim2.fromOffset(114, 28)
				end
			end
			Container:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateSliderResponsive)
			task.defer(UpdateSliderResponsive)

			local SLIDER_FILL_TWEEN = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			local SLIDER_CIRCLE_TWEEN = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

			local function Round(n: number): number
				local mult = 10 ^ Rounding
				return math.floor(n * mult + 0.5) / mult
			end

			local function Apply(value: number, fire: boolean?, dragging: boolean?)
				value = Round(math.clamp(value, Min, Max))
				local changed = value ~= Slider.Value
				local fraction = if Max == Min then 0 else (value - Min) / (Max - Min)
				Slider.Value = value
				local targetFill = UDim2.fromScale(fraction, 1)
				if dragging then
					Fill.Size = targetFill
				else
					Services.TweenService:Create(Fill, SLIDER_FILL_TWEEN, { Size = targetFill }):Play()
				end
				if not ValueBox:IsFocused() then
					ValueBox.Text = tostring(value) .. Suffix
				end
				if fire ~= false and changed then
					ConfigStore:Set(flagKey, value)
					if Options.Callback then
						Options.Callback(value)
					end
				end
			end

			ValueBox.Focused:Connect(function()
				ValueBox.Text = tostring(Slider.Value)
				ValueBox.TextXAlignment = Enum.TextXAlignment.Center
				Services.TweenService:Create(ValueBox, DefaultTweenInfo, { BackgroundTransparency = 0.90 }):Play()
			end)
			ValueBox.FocusLost:Connect(function()
				ValueBox.TextXAlignment = Enum.TextXAlignment.Right
				Services.TweenService:Create(ValueBox, DefaultTweenInfo, { BackgroundTransparency = 1 }):Play()
				local parsed = tonumber(NormalizeNumberText(ValueBox.Text))
				if parsed then
					Apply(parsed, true, false)
				else
					ValueBox.Text = tostring(Slider.Value) .. Suffix
				end
			end)

			local sliding = false
			local hovering = false
			local activeInput: InputObject? = nil
			local changeConnection: RBXScriptConnection? = nil
			local dragConnection: RBXScriptConnection? = nil
			local releaseConnection: RBXScriptConnection? = nil
			local lockedScroll: ScrollingFrame? = nil

			local function UpdateThumbVisual()
				Services.TweenService
					:Create(Thumb, SLIDER_CIRCLE_TWEEN, {
						Size = if sliding
							then UDim2.fromOffset(14, 14)
							elseif hovering then UDim2.fromOffset(11, 11)
							else UDim2.fromOffset(8, 8),
					})
					:Play()
			end

			local function StopSliding()
				if not sliding then
					return
				end
				sliding = false
				activeInput = nil
				if changeConnection then
					changeConnection:Disconnect()
					changeConnection = nil
				end
				if dragConnection then
					dragConnection:Disconnect()
					dragConnection = nil
				end
				if releaseConnection then
					releaseConnection:Disconnect()
					releaseConnection = nil
				end
				if lockedScroll and lockedScroll.Parent then
					lockedScroll.ScrollingEnabled = true
				end
				lockedScroll = nil
				UpdateThumbVisual()
			end

			local function UpdateFromX(x: number)
				local relativePosition =
					math.clamp((x - Track.AbsolutePosition.X) / math.max(1, Track.AbsoluteSize.X), 0, 1)
				Apply(Min + (Max - Min) * relativePosition, true, true)
			end

			TrackHitbox.MouseEnter:Connect(function()
				hovering = true
				UpdateThumbVisual()
			end)
			TrackHitbox.MouseLeave:Connect(function()
				hovering = false
				UpdateThumbVisual()
			end)

			TrackHitbox.InputBegan:Connect(function(inputObject)
				if not InputUtils.IsClickInput(inputObject) then
					return
				end
				sliding = true
				activeInput = inputObject
				-- Keep touch drags on the slider from scrolling the page.
				if inputObject.UserInputType == Enum.UserInputType.Touch then
					local scrollContainer = Container:FindFirstAncestorOfClass("ScrollingFrame")
					if scrollContainer and scrollContainer.ScrollingEnabled then
						lockedScroll = scrollContainer
						scrollContainer.ScrollingEnabled = false
					end
				end
				if changeConnection then
					changeConnection:Disconnect()
				end
				changeConnection = inputObject.Changed:Connect(function()
					if
						inputObject.UserInputState == Enum.UserInputState.End
						or inputObject.UserInputState == Enum.UserInputState.Cancel
					then
						StopSliding()
					end
				end)
				if not dragConnection then
					dragConnection = TrackConnection(
						Services.UserInputService.InputChanged:Connect(function(moveInp)
							if not sliding then
								return
							end
							if
								moveInp.UserInputType == Enum.UserInputType.MouseMovement
								or (
									moveInp.UserInputType == Enum.UserInputType.Touch
									and (activeInput == nil or moveInp == activeInput)
								)
							then
								UpdateFromX(moveInp.Position.X)
							end
						end),
						ConnectionBucket
					)
				end
				if not releaseConnection then
					releaseConnection = TrackConnection(
						Services.UserInputService.InputEnded:Connect(function(endInp)
							if not sliding then
								return
							end
							if
								endInp == activeInput
								or endInp.UserInputType == Enum.UserInputType.MouseButton1
							then
								StopSliding()
							end
						end),
						ConnectionBucket
					)
				end
				UpdateThumbVisual()
				UpdateFromX(inputObject.Position.X)
			end)

			function Slider:SetValue(v: number)
				Apply(v, true)
			end
			function Slider:Reset()
				Apply(Slider.Default, true)
			end
			function Slider:Serialize()
				return Slider.Value
			end
			function Slider:Deserialize(v)
				if type(v) == "number" then
					Slider:SetValue(v)
				end
			end

			AttachElementHelpers(Slider, Container, Options)
			Slider.Value = math.huge
			Apply(initialValue, false)
			Flags[flagKey] = Slider
			self:_IndexSearch(labelText, Container)
			return Slider
		end
	end
end)()

-- Module/Controls/Keybind.luau
modules["Controls/Keybind"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local TrackConnection = Runtime.TrackConnection
	local Utilities = modules["Core/Utilities"]
	local FormatKeyName = Utilities.FormatKeyName
	local ResolveKeyEnum = Utilities.ResolveKeyEnum
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local ContextMenu = context.ContextMenu
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags
		local ConnectionBucket = context.ConnectionBucket
		local AttachElementHelpers = context.AttachElementHelpers
		local CreateElementCard = context.CreateElementCard

		function Section:AddKeybind(
			flagName: string,
			Options: {
				Text: string?,
				Title: string?,
				Desc: string?,
				Icon: (string | number)?,
				Default: (Enum.KeyCode | Enum.UserInputType | string)?,
				Mode: ("Toggle" | "Hold" | "Always")?,
				Callback: ((active: boolean) -> ())?,
				ChangedCallback: ((newKey: EnumItem?) -> ())?,
			}
		)
			local flagKey = self.Prefix .. flagName
			local labelText = Options.Text or Options.Title or "Shortcut"
			local saved = ConfigStore:Get(flagKey, nil)
			local defaultKey = ResolveKeyEnum(Options.Default)
			local defaultMode = Options.Mode or "Toggle"

			local initialKey = if type(saved) == "table" then ResolveKeyEnum(saved.Key) else defaultKey
			local initialMode = if type(saved) == "table" and saved.Mode then saved.Mode else defaultMode

			local Keybind = {
				Type = "Keybind",
				Idx = flagKey,
				Default = defaultKey,
				DefaultMode = defaultMode,
				Value = initialKey,
				Mode = initialMode,
				Active = initialMode == "Always",
				Listening = false,
			}

			local Row = CreateElementCard(self.Parent, {
				Title = labelText,
				Desc = Options.Desc,
				Icon = Options.Icon,
				Clickable = false,
				RightReserve = 72,
			})

			local KeyButton = Interface.New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(48, 24),
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.58,
				Text = FormatKeyName(initialKey),
				TextSize = 12,
				FontFace = Fonts.Mono,
				UICorner = { CornerRadius = UDim.new(0, 8) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
				Parent = Row,
			})

			local function Persist()
				ConfigStore:Set(flagKey, {
					Key = if Keybind.Value then Keybind.Value.Name else "None",
					Mode = Keybind.Mode,
				})
			end

			local function RefreshText()
				KeyButton.Text = if Keybind.Listening then "..." else FormatKeyName(Keybind.Value)
				KeyButton.TextColor3 = if Keybind.Listening
					then Color3.fromRGB(255, 210, 90)
					else Color3.new(1, 1, 1)
			end

			function Keybind:GetState(): boolean
				if self.Mode == "Always" then
					return true
				end
				return self.Active
			end

			function Keybind:SetKey(newKey: EnumItem | string | nil)
				self.Value = ResolveKeyEnum(newKey)
				self.Listening = false
				Persist()
				RefreshText()
				if Options.ChangedCallback then
					Options.ChangedCallback(self.Value)
				end
			end

			function Keybind:SetMode(newMode: "Toggle" | "Hold" | "Always")
				self.Mode = newMode
				self.Active = newMode == "Always"
				Persist()
			end

			function Keybind:Reset()
				self:SetKey(self.Default)
				self:SetMode(self.DefaultMode)
			end

			function Keybind:Serialize()
				return { Key = if self.Value then self.Value.Name else "None", Mode = self.Mode }
			end
			function Keybind:Deserialize(v)
				if type(v) == "table" then
					if v.Key ~= nil then
						self:SetKey(v.Key)
					end
					if v.Mode then
						self:SetMode(v.Mode)
					end
				end
			end

			local ModeMenu = ContextMenu:Create(KeyButton, {
				{
					Text = "Toggle",
					TextProperties = function()
						return { TextTransparency = if Keybind.Mode == "Toggle" then 0 else 0.5 }
					end,
					Callback = function()
						Keybind:SetMode("Toggle")
					end,
				},
				{
					Text = "Hold",
					TextProperties = function()
						return { TextTransparency = if Keybind.Mode == "Hold" then 0 else 0.5 }
					end,
					Callback = function()
						Keybind:SetMode("Hold")
					end,
				},
				{
					Text = "Always On",
					TextProperties = function()
						return { TextTransparency = if Keybind.Mode == "Always" then 0 else 0.5 }
					end,
					Callback = function()
						Keybind:SetMode("Always")
					end,
				},
			})

			KeyButton.MouseButton1Click:Connect(function()
				Keybind.Listening = true
				RefreshText()
			end)
			KeyButton.MouseButton2Click:Connect(function()
				ModeMenu.Toggle()
			end)

			local function MatchesInput(inputObject: InputObject): boolean
				if not Keybind.Value then
					return false
				end
				if Keybind.Value.EnumType == Enum.KeyCode then
					return inputObject.KeyCode == Keybind.Value
				end
				return inputObject.UserInputType == Keybind.Value
			end

			TrackConnection(
				Services.UserInputService.InputBegan:Connect(function(inputObject, gpe)
					if Keybind.Listening then
						if inputObject.UserInputType == Enum.UserInputType.Keyboard then
							if
								inputObject.KeyCode == Enum.KeyCode.Escape
								or inputObject.KeyCode == Enum.KeyCode.Backspace
							then
								Keybind:SetKey(nil)
							elseif inputObject.KeyCode ~= Enum.KeyCode.Unknown then
								Keybind:SetKey(inputObject.KeyCode)
							end
						elseif
							inputObject.UserInputType == Enum.UserInputType.MouseButton2
							or inputObject.UserInputType == Enum.UserInputType.MouseButton3
						then
							Keybind:SetKey(inputObject.UserInputType)
						end
						return
					end

					if gpe or not MatchesInput(inputObject) then
						return
					end
					if Keybind.Mode == "Toggle" then
						Keybind.Active = not Keybind.Active
						if Options.Callback then
							Options.Callback(Keybind.Active)
						end
					elseif Keybind.Mode == "Hold" then
						Keybind.Active = true
						if Options.Callback then
							Options.Callback(true)
						end
					end
				end),
				ConnectionBucket
			)

			TrackConnection(
				Services.UserInputService.InputEnded:Connect(function(inputObject)
					if Keybind.Mode == "Hold" and MatchesInput(inputObject) and Keybind.Active then
						Keybind.Active = false
						if Options.Callback then
							Options.Callback(false)
						end
					end
				end),
				ConnectionBucket
			)

			AttachElementHelpers(Keybind, Row, Options)
			Flags[flagKey] = Keybind
			self:_IndexSearch(labelText, Row)
			return Keybind
		end
	end
end)()

-- Module/Controls/ColorPicker.luau
modules["Controls/ColorPicker"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Radius = Runtime.Radius
	local TrackConnection = Runtime.TrackConnection
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Interface = modules["Core/Interface"]
	local Input = modules["Core/Input"]
	local InputUtils = Input.InputUtils

	return function(Section, context)
		local ColorPickerPopup = context.ColorPickerPopup
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags

		local AttachElementHelpers = context.AttachElementHelpers
		local CreateElementCard = context.CreateElementCard

		local function CreateColorPickerPopup(
			ScreenGui: ScreenGui,
			GetDPIScale,
			ConnectionBucket: { RBXScriptConnection }
		)
			local State = {
				ActiveAnchor = nil,
				OnChanged = nil,
				H = 0,
				S = 1,
				V = 1,
				DraggingSV = false,
				DraggingHue = false,
			}

			local Popup = Interface.New("Frame", {
				BackgroundColor3 = Color3.fromRGB(14, 14, 14),
				BackgroundTransparency = 0.16,
				Size = UDim2.fromOffset(214, 188),
				Visible = false,
				ZIndex = 9500,
				UICorner = { CornerRadius = Radius.Panel },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					PaddingTop = UDim.new(0, 10),
					PaddingBottom = UDim.new(0, 10),
				},
				Parent = ScreenGui,
			})
			local PopupScale = Interface.New("UIScale", {
				Scale = 1,
				Parent = Popup,
			})

			local SVBox = Interface.New("TextButton", {
				Text = "",
				BackgroundColor3 = Color3.fromHSV(0, 1, 1),
				Size = UDim2.fromOffset(162, 132),
				Position = UDim2.fromOffset(0, 0),
				ZIndex = 9501,
				ClipsDescendants = true,
				UICorner = { CornerRadius = Radius.Control },
				Parent = Popup,
			})
			Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				Size = UDim2.fromScale(1, 1),
				ZIndex = 9502,
				UICorner = { CornerRadius = Radius.Control },
				UIGradient = { Transparency = NumberSequence.new(0, 1), Rotation = 0 },
				Parent = SVBox,
			})
			Interface.New("Frame", {
				BackgroundColor3 = Color3.new(0, 0, 0),
				Size = UDim2.fromScale(1, 1),
				ZIndex = 9503,
				UICorner = { CornerRadius = Radius.Control },
				UIGradient = { Transparency = NumberSequence.new(1, 0), Rotation = 90 },
				Parent = SVBox,
			})
			local SVCursor = Interface.New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.new(1, 1, 1),
				Size = UDim2.fromOffset(10, 10),
				Position = UDim2.fromScale(1, 0),
				ZIndex = 9505,
				UICorner = { CornerRadius = Radius.Pill },
				UIStroke = { Color = Color3.new(0, 0, 0), Thickness = 1.5 },
				Parent = SVBox,
			})

			local HueBar = Interface.New("TextButton", {
				Text = "",
				BackgroundColor3 = Color3.new(1, 1, 1),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.fromOffset(22, 132),
				ZIndex = 9501,
				UICorner = { CornerRadius = Radius.Control },
				UIGradient = {
					Rotation = 90,
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0.000, Color3.fromRGB(255, 0, 0)),
						ColorSequenceKeypoint.new(0.167, Color3.fromRGB(255, 255, 0)),
						ColorSequenceKeypoint.new(0.333, Color3.fromRGB(0, 255, 0)),
						ColorSequenceKeypoint.new(0.500, Color3.fromRGB(0, 255, 255)),
						ColorSequenceKeypoint.new(0.667, Color3.fromRGB(0, 0, 255)),
						ColorSequenceKeypoint.new(0.833, Color3.fromRGB(255, 0, 255)),
						ColorSequenceKeypoint.new(1.000, Color3.fromRGB(255, 0, 0)),
					}),
				},
				Parent = Popup,
			})
			local HueCursor = Interface.New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.new(1, 1, 1),
				Size = UDim2.new(1, 2, 0, 5),
				Position = UDim2.fromScale(0.5, 0),
				ZIndex = 9505,
				UICorner = { CornerRadius = Radius.Pill },
				UIStroke = { Color = Color3.new(0, 0, 0), Thickness = 1 },
				Parent = HueBar,
			})

			local BottomRow = Interface.New("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 26),
				ZIndex = 9501,
				Parent = Popup,
			})
			local Preview = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				Size = UDim2.fromOffset(26, 26),
				ZIndex = 9502,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = { Color = Color3.fromRGB(35, 35, 35), Thickness = 1 },
				Parent = BottomRow,
			})
			local HexBox = Interface.New("TextBox", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(1, -34, 1, 0),
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.55,
				Text = "#FFFFFF",
				PlaceholderText = "#RRGGBB",
				PlaceholderColor3 = Color3.fromRGB(110, 110, 110),
				TextSize = 13,
				FontFace = Fonts.Mono,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 9502,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
				Parent = BottomRow,
			})

			local function RefreshVisual(fireCallback: boolean)
				local color = Color3.fromHSV(State.H, State.S, State.V)
				SVBox.BackgroundColor3 = Color3.fromHSV(State.H, 1, 1)
				SVCursor.Position = UDim2.fromScale(State.S, 1 - State.V)
				HueCursor.Position = UDim2.fromScale(0.5, State.H)
				Preview.BackgroundColor3 = color
				if not HexBox:IsFocused() then
					HexBox.Text = "#" .. color:ToHex():upper()
				end
				if fireCallback and State.OnChanged then
					State.OnChanged(color)
				end
			end

			local function UpdateSV(position: Vector3)
				local relX =
					math.clamp((position.X - SVBox.AbsolutePosition.X) / math.max(1, SVBox.AbsoluteSize.X), 0, 1)
				local relY =
					math.clamp((position.Y - SVBox.AbsolutePosition.Y) / math.max(1, SVBox.AbsoluteSize.Y), 0, 1)
				State.S = relX
				State.V = 1 - relY
				RefreshVisual(true)
			end

			local function UpdateHue(position: Vector3)
				local relY = math.clamp(
					(position.Y - HueBar.AbsolutePosition.Y) / math.max(1, HueBar.AbsoluteSize.Y),
					0,
					1
				)
				State.H = relY
				RefreshVisual(true)
			end

			local dragConnection: RBXScriptConnection? = nil
			local releaseConnection: RBXScriptConnection? = nil

			local function StopColorDrag()
				State.DraggingSV = false
				State.DraggingHue = false
				if dragConnection then
					dragConnection:Disconnect()
					dragConnection = nil
				end
				if releaseConnection then
					releaseConnection:Disconnect()
					releaseConnection = nil
				end
			end

			local function StartColorDrag()
				if not dragConnection then
					dragConnection = TrackConnection(
						Services.UserInputService.InputChanged:Connect(function(inputObject)
							if not InputUtils.IsMoveInput(inputObject) then
								return
							end
							if State.DraggingSV then
								UpdateSV(inputObject.Position)
							elseif State.DraggingHue then
								UpdateHue(inputObject.Position)
							end
						end),
						ConnectionBucket
					)
				end
				if not releaseConnection then
					releaseConnection = TrackConnection(
						Services.UserInputService.InputEnded:Connect(function(inputObject)
							if
								inputObject.UserInputType == Enum.UserInputType.MouseButton1
								or inputObject.UserInputType == Enum.UserInputType.Touch
							then
								StopColorDrag()
							end
						end),
						ConnectionBucket
					)
				end
			end

			SVBox.InputBegan:Connect(function(inputObject)
				if InputUtils.IsClickInput(inputObject) then
					State.DraggingSV = true
					StartColorDrag()
					UpdateSV(inputObject.Position)
				end
			end)
			HueBar.InputBegan:Connect(function(inputObject)
				if InputUtils.IsClickInput(inputObject) then
					State.DraggingHue = true
					StartColorDrag()
					UpdateHue(inputObject.Position)
				end
			end)

			HexBox.FocusLost:Connect(function()
				local cleaned = HexBox.Text:gsub("#", ""):gsub("%s+", "")
				if #cleaned == 6 then
					local ok, color = pcall(Color3.fromHex, cleaned)
					if ok and color then
						State.H, State.S, State.V = color:ToHSV()
						RefreshVisual(true)
						return
					end
				end
				RefreshVisual(false)
			end)

			local Controller = {}
			function Controller:Close()
				StopColorDrag()
				Popup.Visible = false
				State.ActiveAnchor = nil
				State.OnChanged = nil
			end

			function Controller:Toggle(Anchor: GuiObject, CurrentColor: Color3, OnChanged: (Color3) -> ())
				if Popup.Visible and State.ActiveAnchor == Anchor then
					self:Close()
					return
				end
				State.ActiveAnchor = Anchor
				State.OnChanged = OnChanged
				State.H, State.S, State.V = CurrentColor:ToHSV()
				RefreshVisual(false)

				local dpi = math.max(0.1, GetDPIScale())
				PopupScale.Scale = dpi
				local viewSize = ScreenGui.AbsoluteSize
				local popupW = 214 * dpi
				local popupH = 188 * dpi
				local anchorPos = Anchor.AbsolutePosition - InputUtils.GetLocalOrigin(ScreenGui)
				local posX = anchorPos.X + Anchor.AbsoluteSize.X - popupW
				local posY = anchorPos.Y + Anchor.AbsoluteSize.Y + 6
				if posY + popupH > viewSize.Y - 8 and (anchorPos.Y - popupH - 6) >= 8 then
					posY = anchorPos.Y - popupH - 6
				end
				posX = math.clamp(posX, 8, math.max(8, viewSize.X - popupW - 8))
				posY = math.clamp(posY, 8, math.max(8, viewSize.Y - popupH - 8))
				Popup.Position = UDim2.fromOffset(posX, posY)
				Popup.Visible = true
			end

			TrackConnection(
				Services.UserInputService.InputBegan:Connect(function(inputObject)
					if not Popup.Visible or not InputUtils.IsClickInput(inputObject) then
						return
					end
					local overPopup = InputUtils.IsMouseOverFrame(Popup, inputObject.Position)
					local overAnchor = State.ActiveAnchor
						and State.ActiveAnchor.Parent ~= nil
						and InputUtils.IsMouseOverFrame(State.ActiveAnchor, inputObject.Position)
					if not overPopup and not overAnchor then
						Controller:Close()
					end
				end),
				ConnectionBucket
			)

			Controller.Popup = Popup
			return Controller
		end

		function Section:AddColorPicker(
			flagName: string,
			Options: {
				Text: string?,
				Title: string?,
				Desc: string?,
				Icon: (string | number)?,
				Default: Color3?,
				Callback: ((Color3) -> ())?,
			}
		)
			local flagKey = self.Prefix .. flagName
			local labelText = Options.Text or Options.Title or "Color"
			local defaultColor = Options.Default or Color3.fromRGB(255, 255, 255)
			local saved = ConfigStore:Get(flagKey, nil)
			local initialColor = defaultColor
			if type(saved) == "string" then
				local ok, c = pcall(Color3.fromHex, saved)
				if ok and c then
					initialColor = c
				end
			end

			local Picker = {
				Type = "ColorPicker",
				Idx = flagKey,
				Default = defaultColor,
				Value = initialColor,
				Callback = Options.Callback,
			}

			local Row = CreateElementCard(self.Parent, {
				Title = labelText,
				Desc = Options.Desc,
				Icon = Options.Icon,
				Clickable = true,
				RightReserve = 46,
			})
			local Swatch = Interface.New("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(38, 22),
				BackgroundColor3 = initialColor,
				UICorner = { CornerRadius = UDim.new(0, 7) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.82,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				Parent = Row,
			})

			function Picker:SetValue(newCol: Color3)
				Picker.Value = newCol
				Swatch.BackgroundColor3 = newCol
				ConfigStore:Set(flagKey, newCol:ToHex())
				if Picker.Callback then
					Picker.Callback(newCol)
				end
			end
			function Picker:Reset()
				Picker:SetValue(Picker.Default)
			end
			function Picker:Serialize()
				return Picker.Value:ToHex()
			end
			function Picker:Deserialize(v)
				if type(v) == "string" then
					local ok, c = pcall(Color3.fromHex, v)
					if ok and c then
						Picker:SetValue(c)
					end
				end
			end

			Row.MouseButton1Click:Connect(function()
				ColorPickerPopup:Get(CreateColorPickerPopup):Toggle(Swatch, Picker.Value, function(color)
					Picker:SetValue(color)
				end)
			end)

			AttachElementHelpers(Picker, Row, Options)
			Flags[flagKey] = Picker
			self:_IndexSearch(labelText, Row)
			return Picker
		end
	end
end)()

-- Module/Controls/CodeView.luau
modules["Controls/CodeView"] = (function()
	local Host = modules["Core/Host"]
	local copyToClipboard = Host.copyToClipboard
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Interface = modules["Core/Interface"]
	local Highlighter = modules["Core/Highlighter"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddCodeView(Code: string, Height: number?, Title: string?, OnCopy: ((string) -> ())?)
			local currentCode = Code or ""
			local Card = Interface.New("Frame", {
				BackgroundColor3 = Color3.fromRGB(8, 8, 8),
				BackgroundTransparency = 0.55,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.9,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 0) },
				Parent = self.Parent,
			})

			local Header = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 28),
				LayoutOrder = 1,
				UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) },
				Parent = Card,
			})
			Interface.New("Frame", {
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.92,
				LayoutOrder = 2,
				Parent = Card,
			})
			local TitleLabel = Language.New("TextLabel", {
				Text = Title or "Luau",
				TextSize = 12,
				FontFace = SemiBoldInter,
				TextTransparency = 0.35,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ClipsDescendants = true,
				Size = UDim2.new(1, -68, 1, 0),
				Parent = Header,
			})

			local CopyButton = Interface.New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 20),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.94,
				Text = "",
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIPadding = { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				},
				Parent = Header,
			})
			local CopyIcon = Interface.NewIcon("copy", {
				Size = UDim2.fromOffset(12, 12),
				IconTransparency = 0.25,
				LayoutOrder = 1,
				Parent = CopyButton,
			})
			local CopyLabel = Interface.New("TextLabel", {
				Text = "Copy",
				TextSize = 11,
				FontFace = MediumInter,
				TextTransparency = 0.25,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 14),
				LayoutOrder = 2,
				Parent = CopyButton,
			})
			CopyButton.Visible = type(OnCopy) == "function" or copyToClipboard ~= nil
			CopyButton.MouseEnter:Connect(function()
				Services.TweenService
					:Create(CopyButton, DefaultTweenInfo, { BackgroundTransparency = 0.88 })
					:Play()
			end)
			CopyButton.MouseLeave:Connect(function()
				Services.TweenService
					:Create(CopyButton, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
					:Play()
			end)
			CopyButton.MouseButton1Click:Connect(function()
				local copy = OnCopy or copyToClipboard
				if not copy or not pcall(copy, currentCode) then
					return
				end
				CopyIcon = Interface.SetIcon(CopyIcon, "check")
				CopyLabel.Text = "Copied"
				task.delay(1.4, function()
					if CopyLabel and CopyLabel.Parent then
						CopyIcon = Interface.SetIcon(CopyIcon, "copy")
						CopyLabel.Text = "Copy"
					end
				end)
			end)

			local Box = Interface.New("ScrollingFrame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, Height or 110),
				AutomaticCanvasSize = Enum.AutomaticSize.XY,
				CanvasSize = UDim2.fromScale(0, 0),
				ScrollBarThickness = 0,
				ScrollBarImageTransparency = 1,
				LayoutOrder = 3,
				UIPadding = {
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					PaddingTop = UDim.new(0, 8),
					PaddingBottom = UDim.new(0, 8),
				},
				Parent = Card,
			})
			local Label = Interface.New("TextLabel", {
				FontFace = Fonts.Mono,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromScale(0, 0),
				Text = Highlighter.Run(currentCode),
				Parent = Box,
			})
			return AttachElementHelpers({
				Instance = Card,
				SetTitle = function(_, newTitle: string)
					TitleLabel.Text = tostring(newTitle or "")
				end,
				SetCode = function(_, newCode: string)
					currentCode = newCode or ""
					Label.Text = Highlighter.Run(currentCode)
				end,
			}, Card)
		end
	end
end)()

-- Module/Controls/Viewport.luau
modules["Controls/Viewport"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Radius = Runtime.Radius
	local watchVisibility = Runtime.watchVisibility
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddViewport(Options: {
			Title: string?,
			Desc: string?,
			Height: number?,
			Model: Instance?,
			CameraOffset: Vector3?,
			AutoRotate: boolean?,
			FOV: number?,
		}?)
			Options = Options or {}
			local Card = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.955,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 9),
					PaddingRight = UDim.new(0, 9),
					PaddingTop = UDim.new(0, 9),
					PaddingBottom = UDim.new(0, 9),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6) },
				Parent = self.Parent,
			})

			if (Options.Title and Options.Title ~= "") or (Options.Desc and Options.Desc ~= "") then
				local Header = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = 1,
					UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
					Parent = Card,
				})
				if Options.Title and Options.Title ~= "" then
					Language.New("TextLabel", {
						Text = Options.Title,
						TextSize = 14,
						FontFace = SemiBoldInter,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = true,
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Parent = Header,
					})
				end
				if Options.Desc and Options.Desc ~= "" then
					Language.New("TextLabel", {
						Text = Options.Desc,
						TextSize = 12,
						FontFace = MediumInter,
						TextTransparency = 0.45,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = true,
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Parent = Header,
					})
				end
			end

			local viewport = Interface.New("ViewportFrame", {
				BackgroundColor3 = Color3.fromRGB(8, 8, 8),
				BackgroundTransparency = 0.35,
				Size = UDim2.new(1, 0, 0, Options.Height or 150),
				Ambient = Color3.fromRGB(180, 180, 180),
				LightColor = Color3.fromRGB(255, 255, 255),
				LightDirection = Vector3.new(-1, -1, -1),
				LayoutOrder = 2,
				UICorner = { CornerRadius = UDim.new(0, 8) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.9,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				Parent = Card,
			})

			local World = Instance.new("WorldModel")
			World.Parent = viewport
			local camera = Instance.new("Camera")
			camera.FieldOfView = Options.FOV or 50
			camera.Parent = viewport
			viewport.CurrentCamera = camera

			local CurrentClone: Instance? = nil
			local AutoRotate = Options.AutoRotate ~= false
			local Angle = 0
			local pivot = CFrame.new()
			local cameraDistance = 6

			local function FitCamera(target: Instance)
				local ok, modelTransform, size = pcall(function()
					if target:IsA("Model") then
						return target:GetBoundingBox()
					elseif target:IsA("BasePart") then
						return target.CFrame, target.Size
					end
					return CFrame.new(), Vector3.new(4, 4, 4)
				end)
				if ok and modelTransform and size then
					pivot = CFrame.new(modelTransform.Position)
					local maxExtent = math.max(size.X, size.Y, size.Z, 1)
					cameraDistance = maxExtent * 1.65
				else
					pivot = CFrame.new()
					cameraDistance = 6
				end
				local offset = Options.CameraOffset or Vector3.new(0, cameraDistance * 0.25, cameraDistance)
				camera.CFrame = CFrame.lookAt(pivot.Position + offset, pivot.Position)
			end

			local viewportControl = { Instance = Card, Viewport = viewport, Camera = camera, WorldModel = World }

			local visible = false
			local rotationConnection: RBXScriptConnection? = nil
			local function SyncRotateLoop()
				local shouldRun = AutoRotate and CurrentClone ~= nil and visible
				if shouldRun and not rotationConnection then
					rotationConnection = Services.RunService.RenderStepped:Connect(function(dt)
						if not AutoRotate or not CurrentClone or not visible then
							if rotationConnection then
								rotationConnection:Disconnect()
								rotationConnection = nil
							end
							return
						end
						Angle += dt * 0.7
						local distance = if Options.CameraOffset
							then Options.CameraOffset.Magnitude
							else cameraDistance
						local height = if Options.CameraOffset
							then Options.CameraOffset.Y
							else cameraDistance * 0.25
						local cameraPosition = pivot.Position
							+ Vector3.new(math.sin(Angle) * distance, height, math.cos(Angle) * distance)
						camera.CFrame = CFrame.lookAt(cameraPosition, pivot.Position)
					end)
				elseif not shouldRun and rotationConnection then
					rotationConnection:Disconnect()
					rotationConnection = nil
				end
			end

			function viewportControl:Clear()
				if CurrentClone then
					CurrentClone:Destroy()
					CurrentClone = nil
				end
				SyncRotateLoop()
			end

			function viewportControl:SetModel(source: Instance?)
				self:Clear()
				if not source then
					return
				end
				local wasArchivable = source.Archivable
				source.Archivable = true
				local ok, clone = pcall(source.Clone, source)
				source.Archivable = wasArchivable
				if ok and clone then
					for _, descendant in ipairs(clone:GetDescendants()) do
						if descendant:IsA("Script") or descendant:IsA("LocalScript") then
							descendant:Destroy()
						end
					end
					clone.Parent = World
					CurrentClone = clone
					FitCamera(clone)
					SyncRotateLoop()
				end
			end

			function viewportControl:SetAutoRotate(state: boolean)
				AutoRotate = state
				SyncRotateLoop()
			end

			watchVisibility(viewport, function(state)
				visible = state
				SyncRotateLoop()
			end)

			AttachElementHelpers(viewportControl, Card, Options)
			if Options.Model then
				viewportControl:SetModel(Options.Model)
			end
			if Options.Title then
				self:_IndexSearch(Options.Title, Card)
			end
			return viewportControl
		end
	end
end)()

-- Module/Controls/Pagination.luau
modules["Controls/Pagination"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Icons = Assets.Icons
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddPagination(Options: {
			Page: number?,
			Total: number?,
			MaxVisible: number?,
			PrevText: string?,
			NextText: string?,
			Callback: ((page: number) -> ())?,
		}?)
			local options = Options or {}
			local totalPages = math.max(1, math.floor(tonumber(options.Total) or 1))
			local currentPage = math.clamp(math.floor(tonumber(options.Page) or 1), 1, totalPages)
			local maxVisible = math.max(3, math.floor(tonumber(options.MaxVisible) or 5))
			local onChange = options.Callback

			local Card = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.955,
				Size = UDim2.new(1, 0, 0, 36),
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) },
				Parent = self.Parent,
			})

			local Row = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				},
				Parent = Card,
			})

			local pagination: any = {
				Instance = Card,
				Page = currentPage,
				Total = totalPages,
			}

			local function makeNavButton(
				label: string,
				iconName: string,
				iconFirst: boolean,
				order: number,
				onClick: () -> ()
			)
				local button = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.96,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 24),
					Text = "",
					LayoutOrder = order,
					UICorner = { CornerRadius = UDim.new(0, 6) },
					UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 4),
					},
					Parent = Row,
				})
				local ico = Interface.NewIcon(iconName, {
					Size = UDim2.fromOffset(12, 12),
					IconTransparency = 0.25,
					LayoutOrder = if iconFirst then 1 else 2,
					Parent = button,
				})
				local lbl = Interface.New("TextLabel", {
					Text = label,
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.2,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 16),
					LayoutOrder = if iconFirst then 2 else 1,
					Parent = button,
				})
				button.MouseEnter:Connect(function()
					if button.Active then
						Services.TweenService
							:Create(button, DefaultTweenInfo, { BackgroundTransparency = 0.89 })
							:Play()
					end
				end)
				button.MouseLeave:Connect(function()
					Services.TweenService
						:Create(button, DefaultTweenInfo, { BackgroundTransparency = 0.96 })
						:Play()
				end)
				button.MouseButton1Click:Connect(function()
					if pagination.Locked or not button.Active then
						return
					end
					onClick()
				end)
				return button, lbl, ico
			end

			local PagesHolder = Interface.New("Frame", {
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 24),
				LayoutOrder = 2,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 3),
				},
				Parent = Row,
			})

			local previousButton, previousLabel, previousIcon
			local nextButton, nextLabel, nextIcon

			local function setNavEnabled(button, lbl, ico, isEnabled: boolean)
				button.Active = isEnabled
				button.AutoButtonColor = isEnabled
				lbl.TextTransparency = if isEnabled then 0.2 else 0.7
				if ico then
					pcall(function()
						for k, v in
							pairs(
								Icons.ResolveProperties(
									ico.ClassName,
									{ IconTransparency = if isEnabled then 0.25 else 0.72 }
								)
							)
						do
							(ico :: any)[k] = v
						end
					end)
				end
			end

			local function buildVisiblePages(curr: number, tot: number, cap: number): { any }
				if tot <= cap then
					local out = {}
					for i = 1, tot do
						table.insert(out, i)
					end
					return out
				end
				local out: { any } = { 1 }
				local inner = math.max(1, cap - 2)
				local half = math.floor(inner / 2)
				local startP = math.max(2, curr - half)
				local endP = math.min(tot - 1, startP + inner - 1)
				startP = math.max(2, endP - inner + 1)
				if startP > 2 then
					table.insert(out, "...")
				end
				for i = startP, endP do
					table.insert(out, i)
				end
				if endP < tot - 1 then
					table.insert(out, "...")
				end
				table.insert(out, tot)
				return out
			end

			local function render()
				for _, child in ipairs(PagesHolder:GetChildren()) do
					if child:IsA("GuiObject") then
						child:Destroy()
					end
				end
				local items = buildVisiblePages(currentPage, totalPages, maxVisible)
				for index, item in ipairs(items) do
					if item == "..." then
						Interface.New("TextLabel", {
							Text = "…",
							TextSize = 12,
							FontFace = MediumInter,
							TextTransparency = 0.55,
							Size = UDim2.fromOffset(20, 24),
							LayoutOrder = index,
							Parent = PagesHolder,
						})
					else
						local pageNum = item :: number
						local isActive = pageNum == currentPage
						local pill = Interface.New("TextButton", {
							Text = tostring(pageNum),
							TextSize = 12,
							FontFace = if isActive then SemiBoldInter else MediumInter,
							TextColor3 = if isActive then Color3.fromRGB(14, 14, 14) else Color3.new(1, 1, 1),
							TextTransparency = if isActive then 0 else 0.35,
							BackgroundColor3 = Color3.new(1, 1, 1),
							BackgroundTransparency = if isActive then 0.08 else 1,
							AutomaticSize = Enum.AutomaticSize.X,
							Size = UDim2.fromOffset(24, 24),
							LayoutOrder = index,
							UICorner = { CornerRadius = UDim.new(0, 6) },
							UIPadding = { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) },
							Parent = PagesHolder,
						})
						if not isActive then
							pill.MouseEnter:Connect(function()
								Services.TweenService
									:Create(
										pill,
										DefaultTweenInfo,
										{ BackgroundTransparency = 0.9, TextTransparency = 0.05 }
									)
									:Play()
							end)
							pill.MouseLeave:Connect(function()
								Services.TweenService
									:Create(
										pill,
										DefaultTweenInfo,
										{ BackgroundTransparency = 1, TextTransparency = 0.35 }
									)
									:Play()
							end)
						end
						pill.MouseButton1Click:Connect(function()
							if pagination.Locked or pageNum == currentPage then
								return
							end
							pagination:SetPage(pageNum)
						end)
					end
				end
				setNavEnabled(previousButton, previousLabel, previousIcon, currentPage > 1)
				setNavEnabled(nextButton, nextLabel, nextIcon, currentPage < totalPages)
			end

			previousButton, previousLabel, previousIcon = makeNavButton(
				options.PrevText or "Prev",
				"chevron-left",
				true,
				1,
				function()
					pagination:SetPage(currentPage - 1)
				end
			)
			nextButton, nextLabel, nextIcon = makeNavButton(
				options.NextText or "Next",
				"chevron-right",
				false,
				3,
				function()
					pagination:SetPage(currentPage + 1)
				end
			)

			function pagination:SetPage(newPage: number, silent: boolean?)
				local clamped = math.clamp(math.floor(tonumber(newPage) or 1), 1, totalPages)
				local changed = clamped ~= currentPage
				currentPage = clamped
				pagination.Page = currentPage
				render()
				if changed and not silent and onChange then
					onChange(currentPage)
				end
			end

			function pagination:SetTotal(newTotal: number, newPage: number?, silent: boolean?)
				totalPages = math.max(1, math.floor(tonumber(newTotal) or 1))
				pagination.Total = totalPages
				local target = if newPage ~= nil then newPage else currentPage
				currentPage = math.clamp(math.floor(tonumber(target) or 1), 1, totalPages)
				pagination.Page = currentPage
				render()
				if not silent and onChange then
					onChange(currentPage)
				end
			end

			function pagination:GetPage(): number
				return currentPage
			end
			function pagination:GetTotal(): number
				return totalPages
			end
			function pagination:Next()
				pagination:SetPage(currentPage + 1)
			end
			function pagination:Prev()
				pagination:SetPage(currentPage - 1)
			end

			render()
			return AttachElementHelpers(pagination, Card, options)
		end
	end
end)()

-- Module/Controls/Tabs.luau
modules["Controls/Tabs"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddTabs(IdxOrOptions: any, MaybeOptions: any?)
			local flagName, Options
			if type(IdxOrOptions) == "table" then
				flagName = nil
				Options = IdxOrOptions
			else
				flagName = tostring(IdxOrOptions)
				Options = MaybeOptions or {}
			end

			local flagKey = if flagName then (self.Prefix .. flagName) else nil
			local rawTabs = Options.Tabs or Options.Values or {}
			local function normalizeTabs(list: { any })
				local norm = {}
				for _, item in ipairs(list) do
					if type(item) == "table" then
						local value = tostring(item.Value or item.Title or item.Label or "")
						table.insert(norm, {
							Value = value,
							Label = tostring(item.Label or item.Title or value),
							Icon = item.Icon,
						})
					else
						local value = tostring(item)
						table.insert(norm, { Value = value, Label = value, Icon = nil })
					end
				end
				return norm
			end

			local tabList = normalizeTabs(rawTabs)
			local defaultValue = Options.Default or (tabList[1] and tabList[1].Value) or ""
			local initialValue = if flagKey
				then tostring(ConfigStore:Get(flagKey, defaultValue))
				else tostring(defaultValue)

			local tabs: any = {
				Type = "Tabs",
				Idx = flagKey,
				Default = defaultValue,
				Value = initialValue,
				Callback = Options.Callback,
			}

			local Track = Interface.New("Frame", {
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.52,
				Size = UDim2.new(1, 0, 0, 32),
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 3),
					PaddingRight = UDim.new(0, 3),
					PaddingTop = UDim.new(0, 3),
					PaddingBottom = UDim.new(0, 3),
				},
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 3),
				},
				Parent = self.Parent,
			})

			local buttons = {}

			local function updateVisuals()
				for _, entry in ipairs(buttons) do
					local active = entry.Value == tabs.Value
					Services.TweenService
						:Create(entry.Button, DefaultTweenInfo, {
							BackgroundTransparency = if active then 0.86 else 1,
						})
						:Play()
					entry.Stroke.Transparency = if active then 0.84 else 1
					entry.Label.FontFace = if active then SemiBoldInter else MediumInter
					entry.Label.TextTransparency = if active then 0 else 0.45
				end
			end

			local function rebuild()
				for _, child in ipairs(Track:GetChildren()) do
					if child:IsA("GuiObject") then
						child:Destroy()
					end
				end
				table.clear(buttons)
				local count = math.max(1, #tabList)
				for i, item in ipairs(tabList) do
					local button = Interface.New("TextButton", {
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = 1,
						Size = UDim2.new(1 / count, -(3 * (count - 1)) / count, 1, 0),
						Text = "",
						LayoutOrder = i,
						UICorner = { CornerRadius = UDim.new(0, 7) },
						UIListLayout = {
							FillDirection = Enum.FillDirection.Horizontal,
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							VerticalAlignment = Enum.VerticalAlignment.Center,
							Padding = UDim.new(0, 5),
						},
						Parent = Track,
					})
					local stroke = Interface.New("UIStroke", {
						Color = Color3.new(1, 1, 1),
						Transparency = 1,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Parent = button,
					})
					if item.Icon then
						Interface.NewIcon(item.Icon, {
							Size = UDim2.fromOffset(13, 13),
							IconTransparency = 0.25,
							LayoutOrder = 1,
							Parent = button,
						})
					end
					local label = Language.New("TextLabel", {
						Text = item.Label,
						TextSize = 12,
						FontFace = MediumInter,
						TextTransparency = 0.45,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromOffset(0, 16),
						LayoutOrder = 2,
						Parent = button,
					})
					table.insert(buttons, { Value = item.Value, Button = button, Label = label, Stroke = stroke })
					button.MouseButton1Click:Connect(function()
						if tabs.Locked or tabs.Value == item.Value then
							return
						end
						tabs:SetValue(item.Value)
					end)
				end
				updateVisuals()
			end

			function tabs:SetValue(newValue: string, silent: boolean?)
				tabs.Value = tostring(newValue or "")
				if flagKey then
					ConfigStore:Set(flagKey, tabs.Value)
				end
				updateVisuals()
				if not silent and tabs.Callback then
					tabs.Callback(tabs.Value)
				end
			end
			function tabs:SetTabs(newList: { any })
				tabList = normalizeTabs(newList or {})
				rebuild()
			end
			function tabs:GetValue(): string
				return tabs.Value
			end
			function tabs:Reset()
				tabs:SetValue(tabs.Default)
			end
			function tabs:Serialize()
				return tabs.Value
			end
			function tabs:Deserialize(v)
				if v ~= nil then
					tabs:SetValue(tostring(v))
				end
			end

			tabs.Instance = Track
			rebuild()
			AttachElementHelpers(tabs, Track, Options)
			if flagKey then
				Flags[flagKey] = tabs
			end
			return tabs
		end
	end
end)()

-- Module/Controls/Alert.luau
modules["Controls/Alert"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Icons = Assets.Icons
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddAlert(Options: {
			Title: string?,
			Content: string?,
			Desc: string?,
			Variant: ("default" | "info" | "success" | "warning" | "error")?,
			Icon: (string | number)?,
		})
			local options = Options or {}
			local variantStyles = {
				default = { Color = Color3.new(1, 1, 1), BgTrans = 0.955, StrokeTrans = 0.89, Icon = "info" },
				info = { Color = Color3.fromRGB(96, 165, 250), BgTrans = 0.92, StrokeTrans = 0.72, Icon = "info" },
				success = {
					Color = Color3.fromRGB(74, 222, 128),
					BgTrans = 0.92,
					StrokeTrans = 0.72,
					Icon = "check",
				},
				warning = {
					Color = Color3.fromRGB(251, 191, 36),
					BgTrans = 0.92,
					StrokeTrans = 0.72,
					Icon = "triangle-alert",
				},
				error = {
					Color = Color3.fromRGB(248, 113, 113),
					BgTrans = 0.92,
					StrokeTrans = 0.72,
					Icon = "circle-x",
				},
			}

			local currentVariant = variantStyles[options.Variant or "default"] and (options.Variant or "default")
				or "default"
			local style = variantStyles[currentVariant]

			local Card = Interface.New("Frame", {
				BackgroundColor3 = style.Color,
				BackgroundTransparency = style.BgTrans,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UICorner = { CornerRadius = Radius.Control },
				UIPadding = {
					PaddingLeft = UDim.new(0, 12),
					PaddingRight = UDim.new(0, 12),
					PaddingTop = UDim.new(0, 10),
					PaddingBottom = UDim.new(0, 10),
				},
				Parent = self.Parent,
			})
			local Stroke = Interface.New("UIStroke", {
				Color = style.Color,
				Transparency = style.StrokeTrans,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = Card,
			})

			local icon = Interface.NewIcon(options.Icon or style.Icon, {
				Position = UDim2.fromOffset(0, 2),
				Size = UDim2.fromOffset(15, 15),
				IconColor3 = style.Color,
				IconTransparency = 0.1,
				Parent = Card,
			})

			local textColumn = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(23, 0),
				Size = UDim2.new(1, -23, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 3) },
				Parent = Card,
			})

			local TitleLabel = Language.New("TextLabel", {
				Text = options.Title or "Notice",
				TextSize = 13,
				FontFace = SemiBoldInter,
				TextColor3 = if currentVariant == "default" then Color3.new(1, 1, 1) else style.Color,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				Parent = textColumn,
			})

			local descStr = options.Content or options.Desc or ""
			local DescriptionLabel = Language.New("TextLabel", {
				Text = descStr,
				TextSize = 12,
				FontFace = MediumInter,
				TextTransparency = 0.3,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Visible = descStr ~= "",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 2,
				Parent = textColumn,
			})

			local AlertAPI: any = { Instance = Card }
			function AlertAPI:SetTitle(t: string)
				TitleLabel.Text = tostring(t or "")
			end
			function AlertAPI:SetContent(c: string)
				local s = tostring(c or "")
				DescriptionLabel.Text = s
				DescriptionLabel.Visible = s ~= ""
			end
			AlertAPI.SetDesc = AlertAPI.SetContent
			function AlertAPI:SetVariant(v: string)
				local nextStyle = variantStyles[v] or variantStyles.default
				currentVariant = if variantStyles[v] then v else "default"
				Card.BackgroundColor3 = nextStyle.Color
				Card.BackgroundTransparency = nextStyle.BgTrans
				Stroke.Color = nextStyle.Color
				Stroke.Transparency = nextStyle.StrokeTrans
				TitleLabel.TextColor3 = if currentVariant == "default"
					then Color3.new(1, 1, 1)
					else nextStyle.Color
				if not options.Icon then
					icon = Interface.SetIcon(icon, nextStyle.Icon)
				end
				pcall(function()
					for k, value in
						pairs(Icons.ResolveProperties(icon.ClassName, { IconColor3 = nextStyle.Color }))
					do
						(icon :: any)[k] = value
					end
				end)
			end

			self:_IndexSearch(options.Title or "Alert", Card)
			return AttachElementHelpers(AlertAPI, Card, options)
		end
	end
end)()

-- Module/Controls/ToggleGroup.luau
modules["Controls/ToggleGroup"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Utilities = modules["Core/Utilities"]
	local CloneDictionary = Utilities.CloneDictionary
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddToggleGroup(
			flagName: string,
			Options: {
				Title: string?,
				Text: string?,
				Desc: string?,
				Items: { any }?,
				Values: { any }?,
				Multi: boolean?,
				Default: any?,
				Callback: ((any) -> ())?,
			}
		)
			local options = Options or {}
			local flagKey = self.Prefix .. flagName
			local labelText = options.Title or options.Text
			local isMulti = options.Multi == true
			local rawItems = options.Items or options.Values or {}

			local items = {}
			for _, it in ipairs(rawItems) do
				if type(it) == "table" then
					local value = tostring(it.Value or it.Label or it.Title or "")
					table.insert(
						items,
						{ Value = value, Label = tostring(it.Label or it.Title or value), Icon = it.Icon }
					)
				else
					local value = tostring(it)
					table.insert(items, { Value = value, Label = value, Icon = nil })
				end
			end

			local function makeInitial(defVal: any)
				if isMulti then
					local map = {}
					if type(defVal) == "table" then
						for k, v in pairs(defVal) do
							if type(k) == "number" then
								map[tostring(v)] = true
							elseif v then
								map[tostring(k)] = true
							end
						end
					end
					return map
				end
				return if defVal ~= nil then tostring(defVal) else (items[1] and items[1].Value or "")
			end

			local defaultValue = makeInitial(options.Default)
			local stored = ConfigStore:Get(flagKey, defaultValue)
			local toggleGroup: any = {
				Type = "ToggleGroup",
				Idx = flagKey,
				Multi = isMulti,
				Default = defaultValue,
				Value = if isMulti then makeInitial(stored) else tostring(stored or ""),
				Callback = options.Callback,
			}

			local Wrapper = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6) },
				Parent = self.Parent,
			})

			if labelText and labelText ~= "" then
				Language.New("TextLabel", {
					Text = labelText,
					TextSize = 13,
					FontFace = SemiBoldInter,
					TextXAlignment = Enum.TextXAlignment.Left,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = 1,
					Parent = Wrapper,
				})
			end

			local Bar = Interface.New("Frame", {
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.55,
				Size = UDim2.new(1, 0, 0, 32),
				LayoutOrder = 2,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.9,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 3),
					PaddingRight = UDim.new(0, 3),
					PaddingTop = UDim.new(0, 3),
					PaddingBottom = UDim.new(0, 3),
				},
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 3),
				},
				Parent = Wrapper,
			})

			local buttons = {}
			local count = math.max(1, #items)

			local function isSelected(value: string): boolean
				if isMulti then
					return toggleGroup.Value[value] == true
				end
				return toggleGroup.Value == value
			end

			local function updateVisuals()
				for _, entry in ipairs(buttons) do
					local active = isSelected(entry.Value)
					Services.TweenService
						:Create(entry.Button, DefaultTweenInfo, {
							BackgroundTransparency = if active then 0.85 else 1,
						})
						:Play()
					if entry.Stroke then
						entry.Stroke.Transparency = if active then 0.86 else 1
					end
					entry.Label.FontFace = if active then SemiBoldInter else MediumInter
					entry.Label.TextTransparency = if active then 0 else 0.45
				end
			end

			for i, item in ipairs(items) do
				local button = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 1,
					Size = UDim2.new(1 / count, -(3 * (count - 1)) / count, 1, 0),
					Text = "",
					LayoutOrder = i,
					UICorner = { CornerRadius = UDim.new(0, 6) },
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 4),
					},
					Parent = Bar,
				})
				local buttonStroke = Interface.New("UIStroke", {
					Color = Color3.new(1, 1, 1),
					Transparency = 1,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Parent = button,
				})
				if item.Icon then
					Interface.NewIcon(item.Icon, {
						Size = UDim2.fromOffset(12, 12),
						IconTransparency = 0.25,
						LayoutOrder = 1,
						Parent = button,
					})
				end
				local label = Language.New("TextLabel", {
					Text = item.Label,
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.45,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 16),
					LayoutOrder = 2,
					Parent = button,
				})
				table.insert(
					buttons,
					{ Value = item.Value, Button = button, Label = label, Stroke = buttonStroke }
				)
				button.MouseButton1Click:Connect(function()
					if toggleGroup.Locked then
						return
					end
					if isMulti then
						local copy = CloneDictionary(toggleGroup.Value)
						copy[item.Value] = not copy[item.Value]
						if not copy[item.Value] then
							copy[item.Value] = nil
						end
						toggleGroup:SetValue(copy)
					else
						toggleGroup:SetValue(item.Value)
					end
				end)
			end

			function toggleGroup:SetValue(newValue: any, silent: boolean?)
				toggleGroup.Value = if isMulti then makeInitial(newValue) else tostring(newValue or "")
				ConfigStore:Set(flagKey, toggleGroup.Value)
				updateVisuals()
				if not silent and toggleGroup.Callback then
					toggleGroup.Callback(toggleGroup.Value)
				end
			end
			function toggleGroup:GetValue()
				return toggleGroup.Value
			end
			function toggleGroup:Reset()
				toggleGroup:SetValue(toggleGroup.Default)
			end
			function toggleGroup:Serialize()
				return toggleGroup.Value
			end
			function toggleGroup:Deserialize(v)
				if v ~= nil then
					toggleGroup:SetValue(v)
				end
			end

			toggleGroup.Instance = Wrapper
			updateVisuals()
			AttachElementHelpers(toggleGroup, Wrapper, options)
			Flags[flagKey] = toggleGroup
			if labelText then
				self:_IndexSearch(labelText, Wrapper)
			end
			return toggleGroup
		end
	end
end)()

-- Module/Controls/InputGroup.luau
modules["Controls/InputGroup"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddInputGroup(
			flagName: string,
			Options: {
				Title: string?,
				Text: string?,
				Desc: string?,
				Icon: (string | number)?,
				Prefix: string?,
				Placeholder: string?,
				Default: string?,
				ButtonText: string?,
				ButtonIcon: (string | number)?,
				ClearButton: boolean?,
				Callback: ((string) -> ())?,
				OnSubmit: ((string) -> ())?,
			}
		)
			local options = Options or {}
			local flagKey = self.Prefix .. flagName
			local labelText = options.Title or options.Text
			local defaultValue = tostring(options.Default or "")
			local initialValue = tostring(ConfigStore:Get(flagKey, defaultValue))

			local GroupInput: any = {
				Type = "InputGroup",
				Idx = flagKey,
				Default = defaultValue,
				Value = initialValue,
				Callback = options.Callback,
				OnSubmit = options.OnSubmit,
			}

			local Wrapper = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 5) },
				Parent = self.Parent,
			})

			if labelText and labelText ~= "" then
				Language.New("TextLabel", {
					Text = labelText,
					TextSize = 13,
					FontFace = SemiBoldInter,
					TextXAlignment = Enum.TextXAlignment.Left,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = 1,
					Parent = Wrapper,
				})
			end
			if options.Desc and options.Desc ~= "" then
				Language.New("TextLabel", {
					Text = options.Desc,
					TextSize = 11,
					FontFace = MediumInter,
					TextTransparency = 0.45,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = 2,
					Parent = Wrapper,
				})
			end

			local Bar = Interface.New("Frame", {
				BackgroundColor3 = Color3.fromRGB(10, 10, 10),
				BackgroundTransparency = 0.52,
				Size = UDim2.new(1, 0, 0, 34),
				LayoutOrder = 3,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.89,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 3),
					PaddingRight = UDim.new(0, 3),
					PaddingTop = UDim.new(0, 3),
					PaddingBottom = UDim.new(0, 3),
				},
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				},
				Parent = Wrapper,
			})

			if options.Icon or (options.Prefix and options.Prefix ~= "") then
				local PrefixBox = Interface.New("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.95,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.new(0, 0, 1, 0),
					LayoutOrder = 1,
					UICorner = { CornerRadius = UDim.new(0, 6) },
					UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 5),
					},
					Parent = Bar,
				})
				if options.Icon then
					Interface.NewIcon(options.Icon, {
						Size = UDim2.fromOffset(13, 13),
						IconTransparency = 0.35,
						LayoutOrder = 1,
						Parent = PrefixBox,
					})
				end
				if options.Prefix and options.Prefix ~= "" then
					Interface.New("TextLabel", {
						Text = options.Prefix,
						TextSize = 12,
						FontFace = MediumInter,
						TextTransparency = 0.4,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromOffset(0, 16),
						LayoutOrder = 2,
						Parent = PrefixBox,
					})
				end
			end

			local Box = Interface.New("TextBox", {
				BackgroundTransparency = 1,
				ClearTextOnFocus = false,
				PlaceholderColor3 = Color3.fromRGB(130, 130, 130),
				PlaceholderText = options.Placeholder or "",
				Size = UDim2.new(0, 40, 1, 0),
				Text = initialValue,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				ClipsDescendants = true,
				LayoutOrder = 3,
				UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 8) },
				Parent = Bar,
			})
			local flex = Instance.new("UIFlexItem")
			flex.FlexMode = Enum.UIFlexMode.Fill
			flex.Parent = Box
			Language.Watch(Box, function()
				Box.PlaceholderText = Language.Translate(options.Placeholder or "")
			end)

			local ClearBtn = nil
			if options.ClearButton then
				ClearBtn = Interface.New("TextButton", {
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(24, 32),
					Text = "",
					Visible = initialValue ~= "",
					LayoutOrder = 4,
					Parent = Bar,
				})
				Interface.NewIcon("x", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(12, 12),
					IconTransparency = 0.45,
					Parent = ClearBtn,
				})
				ClearBtn.MouseButton1Click:Connect(function()
					if GroupInput.Locked then
						return
					end
					GroupInput:SetValue("")
				end)
			end

			local ActionButtonLabel = nil
			if options.ButtonText or options.ButtonIcon then
				local ActionButton = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.92,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.new(0, 0, 1, 0),
					Text = "",
					LayoutOrder = 6,
					UICorner = { CornerRadius = UDim.new(0, 6) },
					UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 5),
					},
					Parent = Bar,
				})
				if options.ButtonIcon then
					Interface.NewIcon(options.ButtonIcon, {
						Size = UDim2.fromOffset(13, 13),
						IconTransparency = 0.15,
						LayoutOrder = 1,
						Parent = ActionButton,
					})
				end
				if options.ButtonText then
					ActionButtonLabel = Language.New("TextLabel", {
						Text = options.ButtonText,
						TextSize = 12,
						FontFace = SemiBoldInter,
						TextTransparency = 0.1,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromOffset(0, 16),
						LayoutOrder = 2,
						Parent = ActionButton,
					})
				end
				ActionButton.MouseEnter:Connect(function()
					Services.TweenService
						:Create(ActionButton, DefaultTweenInfo, { BackgroundTransparency = 0.87 })
						:Play()
				end)
				ActionButton.MouseLeave:Connect(function()
					Services.TweenService
						:Create(ActionButton, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
						:Play()
				end)
				ActionButton.MouseButton1Click:Connect(function()
					if GroupInput.Locked then
						return
					end
					GroupInput.Value = Box.Text
					ConfigStore:Set(flagKey, Box.Text)
					if GroupInput.OnSubmit then
						GroupInput.OnSubmit(Box.Text)
					elseif GroupInput.Callback then
						GroupInput.Callback(Box.Text)
					end
				end)
			end

			function GroupInput:SetValue(newValue: any, silent: boolean?)
				local s = tostring(newValue or "")
				GroupInput.Value = s
				Box.Text = s
				if ClearBtn then
					ClearBtn.Visible = s ~= ""
				end
				ConfigStore:Set(flagKey, s)
				if not silent and GroupInput.Callback then
					GroupInput.Callback(s)
				end
			end
			function GroupInput:GetValue(): string
				return GroupInput.Value
			end
			function GroupInput:SetButtonText(t: string)
				if ActionButtonLabel then
					ActionButtonLabel.Text = tostring(t or "")
				end
			end
			function GroupInput:Reset()
				GroupInput:SetValue(GroupInput.Default)
			end
			function GroupInput:Serialize()
				return GroupInput.Value
			end
			function GroupInput:Deserialize(v)
				if v ~= nil then
					GroupInput:SetValue(tostring(v))
				end
			end

			Box:GetPropertyChangedSignal("Text"):Connect(function()
				GroupInput.Value = Box.Text
				if ClearBtn then
					ClearBtn.Visible = Box.Text ~= ""
				end
			end)
			Box.FocusLost:Connect(function(enterPressed)
				GroupInput:SetValue(Box.Text)
				if enterPressed and GroupInput.OnSubmit then
					GroupInput.OnSubmit(Box.Text)
				end
			end)

			GroupInput.Instance = Wrapper
			AttachElementHelpers(GroupInput, Wrapper, options)
			Flags[flagKey] = GroupInput
			if labelText then
				self:_IndexSearch(labelText, Wrapper)
			end
			return GroupInput
		end
	end
end)()

-- Module/Controls/Badge.luau
modules["Controls/Badge"] = (function()
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter

		local badgeVariants = {
			default = {
				Bg = Color3.new(1, 1, 1),
				BgTrans = 0.1,
				Text = Color3.fromRGB(14, 14, 14),
				StrokeTrans = 1,
			},
			secondary = {
				Bg = Color3.new(1, 1, 1),
				BgTrans = 0.9,
				Text = Color3.new(1, 1, 1),
				StrokeTrans = 0.88,
			},
			outline = { Bg = Color3.new(1, 1, 1), BgTrans = 1, Text = Color3.new(1, 1, 1), StrokeTrans = 0.8 },
			success = {
				Bg = Color3.fromRGB(74, 222, 128),
				BgTrans = 0.86,
				Text = Color3.fromRGB(134, 239, 172),
				StrokeTrans = 0.68,
			},
			warning = {
				Bg = Color3.fromRGB(251, 191, 36),
				BgTrans = 0.86,
				Text = Color3.fromRGB(253, 224, 71),
				StrokeTrans = 0.68,
			},
			error = {
				Bg = Color3.fromRGB(248, 113, 113),
				BgTrans = 0.86,
				Text = Color3.fromRGB(252, 165, 165),
				StrokeTrans = 0.68,
			},
		}

		local function buildBadgePill(
			parent: Instance,
			options: {
				Text: string?,
				Title: string?,
				Icon: (string | number)?,
				Variant: string?,
				Color: Color3?,
			},
			order: number?
		)
			local style = badgeVariants[options.Variant or "secondary"] or badgeVariants.secondary
			local backgroundColor = options.Color or style.Bg
			local Pill = Interface.New("Frame", {
				BackgroundColor3 = backgroundColor,
				BackgroundTransparency = if options.Color then 0.86 else style.BgTrans,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 22),
				LayoutOrder = order or 1,
				UICorner = { CornerRadius = UDim.new(1, 0) },
				UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				},
				Parent = parent,
			})
			local Stroke = Interface.New("UIStroke", {
				Color = backgroundColor,
				Transparency = if options.Color then 0.68 else style.StrokeTrans,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = Pill,
			})
			local textColor = options.Color or style.Text
			if options.Icon then
				Interface.NewIcon(options.Icon, {
					Size = UDim2.fromOffset(11, 11),
					IconColor3 = textColor,
					LayoutOrder = 1,
					Parent = Pill,
				})
			end
			local Label = Language.New("TextLabel", {
				Text = tostring(options.Text or options.Title or "Badge"),
				TextSize = 11,
				FontFace = SemiBoldInter,
				TextColor3 = textColor,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 14),
				LayoutOrder = 2,
				Parent = Pill,
			})
			return {
				Instance = Pill,
				SetText = function(_, t: string)
					Label.Text = tostring(t or "")
				end,
				SetVariant = function(_, v: string)
					local nextStyle = badgeVariants[v] or badgeVariants.secondary
					Pill.BackgroundColor3 = nextStyle.Bg
					Pill.BackgroundTransparency = nextStyle.BgTrans
					Stroke.Color = nextStyle.Bg
					Stroke.Transparency = nextStyle.StrokeTrans
					Label.TextColor3 = nextStyle.Text
				end,
			}
		end

		function Section:AddBadges(List: {
			{
				Text: string?,
				Title: string?,
				Icon: (string | number)?,
				Variant: string?,
				Color: Color3?,
			} | string
		})
			local Row = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Wraps = true,
					Padding = UDim.new(0, 6),
				},
				Parent = self.Parent,
			})
			local created = {}
			for i, item in ipairs(List or {}) do
				local options = if type(item) == "table" then item else { Text = tostring(item) }
				table.insert(created, buildBadgePill(Row, options, i))
			end
			return AttachElementHelpers({
				Instance = Row,
				Badges = created,
				Add = function(_, options)
					local b = buildBadgePill(
						Row,
						if type(options) == "table" then options else { Text = tostring(options) },
						#created + 1
					)
					table.insert(created, b)
					return b
				end,
				Clear = function(_)
					for _, child in ipairs(Row:GetChildren()) do
						if child:IsA("GuiObject") then
							child:Destroy()
						end
					end
					table.clear(created)
				end,
			}, Row)
		end

		function Section:AddBadge(Options: {
			Text: string?,
			Title: string?,
			Icon: (string | number)?,
			Variant: string?,
			Color: Color3?,
		} | string)
			local options = if type(Options) == "table" then Options else { Text = tostring(Options) }
			local row = self:AddBadges({ options })
			return row.Badges[1]
		end
	end
end)()

-- Module/Controls/Empty.luau
modules["Controls/Empty"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddEmpty(Options: {
			Title: string?,
			Desc: string?,
			Content: string?,
			Icon: (string | number)?,
			Action: { Title: string?, Text: string?, Icon: (string | number)?, Callback: (() -> ())? }?,
		}?)
			local options = Options or {}
			local Card = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.965,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.9,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 16),
					PaddingRight = UDim.new(0, 16),
					PaddingTop = UDim.new(0, 18),
					PaddingBottom = UDim.new(0, 18),
				},
				UIListLayout = {
					FillDirection = Enum.FillDirection.Vertical,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					Padding = UDim.new(0, 6),
				},
				Parent = self.Parent,
			})

			local IconWrap = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.93,
				Size = UDim2.fromOffset(34, 34),
				LayoutOrder = 1,
				UICorner = { CornerRadius = UDim.new(0, 9) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.89,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				Parent = Card,
			})
			Interface.NewIcon(options.Icon or "inbox", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(16, 16),
				IconTransparency = 0.25,
				Parent = IconWrap,
			})

			local TitleLabel = Language.New("TextLabel", {
				Text = options.Title or "Nothing here yet",
				TextSize = 13,
				FontFace = SemiBoldInter,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextWrapped = true,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 2,
				Parent = Card,
			})
			local description = options.Desc or options.Content or ""
			local DescriptionLabel = Language.New("TextLabel", {
				Text = description,
				TextSize = 12,
				FontFace = MediumInter,
				TextTransparency = 0.45,
				TextXAlignment = Enum.TextXAlignment.Center,
				TextWrapped = true,
				Visible = description ~= "",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 3,
				Parent = Card,
			})

			if type(options.Action) == "table" then
				local action = options.Action
				local ActionButton = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.9,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 26),
					Text = "",
					LayoutOrder = 4,
					UICorner = { CornerRadius = UDim.new(0, 7) },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.86,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 5),
					},
					Parent = Card,
				})
				if action.Icon then
					Interface.NewIcon(
						action.Icon,
						{ Size = UDim2.fromOffset(12, 12), LayoutOrder = 1, Parent = ActionButton }
					)
				end
				Language.New("TextLabel", {
					Text = action.Title or action.Text or "Action",
					TextSize = 12,
					FontFace = SemiBoldInter,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 16),
					LayoutOrder = 2,
					Parent = ActionButton,
				})
				ActionButton.MouseEnter:Connect(function()
					Services.TweenService
						:Create(ActionButton, DefaultTweenInfo, { BackgroundTransparency = 0.83 })
						:Play()
				end)
				ActionButton.MouseLeave:Connect(function()
					Services.TweenService
						:Create(ActionButton, DefaultTweenInfo, { BackgroundTransparency = 0.9 })
						:Play()
				end)
				ActionButton.MouseButton1Click:Connect(function()
					if type(action.Callback) == "function" then
						action.Callback()
					end
				end)
			end

			return AttachElementHelpers({
				Instance = Card,
				SetTitle = function(_, t: string)
					TitleLabel.Text = tostring(t or "")
				end,
				SetDesc = function(_, d: string)
					local s = tostring(d or "")
					DescriptionLabel.Text = s
					DescriptionLabel.Visible = s ~= ""
				end,
				SetVisible = function(_, vis: boolean)
					Card.Visible = vis == true
				end,
			}, Card, options)
		end
	end
end)()

-- Module/Controls/Table.luau
modules["Controls/Table"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddTable(Options: {
			Title: string?,
			Columns: { any },
			Rows: { any }?,
			Height: number?,
			Clickable: boolean?,
			EmptyText: string?,
			OnRowClick: ((rowData: any, rowIndex: number) -> ())?,
		})
			local options = Options or {}
			local columns = {}
			local totalWeight = 0
			for i, column in ipairs(options.Columns or {}) do
				if type(column) == "table" then
					local columnWeight = tonumber(column.Width) or 1
					totalWeight += columnWeight
					table.insert(columns, {
						Key = column.Key or i,
						Title = tostring(column.Title or column.Key or ("Column " .. i)),
						Weight = columnWeight,
						Align = column.Align or "Left",
					})
				else
					totalWeight += 1
					table.insert(columns, { Key = i, Title = tostring(column), Weight = 1, Align = "Left" })
				end
			end
			if totalWeight <= 0 then
				totalWeight = 1
			end

			local clickable = if options.Clickable ~= nil
				then options.Clickable
				else (type(options.OnRowClick) == "function")
			local currentRows = options.Rows or {}
			local selectedIndex: number? = nil

			local Card = Interface.New("Frame", {
				BackgroundColor3 = Color3.fromRGB(8, 8, 8),
				BackgroundTransparency = 0.55,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.9,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 3),
					PaddingRight = UDim.new(0, 3),
					PaddingTop = UDim.new(0, 3),
					PaddingBottom = UDim.new(0, 3),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = self.Parent,
			})

			local layoutOrder = 1
			if options.Title and options.Title ~= "" then
				local TopBar = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 28),
					LayoutOrder = layoutOrder,
					UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
					Parent = Card,
				})
				layoutOrder += 1
				Language.New("TextLabel", {
					Text = options.Title,
					TextSize = 12,
					FontFace = SemiBoldInter,
					TextTransparency = 0.25,
					TextXAlignment = Enum.TextXAlignment.Left,
					Size = UDim2.fromScale(1, 1),
					Parent = TopBar,
				})
				Interface.New("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.92,
					Size = UDim2.new(1, 0, 0, 1),
					LayoutOrder = layoutOrder,
					Parent = Card,
				})
				layoutOrder += 1
			end

			local function resolveAlign(a: string)
				if a == "Right" then
					return Enum.TextXAlignment.Right
				elseif a == "Center" then
					return Enum.TextXAlignment.Center
				end
				return Enum.TextXAlignment.Left
			end

			local HeaderRow = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.95,
				Size = UDim2.new(1, 0, 0, 26),
				LayoutOrder = layoutOrder,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 6),
				},
				Parent = Card,
			})
			layoutOrder += 1

			for i, column in ipairs(columns) do
				local widthFraction = column.Weight / totalWeight
				Language.New("TextLabel", {
					Text = column.Title,
					TextSize = 11,
					FontFace = SemiBoldInter,
					TextTransparency = 0.45,
					TextXAlignment = resolveAlign(column.Align),
					TextTruncate = Enum.TextTruncate.AtEnd,
					Size = UDim2.new(widthFraction, -6, 1, 0),
					LayoutOrder = i,
					Parent = HeaderRow,
				})
			end

			Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.92,
				Size = UDim2.new(1, 0, 0, 1),
				LayoutOrder = layoutOrder,
				Parent = Card,
			})
			layoutOrder += 1

			local Body = Interface.New("ScrollingFrame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, options.Height or 150),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.fromScale(0, 0),
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = Color3.new(1, 1, 1),
				ScrollBarImageTransparency = 0.78,
				LayoutOrder = layoutOrder,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 0) },
				Parent = Card,
			})

			local TableAPI: any = { Instance = Card }
			local rowFrames = {}

			local function updateSelectionVisuals()
				for index, rf in ipairs(rowFrames) do
					local isSel = selectedIndex == index
					rf.BackgroundTransparency = if isSel then 0.88 else 1
				end
			end

			local function renderRows()
				for _, child in ipairs(Body:GetChildren()) do
					if child:IsA("GuiObject") then
						child:Destroy()
					end
				end
				table.clear(rowFrames)

				if #currentRows == 0 then
					Interface.New("TextLabel", {
						Text = options.EmptyText or "No results.",
						TextSize = 12,
						FontFace = MediumInter,
						TextTransparency = 0.5,
						Size = UDim2.new(1, 0, 0, 44),
						Parent = Body,
					})
					return
				end

				for rowIdx, rowData in ipairs(currentRows) do
					if rowIdx > 1 then
						Interface.New("Frame", {
							BackgroundColor3 = Color3.new(1, 1, 1),
							BackgroundTransparency = 0.94,
							Size = UDim2.new(1, 0, 0, 1),
							LayoutOrder = rowIdx * 2 - 1,
							Parent = Body,
						})
					end
					local rowButton = Interface.New("TextButton", {
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = if selectedIndex == rowIdx then 0.88 else 1,
						Size = UDim2.new(1, 0, 0, 28),
						Text = "",
						AutoButtonColor = false,
						Active = clickable,
						LayoutOrder = rowIdx * 2,
						UICorner = { CornerRadius = UDim.new(0, 6) },
						UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
						UIListLayout = {
							FillDirection = Enum.FillDirection.Horizontal,
							VerticalAlignment = Enum.VerticalAlignment.Center,
							Padding = UDim.new(0, 6),
						},
						Parent = Body,
					})
					for colIdx, column in ipairs(columns) do
						local widthFraction = column.Weight / totalWeight
						local cellValue = if type(rowData) == "table"
							then (rowData[column.Key] ~= nil and rowData[column.Key] or rowData[colIdx])
							else ""
						Interface.New("TextLabel", {
							Text = tostring(cellValue or ""),
							TextSize = 12,
							FontFace = MediumInter,
							TextTransparency = 0.15,
							TextXAlignment = resolveAlign(column.Align),
							TextTruncate = Enum.TextTruncate.AtEnd,
							ClipsDescendants = true,
							Size = UDim2.new(widthFraction, -6, 1, 0),
							LayoutOrder = colIdx,
							Parent = rowButton,
						})
					end
					if clickable then
						rowButton.MouseEnter:Connect(function()
							if selectedIndex ~= rowIdx then
								Services.TweenService
									:Create(rowButton, DefaultTweenInfo, { BackgroundTransparency = 0.93 })
									:Play()
							end
						end)
						rowButton.MouseLeave:Connect(function()
							if selectedIndex ~= rowIdx then
								Services.TweenService
									:Create(rowButton, DefaultTweenInfo, { BackgroundTransparency = 1 })
									:Play()
							end
						end)
						rowButton.MouseButton1Click:Connect(function()
							if TableAPI.Locked then
								return
							end
							selectedIndex = rowIdx
							updateSelectionVisuals()
							if type(options.OnRowClick) == "function" then
								options.OnRowClick(rowData, rowIdx)
							end
						end)
					end
					rowFrames[rowIdx] = rowButton
				end
			end

			function TableAPI:SetRows(newRows: { any })
				currentRows = newRows or {}
				if selectedIndex and selectedIndex > #currentRows then
					selectedIndex = nil
				end
				renderRows()
			end
			function TableAPI:AddRow(rowData: any)
				table.insert(currentRows, rowData)
				renderRows()
			end
			function TableAPI:Clear()
				currentRows = {}
				selectedIndex = nil
				renderRows()
			end
			function TableAPI:SetSelected(index: number?)
				selectedIndex = index
				updateSelectionVisuals()
			end
			function TableAPI:GetSelected()
				return selectedIndex, if selectedIndex then currentRows[selectedIndex] else nil
			end

			renderRows()
			if options.Title then
				self:_IndexSearch(options.Title, Card)
			end
			return AttachElementHelpers(TableAPI, Card, options)
		end
	end
end)()

-- Module/Controls/Stats.luau
modules["Controls/Stats"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Radius = Runtime.Radius
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddStats(Items: {
			{
				Title: string?,
				Label: string?,
				Value: any?,
				Subtext: string?,
				Desc: string?,
				Icon: (string | number)?,
			}
		})
			local list = Items or {}
			local count = math.max(1, #list)
			local gap = 6
			local Row = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Top,
					Padding = UDim.new(0, gap),
				},
				Parent = self.Parent,
			})

			local statObjs = {}
			for i, item in ipairs(list) do
				local card = Interface.New("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.955,
					Size = UDim2.new(1 / count, -(gap * (count - 1)) / count, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = i,
					UICorner = { CornerRadius = Radius.Control },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.91,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					UIPadding = {
						PaddingLeft = UDim.new(0, 10),
						PaddingRight = UDim.new(0, 10),
						PaddingTop = UDim.new(0, 9),
						PaddingBottom = UDim.new(0, 9),
					},
					UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 3) },
					Parent = Row,
				})
				local TopRow = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 15),
					LayoutOrder = 1,
					Parent = card,
				})
				local TitleLabel = Language.New("TextLabel", {
					Text = tostring(item.Title or item.Label or "Metric"),
					TextSize = 11,
					FontFace = MediumInter,
					TextTransparency = 0.42,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Size = UDim2.new(1, if item.Icon then -18 else 0, 1, 0),
					Parent = TopRow,
				})
				if item.Icon then
					Interface.NewIcon(item.Icon, {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, 0, 0.5, 0),
						Size = UDim2.fromOffset(13, 13),
						IconTransparency = 0.4,
						Parent = TopRow,
					})
				end
				local ValueLabel = Interface.New("TextLabel", {
					Text = tostring(item.Value or "0"),
					TextSize = 18,
					FontFace = SemiBoldInter,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Size = UDim2.new(1, 0, 0, 22),
					LayoutOrder = 2,
					Parent = card,
				})
				local subtitle = tostring(item.Subtext or item.Desc or "")
				local SubtitleLabel = Language.New("TextLabel", {
					Text = subtitle,
					TextSize = 11,
					FontFace = MediumInter,
					TextTransparency = 0.5,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Visible = subtitle ~= "",
					Size = UDim2.new(1, 0, 0, 14),
					LayoutOrder = 3,
					Parent = card,
				})
				local obj = AttachElementHelpers({
					Instance = card,
					SetTitle = function(_, t: string)
						TitleLabel.Text = tostring(t or "")
					end,
					SetValue = function(_, v: any)
						ValueLabel.Text = tostring(v or "")
					end,
					SetSubtext = function(_, s: string)
						local str = tostring(s or "")
						SubtitleLabel.Text = str
						SubtitleLabel.Visible = str ~= ""
					end,
				}, card, item)
				table.insert(statObjs, obj)
			end

			return AttachElementHelpers({
				Instance = Row,
				Stats = statObjs,
			}, Row)
		end

		function Section:AddStat(Options: {
			Title: string?,
			Label: string?,
			Value: any?,
			Subtext: string?,
			Desc: string?,
			Icon: (string | number)?,
		})
			local row = self:AddStats({ Options or {} })
			return row.Stats[1]
		end
	end
end)()

-- Module/Controls/RadioGroup.luau
modules["Controls/RadioGroup"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local ConfigStore = context.ConfigStore
		local Flags = context.Flags
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddRadioGroup(
			flagName: string,
			Options: {
				Title: string?,
				Text: string?,
				Desc: string?,
				Items: { any }?,
				Values: { any }?,
				Default: string?,
				Callback: ((string) -> ())?,
			}
		)
			local options = Options or {}
			local flagKey = self.Prefix .. flagName
			local labelText = options.Title or options.Text
			local rawItems = options.Items or options.Values or {}
			local items = {}
			for _, it in ipairs(rawItems) do
				if type(it) == "table" then
					local value = tostring(it.Value or it.Title or it.Label or "")
					table.insert(items, {
						Value = value,
						Label = tostring(it.Label or it.Title or value),
						Desc = if type(it.Desc) == "string" then it.Desc else nil,
					})
				else
					local value = tostring(it)
					table.insert(items, { Value = value, Label = value, Desc = nil })
				end
			end

			local defaultValue = tostring(options.Default or (items[1] and items[1].Value) or "")
			local initialValue = tostring(ConfigStore:Get(flagKey, defaultValue))
			local radioGroup: any = {
				Type = "RadioGroup",
				Idx = flagKey,
				Default = defaultValue,
				Value = initialValue,
				Callback = options.Callback,
			}

			local Wrapper = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6) },
				Parent = self.Parent,
			})
			if labelText and labelText ~= "" then
				Language.New("TextLabel", {
					Text = labelText,
					TextSize = 13,
					FontFace = SemiBoldInter,
					TextXAlignment = Enum.TextXAlignment.Left,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = 1,
					Parent = Wrapper,
				})
			end

			local Card = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.96,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 2,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 3),
					PaddingRight = UDim.new(0, 3),
					PaddingTop = UDim.new(0, 3),
					PaddingBottom = UDim.new(0, 3),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = Wrapper,
			})

			local entries = {}
			local function updateVisuals()
				for _, entry in ipairs(entries) do
					local active = entry.Value == radioGroup.Value
					Services.TweenService
						:Create(entry.Row, DefaultTweenInfo, {
							BackgroundTransparency = if active then 0.91 else 1,
						})
						:Play()
					entry.RingStroke.Transparency = if active then 0.15 else 0.72
					entry.Dot.Visible = active
					entry.TitleLabel.TextTransparency = if active then 0 else 0.3
				end
			end

			for i, item in ipairs(items) do
				local row = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Text = "",
					AutoButtonColor = false,
					LayoutOrder = i,
					UICorner = { CornerRadius = UDim.new(0, 6) },
					UIPadding = {
						PaddingLeft = UDim.new(0, 9),
						PaddingRight = UDim.new(0, 9),
						PaddingTop = UDim.new(0, 7),
						PaddingBottom = UDim.new(0, 7),
					},
					Parent = Card,
				})
				local ring = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(0, 2),
					Size = UDim2.fromOffset(14, 14),
					UICorner = { CornerRadius = Radius.Pill },
					Parent = row,
				})
				local ringStroke = Interface.New("UIStroke", {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.72,
					Thickness = 1.4,
					Parent = ring,
				})
				local dot = Interface.New("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(6, 6),
					BackgroundColor3 = Color3.new(1, 1, 1),
					Visible = false,
					UICorner = { CornerRadius = Radius.Pill },
					Parent = ring,
				})
				local textColumn = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(22, 0),
					Size = UDim2.new(1, -22, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
					Parent = row,
				})
				local titleLabel = Language.New("TextLabel", {
					Text = item.Label,
					TextSize = 13,
					FontFace = MediumInter,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = 1,
					Parent = textColumn,
				})
				if item.Desc and item.Desc ~= "" then
					Language.New("TextLabel", {
						Text = item.Desc,
						TextSize = 11,
						FontFace = MediumInter,
						TextTransparency = 0.48,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextWrapped = true,
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						LayoutOrder = 2,
						Parent = textColumn,
					})
				end
				row.MouseEnter:Connect(function()
					if item.Value ~= radioGroup.Value then
						Services.TweenService
							:Create(row, DefaultTweenInfo, { BackgroundTransparency = 0.95 })
							:Play()
					end
				end)
				row.MouseLeave:Connect(function()
					if item.Value ~= radioGroup.Value then
						Services.TweenService:Create(row, DefaultTweenInfo, { BackgroundTransparency = 1 }):Play()
					end
				end)
				row.MouseButton1Click:Connect(function()
					if radioGroup.Locked or radioGroup.Value == item.Value then
						return
					end
					radioGroup:SetValue(item.Value)
				end)
				table.insert(
					entries,
					{ Value = item.Value, Row = row, RingStroke = ringStroke, Dot = dot, TitleLabel = titleLabel }
				)
			end

			function radioGroup:SetValue(newValue: string, silent: boolean?)
				radioGroup.Value = tostring(newValue or "")
				ConfigStore:Set(flagKey, radioGroup.Value)
				updateVisuals()
				if not silent and radioGroup.Callback then
					radioGroup.Callback(radioGroup.Value)
				end
			end
			function radioGroup:GetValue(): string
				return radioGroup.Value
			end
			function radioGroup:Reset()
				radioGroup:SetValue(radioGroup.Default)
			end
			function radioGroup:Serialize()
				return radioGroup.Value
			end
			function radioGroup:Deserialize(v)
				if v ~= nil then
					radioGroup:SetValue(tostring(v))
				end
			end

			radioGroup.Instance = Wrapper
			updateVisuals()
			AttachElementHelpers(radioGroup, Wrapper, options)
			Flags[flagKey] = radioGroup
			if labelText then
				self:_IndexSearch(labelText, Wrapper)
			end
			return radioGroup
		end
	end
end)()

-- Module/Controls/Accordion.luau
modules["Controls/Accordion"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local Language = context.Language
		local AttachElementHelpers = context.AttachElementHelpers
		local SemiBoldInter = context.SemiBoldInter
		local MediumInter = context.MediumInter

		function Section:AddAccordion(Options: {
			Items: { { Title: string, Content: string?, Desc: string?, Icon: (string | number)?, Opened: boolean? } },
			Multi: boolean?,
		})
			local options = Options or {}
			local isMulti = options.Multi == true
			local items = options.Items or {}

			local Card = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.96,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.91,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 3),
					PaddingRight = UDim.new(0, 3),
					PaddingTop = UDim.new(0, 3),
					PaddingBottom = UDim.new(0, 3),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = self.Parent,
			})

			local stateList = {}
			local function setOpen(index: number, open: boolean, instant: boolean?)
				local entry = stateList[index]
				if not entry then
					return
				end
				if open and not isMulti then
					for j, other in ipairs(stateList) do
						if j ~= index and other.Opened then
							setOpen(j, false, instant)
						end
					end
				end
				entry.Opened = open
				entry.Body.Visible = open
				local rot = if open then 180 else 0
				if instant then
					entry.Chevron.Rotation = rot
				else
					Services.TweenService:Create(entry.Chevron, DefaultTweenInfo, { Rotation = rot }):Play()
				end
			end

			for i, item in ipairs(items) do
				if i > 1 then
					Interface.New("Frame", {
						BackgroundColor3 = Color3.new(1, 1, 1),
						BackgroundTransparency = 0.93,
						Size = UDim2.new(1, -12, 0, 1),
						LayoutOrder = i * 2 - 1,
						Parent = Card,
					})
				end
				local Wrap = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = i * 2,
					UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 0) },
					Parent = Card,
				})
				local Header = Interface.New("TextButton", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 32),
					Text = "",
					AutoButtonColor = false,
					LayoutOrder = 1,
					UICorner = { CornerRadius = UDim.new(0, 6) },
					UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
					Parent = Wrap,
				})
				local leftOffset = 0
				if item.Icon then
					Interface.NewIcon(item.Icon, {
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.fromScale(0, 0.5),
						Size = UDim2.fromOffset(14, 14),
						IconTransparency = 0.3,
						Parent = Header,
					})
					leftOffset = 20
				end
				Language.New("TextLabel", {
					Text = tostring(item.Title or ("Item " .. i)),
					TextSize = 13,
					FontFace = SemiBoldInter,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Position = UDim2.fromOffset(leftOffset, 0),
					Size = UDim2.new(1, -(leftOffset + 22), 1, 0),
					Parent = Header,
				})
				local chev = Interface.NewIcon("chevron-down", {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, 0, 0.5, 0),
					Size = UDim2.fromOffset(14, 14),
					IconTransparency = 0.4,
					Parent = Header,
				})
				local Body = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Visible = false,
					LayoutOrder = 2,
					UIPadding = {
						PaddingLeft = UDim.new(0, 9 + leftOffset),
						PaddingRight = UDim.new(0, 9),
						PaddingTop = UDim.new(0, 2),
						PaddingBottom = UDim.new(0, 9),
					},
					Parent = Wrap,
				})
				local BodyLabel = Language.New("TextLabel", {
					Text = tostring(item.Content or item.Desc or ""),
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.38,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Parent = Body,
				})
				Header.MouseEnter:Connect(function()
					Services.TweenService
						:Create(Header, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
						:Play()
				end)
				Header.MouseLeave:Connect(function()
					Services.TweenService:Create(Header, DefaultTweenInfo, { BackgroundTransparency = 1 }):Play()
				end)
				stateList[i] = { Opened = false, Body = Body, BodyLbl = BodyLabel, Chevron = chev }
				Header.MouseButton1Click:Connect(function()
					setOpen(i, not stateList[i].Opened, false)
				end)
				if item.Opened then
					setOpen(i, true, true)
				end
			end

			return AttachElementHelpers({
				Instance = Card,
				Open = function(_, index: number)
					setOpen(index, true, false)
				end,
				Close = function(_, index: number)
					setOpen(index, false, false)
				end,
				Toggle = function(_, index: number)
					if stateList[index] then
						setOpen(index, not stateList[index].Opened, false)
					end
				end,
				SetContent = function(_, index: number, content: string)
					if stateList[index] then
						stateList[index].BodyLbl.Text = tostring(content or "")
					end
				end,
			}, Card, options)
		end
	end
end)()

-- Module/Controls/Skeleton.luau
modules["Controls/Skeleton"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Radius = Runtime.Radius
	local watchVisibility = Runtime.watchVisibility
	local Interface = modules["Core/Interface"]

	return function(Section, context)
		local AttachElementHelpers = context.AttachElementHelpers

		function Section:AddSkeleton(Options: { Lines: number?, Height: number?, Avatar: boolean? }?)
			local options = Options or {}
			local lines = math.max(1, math.floor(tonumber(options.Lines) or 3))
			local lineHeight = tonumber(options.Height) or 12

			local Card = Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.965,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.92,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = {
					PaddingLeft = UDim.new(0, 12),
					PaddingRight = UDim.new(0, 12),
					PaddingTop = UDim.new(0, 11),
					PaddingBottom = UDim.new(0, 11),
				},
				Parent = self.Parent,
			})

			local bars = {}
			local leftPad = 0
			if options.Avatar then
				local av = Interface.New("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.9,
					Size = UDim2.fromOffset(32, 32),
					UICorner = { CornerRadius = Radius.Pill },
					Parent = Card,
				})
				table.insert(bars, av)
				leftPad = 42
			end

			local Stack = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(leftPad, 0),
				Size = UDim2.new(1, -leftPad, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 7) },
				Parent = Card,
			})

			for i = 1, lines do
				local widthScale = if i == 1 then 0.55 elseif i == lines then 0.72 else 1
				local bar = Interface.New("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.9,
					Size = UDim2.new(widthScale, 0, 0, lineHeight),
					LayoutOrder = i,
					UICorner = { CornerRadius = UDim.new(0, 5) },
					Parent = Stack,
				})
				table.insert(bars, bar)
			end

			local alive, shown = true, false
			watchVisibility(Card, function(value)
				shown = value
			end)
			Card.AncestryChanged:Connect(function(_, parent)
				if not parent then
					alive = false
				end
			end)
			task.spawn(function()
				local pulseInfo = TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				local bright = false
				while alive and Card.Parent do
					if shown then
						bright = not bright
						local targetTransparency = if bright then 0.84 else 0.93
						for _, bar in ipairs(bars) do
							if bar and bar.Parent then
								Services.TweenService
									:Create(bar, pulseInfo, { BackgroundTransparency = targetTransparency })
									:Play()
							end
						end
					end
					task.wait(0.88)
				end
			end)

			return AttachElementHelpers({
				Instance = Card,
				SetVisible = function(_, vis: boolean)
					Card.Visible = vis == true
				end,
			}, Card, options)
		end
	end
end)()

-- Module/Controls/Section.luau
modules["Controls/Section"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local GetViewportSize = Runtime.GetViewportSize
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]
	local Input = modules["Core/Input"]
	local InputUtils = Input.InputUtils
	local installLayout = modules["Controls/Layout"]
	local installText = modules["Controls/Text"]
	local installButton = modules["Controls/Button"]
	local installToggle = modules["Controls/Toggle"]
	local installMedia = modules["Controls/Media"]
	local installDropdown = modules["Controls/Dropdown"]
	local installInput = modules["Controls/Input"]
	local installSlider = modules["Controls/Slider"]
	local installKeybind = modules["Controls/Keybind"]
	local installColorPicker = modules["Controls/ColorPicker"]
	local installCodeView = modules["Controls/CodeView"]
	local installViewport = modules["Controls/Viewport"]
	local installPagination = modules["Controls/Pagination"]
	local installTabs = modules["Controls/Tabs"]
	local installAlert = modules["Controls/Alert"]
	local installToggleGroup = modules["Controls/ToggleGroup"]
	local installInputGroup = modules["Controls/InputGroup"]
	local installBadge = modules["Controls/Badge"]
	local installEmpty = modules["Controls/Empty"]
	local installTable = modules["Controls/Table"]
	local installStats = modules["Controls/Stats"]
	local installRadioGroup = modules["Controls/RadioGroup"]
	local installAccordion = modules["Controls/Accordion"]
	local installSkeleton = modules["Controls/Skeleton"]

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
end)()

-- Module/Window/Header.luau
modules["Window/Header"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Icons = Assets.Icons
	local Interface = modules["Core/Interface"]
	local Background = modules["Window/Background"]

	return function(MainFrame, Language, Options, WindowRadius, AcrylicEnabled, Title, Logo)
		local header = {}
		local TopBarHeight = 42
		local TopBar = Interface.New("Frame", {
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			BackgroundTransparency = if AcrylicEnabled then 1 else 0,
			Size = UDim2.new(1, 0, 0, TopBarHeight),
			ZIndex = 2,
			UICorner = { CornerRadius = WindowRadius },
			Parent = MainFrame,
		})
		local TopBarCover = Interface.New("Frame", {
			BackgroundColor3 = Color3.fromRGB(24, 24, 24),
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, math.min(18, WindowRadius.Offset)),
			Visible = not AcrylicEnabled,
			ZIndex = 1,
			Parent = TopBar,
		})
		Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.91,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 1),
			Visible = true,
			ZIndex = 3,
			Parent = TopBar,
		})
		header.Icon = Interface.NewIcon(Logo, {
			Name = "Logo",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			ZIndex = 3,
			Parent = TopBar,
		})

		local LogoAnimation = Background.CreateLogoAnimation(MainFrame, function()
			return header.Icon
		end, Options.logoAnimated)
		local HeaderSemiBold = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
		local HeaderMedium = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

		local TitleHolder = Interface.New("Frame", {
			Name = "TitleHolder",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 40, 0.5, 0),
			Size = UDim2.new(1, -245, 0, 22),
			ClipsDescendants = true,
			ZIndex = 3,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				Padding = UDim.new(0, 6),
			},
			Parent = TopBar,
		})
		local TitleLabel = Language.New("TextLabel", {
			Name = "TitleText",
			Text = Title,
			TextSize = 15,
			FontFace = HeaderSemiBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromScale(0, 1),
			LayoutOrder = 1,
			ZIndex = 3,
			Parent = TitleHolder,
		})

		local rawSubtitle = if Options.Subtitle ~= nil then Options.Subtitle else Options.Author
		local subtitleOptions = if type(rawSubtitle) == "table" then rawSubtitle else nil
		local subtitleMessages: { string } = {}
		if subtitleOptions then
			local entries = subtitleOptions.Texts or subtitleOptions.Messages or subtitleOptions
			for _, entry in ipairs(entries :: any) do
				local message = tostring(entry or "")
				if message ~= "" then
					table.insert(subtitleMessages, message)
				end
			end
		elseif type(rawSubtitle) == "string" and rawSubtitle ~= "" then
			subtitleMessages[1] = rawSubtitle
		end

		local running = true
		if #subtitleMessages > 0 then
			Interface.New("TextLabel", {
				Name = "SepText",
				Text = "|",
				TextSize = 13,
				FontFace = HeaderMedium,
				TextColor3 = Color3.fromRGB(110, 110, 115),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromScale(0, 1),
				LayoutOrder = 2,
				ZIndex = 3,
				Parent = TitleHolder,
			})
			local SubtitleLabel = Interface.New("TextLabel", {
				Name = "SubtitleText",
				Text = if #subtitleMessages > 1 then "" else subtitleMessages[1],
				TextSize = 12,
				FontFace = HeaderMedium,
				TextColor3 = Color3.fromRGB(185, 185, 190),
				TextXAlignment = Enum.TextXAlignment.Left,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromScale(0, 1),
				LayoutOrder = 3,
				ZIndex = 3,
				Parent = TitleHolder,
			})
			if #subtitleMessages > 1 then
				local typeSpeed = math.max(0.02, tonumber(subtitleOptions and subtitleOptions.TypeSpeed) or 0.055)
				local eraseSpeed =
					math.max(0.02, tonumber(subtitleOptions and subtitleOptions.EraseSpeed) or 0.03)
				local holdTime = math.max(0.2, tonumber(subtitleOptions and subtitleOptions.HoldTime) or 1.8)
				local function showCharacters(message, length, delay)
					while running and not MainFrame.Visible do
						task.wait(0.3)
					end
					if not running then
						return false
					end
					local boundary = utf8.offset(message, length + 1)
					SubtitleLabel.Text = if boundary then message:sub(1, boundary - 1) else message
					task.wait(delay)
					return running
				end
				task.spawn(function()
					while running do
						for _, message in ipairs(subtitleMessages) do
							local length = utf8.len(message) or 0
							for index = 1, length do
								if not showCharacters(message, index, typeSpeed) then
									return
								end
							end
							task.wait(holdTime)
							for index = length - 1, 0, -1 do
								if not showCharacters(message, index, eraseSpeed) then
									return
								end
							end
						end
					end
				end)
			end
		end

		local TopButtons = Interface.New("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 4,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 4),
			},
			UIPadding = {
				PaddingBottom = UDim.new(0, 6),
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 6),
			},
			Parent = TopBar,
		})

		local function CreateTopButton(IconName: string, Order: number, Callback: (() -> ())?)
			local button = Interface.New("ImageButton", {
				LayoutOrder = Order,
				Size = UDim2.fromOffset(26, 26),
				UIPadding = {
					PaddingBottom = UDim.new(0, 5),
					PaddingLeft = UDim.new(0, 5),
					PaddingRight = UDim.new(0, 5),
					PaddingTop = UDim.new(0, 5),
				},
				Parent = TopButtons,
			})
			local icon = Interface.NewIcon(IconName, {
				IconTransparency = 0.45,
				Size = UDim2.fromScale(1, 1),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				Parent = button,
			})
			button.MouseEnter:Connect(function()
				Services.TweenService
					:Create(
						icon,
						DefaultTweenInfo,
						Icons.ResolveProperties(icon.ClassName, { IconTransparency = 0.1 })
					)
					:Play()
			end)
			button.MouseLeave:Connect(function()
				Services.TweenService
					:Create(
						icon,
						DefaultTweenInfo,
						Icons.ResolveProperties(icon.ClassName, { IconTransparency = 0.45 })
					)
					:Play()
			end)
			if Callback then
				button.MouseButton1Click:Connect(Callback)
			end
			return button, icon
		end

		function header:Destroy()
			running = false
			LogoAnimation:Destroy()
		end

		function header:SetAcrylic(enabled)
			TopBar.BackgroundTransparency = if enabled then 1 else 0
			TopBarCover.Visible = not enabled
		end

		header.Frame = TopBar
		header.Height = TopBarHeight
		header.LogoAnimation = LogoAnimation
		header.Title = TitleLabel
		header.TitleHolder = TitleHolder
		header.Buttons = TopButtons
		header.AddButton = CreateTopButton
		header.Medium = HeaderMedium
		header.SemiBold = HeaderSemiBold
		return header
	end
end)()

-- Module/Window/Footer.luau
modules["Window/Footer"] = (function()
	local Host = modules["Core/Host"]
	local IdentifyExecutorName = Host.IdentifyExecutorName
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local LocalPlayer = Runtime.LocalPlayer
	local Radius = Runtime.Radius
	local TrackConnection = Runtime.TrackConnection
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]

	return function(WindowAPI, MainFrame, Options, ShowFooter, WindowConnections)
		Interface.New("Frame", {
			Name = "FooterDivider",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.91,
			Position = UDim2.new(0, 0, 1, -38),
			Size = UDim2.new(1, 0, 0, 1),
			Visible = ShowFooter,
			ZIndex = 3,
			Parent = MainFrame,
		})
		local FooterFrame = Interface.New("Frame", {
			Name = "FooterFrame",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 0, 1, -37),
			Size = UDim2.new(1, 0, 0, 37),
			Visible = ShowFooter,
			ZIndex = 3,
			Parent = MainFrame,
		})

		local userOptions = if type(Options.User) == "table" then Options.User else {}
		local showUser = userOptions.Enabled ~= false
		local isAnonymous = userOptions.Anonymous == true
		local MediumFooterFont = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

		local UserContainer = Interface.New("Frame", {
			Name = "UserContainer",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.new(0, 190, 0, 26),
			BackgroundTransparency = 1,
			Visible = showUser,
			Parent = FooterFrame,
		})
		local AvatarImage = Interface.New("ImageLabel", {
			Name = "AvatarImage",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = Color3.fromRGB(28, 28, 32),
			BackgroundTransparency = 0.2,
			ScaleType = Enum.ScaleType.Fit,
			Image = "",
			UICorner = { CornerRadius = Radius.Pill },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = UserContainer,
		})
		if
			ShowFooter
			and showUser
			and not isAnonymous
			and LocalPlayer
			and LocalPlayer.UserId
			and LocalPlayer.UserId > 0
		then
			task.spawn(function()
				local ok, thumbnail = pcall(
					Services.Players.GetUserThumbnailAsync,
					Services.Players,
					LocalPlayer.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size48x48
				)
				if ok and thumbnail and thumbnail ~= "" and AvatarImage and AvatarImage.Parent then
					AvatarImage.Image = thumbnail
				end
			end)
		end
		local playerName = if isAnonymous
			then "Anonymous"
			else ((LocalPlayer and (LocalPlayer.DisplayName or LocalPlayer.Name)) or "User")
		Interface.New("TextLabel", {
			Name = "UserNameLabel",
			FontFace = MediumFooterFont,
			Text = "Welcome, " .. playerName,
			TextColor3 = Color3.fromRGB(215, 215, 220),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 32, 0.5, 0),
			Size = UDim2.new(1, -32, 1, 0),
			Parent = UserContainer,
		})

		local BadgesContainer = Interface.New("Frame", {
			Name = "BadgesContainer",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.new(1, -210, 0, 24),
			BackgroundTransparency = 1,
			Parent = FooterFrame,
			UIListLayout = {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
			},
		})

		local function CreateFooterBadge(options: {
			Title: string?,
			Text: string?,
			Icon: (string | number)?,
			Color: Color3?,
			LayoutOrder: number?,
		})
			local textColor = options.Color or Color3.fromRGB(195, 195, 200)
			local BadgeFrame = Interface.New("Frame", {
				Name = "FooterBadge",
				LayoutOrder = options.LayoutOrder or 0,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 22),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.945,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.9,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				UIPadding = { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) },
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 4),
				},
				Parent = BadgesContainer,
			})
			if options.Icon and options.Icon ~= "" then
				Interface.NewIcon(NormalizeIcon(options.Icon), {
					Size = UDim2.fromOffset(12, 12),
					IconColor3 = textColor,
					IconTransparency = 0.15,
					LayoutOrder = 1,
					Parent = BadgeFrame,
				})
			end
			local BadgeText = Interface.New("TextLabel", {
				FontFace = MediumFooterFont,
				Text = tostring(options.Title or options.Text or "Badge"),
				TextColor3 = textColor,
				TextSize = 11,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				LayoutOrder = 2,
				Parent = BadgeFrame,
			})
			return {
				Instance = BadgeFrame,
				Label = BadgeText,
				SetText = function(_, t: string)
					BadgeText.Text = tostring(t)
				end,
				SetColor = function(_, c: Color3)
					BadgeText.TextColor3 = c
				end,
				Destroy = function(_)
					BadgeFrame:Destroy()
				end,
			}
		end

		local hostName = if Options.ExecutorBadge == true then IdentifyExecutorName() else ""
		local ExecBadge = CreateFooterBadge({
			Title = hostName,
			Icon = "cpu",
			LayoutOrder = 10,
		})
		ExecBadge.Instance.Visible = Options.ExecutorBadge == true

		local FpsBadge = CreateFooterBadge({
			Title = "60 FPS",
			Icon = "activity",
			LayoutOrder = 20,
		})
		if Options.FpsBadge == false then
			FpsBadge.Instance.Visible = false
		end

		if ShowFooter and Options.FpsBadge ~= false then
			local fpsAlive = true
			TrackConnection(
				MainFrame.Destroying:Connect(function()
					fpsAlive = false
				end),
				WindowConnections
			)
			task.spawn(function()
				local runService = Services.RunService
				while fpsAlive and MainFrame.Parent do
					if MainFrame.Visible and FpsBadge.Instance.Visible then
						local dt = runService.RenderStepped:Wait()
						if fpsAlive and dt and dt > 0 then
							FpsBadge:SetText(tostring(math.floor(1 / dt + 0.5)) .. " FPS")
						end
					end
					task.wait(0.8)
				end
			end)
		end

		WindowAPI.Footer = FooterFrame
		WindowAPI.ExecBadge = ExecBadge
		WindowAPI.FpsBadge = FpsBadge
		function WindowAPI:AddBadge(badgeConfig: {
			Title: string?,
			Text: string?,
			Icon: (string | number)?,
			Color: Color3?,
			LayoutOrder: number?,
		})
			return CreateFooterBadge(badgeConfig or {})
		end
		WindowAPI.Badge = WindowAPI.AddBadge
	end
end)()

-- Module/Window/Sheet.luau
modules["Window/Sheet"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Interface = modules["Core/Interface"]

	local HeaderSemiBold = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)

	return function(WindowAPI, MainFrame, WindowRadius, Language, SectionClass, GetElementSpacing)
		function WindowAPI:CreateSheet(SheetOpts: {
			Title: string?,
			Desc: string?,
			Width: number?,
			Icon: (string | number)?,
		}?)
			local options = SheetOpts or {}
			local sheetWidth = math.clamp(tonumber(options.Width) or 280, 180, 520)

			local sheetInset = 6
			local sheetRadius = UDim.new(0, math.max(8, WindowRadius.Offset - sheetInset))

			local Backdrop = Interface.New("TextButton", {
				Name = "StealthxSheetBackdrop",
				BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Text = "",
				AutoButtonColor = false,
				Visible = false,
				ClipsDescendants = true,
				ZIndex = 40,
				UICorner = { CornerRadius = WindowRadius },
				Parent = MainFrame,
			})

			local Panel = Interface.New("Frame", {
				Name = "SheetPanel",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, sheetWidth + 12, 0, sheetInset),
				Size = UDim2.new(0, sheetWidth, 1, -(sheetInset * 2)),
				BackgroundColor3 = Color3.fromRGB(14, 14, 14),
				BackgroundTransparency = 0.04,
				ZIndex = 42,
				UICorner = { CornerRadius = sheetRadius },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				Parent = Backdrop,
			})

			local Header = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 48),
				ZIndex = 43,
				UIPadding = {
					PaddingLeft = UDim.new(0, 14),
					PaddingRight = UDim.new(0, 12),
					PaddingTop = UDim.new(0, 10),
					PaddingBottom = UDim.new(0, 8),
				},
				Parent = Panel,
			})
			local TitleStack = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -30, 1, 0),
				ZIndex = 43,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Vertical,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 2),
				},
				Parent = Header,
			})
			local TitleLabel = Language.New("TextLabel", {
				Text = options.Title or "Inspector",
				TextSize = 14,
				FontFace = HeaderSemiBold,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Size = UDim2.new(1, 0, 0, 16),
				ZIndex = 43,
				Parent = TitleStack,
			})
			local descStr = tostring(options.Desc or "")
			local DescriptionLabel = Language.New("TextLabel", {
				Text = descStr,
				TextSize = 11,
				FontFace = Fonts.Inter,
				TextTransparency = 0.45,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Visible = descStr ~= "",
				Size = UDim2.new(1, 0, 0, 14),
				ZIndex = 43,
				Parent = TitleStack,
			})
			local CloseButton = Interface.New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				Size = UDim2.fromOffset(24, 24),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.94,
				Text = "",
				ZIndex = 44,
				UICorner = { CornerRadius = UDim.new(0, 6) },
				Parent = Header,
			})
			Interface.NewIcon("x", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(13, 13),
				ZIndex = 45,
				Parent = CloseButton,
			})
			Interface.New("Frame", {
				Position = UDim2.fromOffset(0, 48),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.91,
				ZIndex = 43,
				Parent = Panel,
			})

			local Body = Interface.New("ScrollingFrame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, 50),
				Size = UDim2.new(1, 0, 1, -50),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.fromScale(0, 0),
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = Color3.new(1, 1, 1),
				ScrollBarImageTransparency = 0.78,
				ZIndex = 43,
				UIPadding = {
					PaddingLeft = UDim.new(0, 12),
					PaddingRight = UDim.new(0, 12),
					PaddingTop = UDim.new(0, 10),
					PaddingBottom = UDim.new(0, 12),
				},
				UIListLayout = {
					FillDirection = Enum.FillDirection.Vertical,
					Padding = UDim.new(0, GetElementSpacing()),
				},
				Parent = Panel,
			})

			local SheetAPI = SectionClass.new(Body, "Sheet_")
			SheetAPI.Backdrop = Backdrop
			SheetAPI.Panel = Panel
			SheetAPI.Opened = false

			function SheetAPI:Open()
				SheetAPI.Opened = true
				Backdrop.Visible = true
				Services.TweenService
					:Create(
						Backdrop,
						TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ BackgroundTransparency = 0.45 }
					)
					:Play()
				Services.TweenService
					:Create(
						Panel,
						TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ Position = UDim2.new(1, -sheetInset, 0, sheetInset) }
					)
					:Play()
			end
			function SheetAPI:Close()
				SheetAPI.Opened = false
				Services.TweenService
					:Create(
						Backdrop,
						TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
						{ BackgroundTransparency = 1 }
					)
					:Play()
				local closeTween = Services.TweenService:Create(
					Panel,
					TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
					{ Position = UDim2.new(1, sheetWidth + 12, 0, sheetInset) }
				)
				closeTween:Play()
				closeTween.Completed:Once(function()
					if not SheetAPI.Opened then
						Backdrop.Visible = false
					end
				end)
			end
			function SheetAPI:SetTitle(t: string)
				TitleLabel.Text = tostring(t or "")
			end
			function SheetAPI:SetDesc(d: string)
				local s = tostring(d or "")
				DescriptionLabel.Text = s
				DescriptionLabel.Visible = s ~= ""
			end

			CloseButton.MouseButton1Click:Connect(function()
				SheetAPI:Close()
			end)
			Backdrop.MouseButton1Click:Connect(function()
				SheetAPI:Close()
			end)
			return SheetAPI
		end
	end
end)()

-- Module/Window/Profiles.luau
modules["Window/Profiles"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Storage = modules["Core/Storage"]
	local HasFS = Storage.HasFS
	local SafeIsFile = Storage.SafeIsFile
	local SafeReadFile = Storage.SafeReadFile
	local SafeWriteFile = Storage.SafeWriteFile
	local SafeDelFile = Storage.SafeDelFile
	local SafeListFiles = Storage.SafeListFiles
	local EnsureFolder = Storage.EnsureFolder

	local function profileName(name)
		local trimmed = tostring(name or ""):match("^%s*(.-)%s*$")
		if trimmed:find("[^%w_%-%s]") then
			return ""
		end
		return trimmed
	end

	return function(WindowAPI, navigation)
		local ConfigFolder = navigation.ConfigFolder
		local Flags = navigation.Flags
		local Sonner = navigation.Sonner
		local ProfilesDir = ConfigFolder .. "/Configs"
		local AutoloadFile = ConfigFolder .. "/Autoload.txt"

		function WindowAPI:ListConfigs(): { string }
			if not HasFS then
				return {}
			end
			EnsureFolder(ProfilesDir)
			local names = {}
			for _, f in ipairs(SafeListFiles(ProfilesDir)) do
				local name = tostring(f):gsub("\\", "/"):match("([^/]+)%.json$")
				if name then
					table.insert(names, name)
				end
			end
			table.sort(names)
			return names
		end

		local PendingConfigValues: { [string]: any } = {}
		local function ApplyPendingConfig()
			if not next(PendingConfigValues) then
				return
			end
			-- Toggle callbacks may read other controls, so restore their values last.
			local deferredToggles = {}
			for flagName, value in pairs(PendingConfigValues) do
				local control = Flags[flagName]
				if control and control.Deserialize then
					PendingConfigValues[flagName] = nil
					if control.Type == "Toggle" or control.Type == "Checkbox" then
						table.insert(deferredToggles, { control = control, value = value })
					else
						pcall(control.Deserialize, control, value)
					end
				end
			end
			for _, item in ipairs(deferredToggles) do
				pcall(item.control.Deserialize, item.control, item.value)
			end
		end

		function WindowAPI:SaveConfig(ProfileName: string): boolean
			if not HasFS then
				Sonner.error("Profiles need file access on this device.")
				return false
			end
			local clean = profileName(ProfileName)
			if clean == "" then
				Sonner.warning("Give your profile a name first.")
				return false
			end
			-- Include default values from unopened visible tabs before serializing a profile.
			for _, tab in pairs(self.Tabs) do
				if tab.Visible ~= false and tab._LazyBuilder and not tab._Loaded then
					if tab._Loading or not tab:EnsureLoaded() then
						Sonner.warning("A tab is still loading or could not open. Try saving again.")
						return false
					end
				end
			end
			EnsureFolder(ProfilesDir)
			local payload = {}
			for flagName, value in pairs(PendingConfigValues) do
				payload[flagName] = value
			end
			for flagName, control in pairs(Flags) do
				if control.Serialize then
					payload[flagName] = control:Serialize()
				end
			end
			local ok =
				SafeWriteFile(ProfilesDir .. "/" .. clean .. ".json", Services.HttpService:JSONEncode(payload))
			if ok then
				Sonner.success("Saved “" .. clean .. "”.")
			else
				Sonner.error("Couldn't save this profile. Check file access and try again.")
			end
			return ok
		end

		function WindowAPI:LoadConfig(ProfileName: string): boolean
			if not HasFS then
				Sonner.error("Profiles need file access on this device.")
				return false
			end
			local clean = profileName(ProfileName)
			if clean == "" then
				return false
			end
			local path = ProfilesDir .. "/" .. clean .. ".json"
			if not SafeIsFile(path) then
				Sonner.warning("Profile “" .. clean .. "” not found.")
				return false
			end
			local readSuccess, raw = SafeReadFile(path)
			local ok, data = pcall(function()
				return Services.HttpService:JSONDecode(raw or "")
			end)
			if not readSuccess or not ok or type(data) ~= "table" then
				Sonner.error("Can't read this profile. Try another one.")
				return false
			end
			table.clear(PendingConfigValues)
			for flagName, value in pairs(data) do
				PendingConfigValues[flagName] = value
			end
			ApplyPendingConfig()
			if next(PendingConfigValues) and navigation.prepareTabs then
				navigation.prepareTabs()
			end
			Sonner.success("Loaded “" .. clean .. "”.")
			return true
		end

		function WindowAPI:DeleteConfig(ProfileName: string): boolean
			if not HasFS then
				return false
			end
			local clean = profileName(ProfileName)
			if clean == "" then
				return false
			end
			local path = ProfilesDir .. "/" .. clean .. ".json"
			if SafeIsFile(path) and SafeDelFile(path) then
				Sonner.info("Deleted “" .. tostring(ProfileName) .. "”.")
				return true
			end
			return false
		end

		function WindowAPI:LoadAutoloadConfig()
			if HasFS and SafeIsFile(AutoloadFile) then
				local ok, name = SafeReadFile(AutoloadFile)
				if ok and type(name) == "string" then
					local clean = name:gsub("^%s+", ""):gsub("%s+$", "")
					if clean ~= "" then
						self:LoadConfig(clean)
					end
				end
			end
		end

		function WindowAPI:BuildConfigSection(TabAPI)
			local settings = TabAPI:AddLeftSection("Interface")
			settings:AddDropdown("_StealthxDPI", {
				Text = "Menu Scale",
				Values = { "75%", "100%", "125%", "150%" },
				Default = "100%",
				Callback = function(v)
					self:SetDPIScale(v)
				end,
			})
			settings:AddKeybind("_StealthxMenuKey", {
				Text = "Menu Key",
				Default = navigation.getToggleKey() or Enum.KeyCode.RightControl,
				Mode = "Toggle",
				ChangedCallback = function(k)
					self:SetToggleKey(k :: Enum.KeyCode?)
				end,
			})
			settings:AddToggle("_StealthxAcrylic", {
				Text = "Glass Effect",
				Default = navigation.isAcrylic(),
				Callback = function(v)
					self:SetAcrylic(v)
				end,
			})
			settings:AddSlider("_StealthxAcrylicTrans", {
				Text = "Menu Transparency",
				Min = 0,
				Max = 0.85,
				Default = navigation.getTransparency(),
				Rounding = 2,
				Callback = function(v)
					self:SetAcrylicTransparency(v)
				end,
			})
			settings:AddDivider()
			settings:AddButton("Unload Menu", function()
				self:Unload()
			end)

			if not HasFS then
				return settings
			end
			local profiles = TabAPI:AddRightSection("Profiles")
			local nameInput =
				profiles:AddInput("_CfgName", { Text = "Profile Name", Placeholder = "e.g. Striker" })
			local selectedProfile = nil
			local profileDropdown = profiles:AddDropdown("_CfgSelect", {
				Text = "Saved Profiles",
				Values = self:ListConfigs(),
				AllowNull = true,
				Callback = function(v)
					selectedProfile = v
				end,
			})
			local function RefreshList()
				profileDropdown:SetValues(self:ListConfigs())
			end
			profiles:AddButton("Save Profile", function()
				local target = if nameInput.Value ~= "" then nameInput.Value else selectedProfile
				if target and self:SaveConfig(target) then
					RefreshList()
				end
			end)
			profiles:AddButton("Load Profile", function()
				if selectedProfile then
					self:LoadConfig(selectedProfile)
				else
					Sonner.warning("Pick a profile first.")
				end
			end)
			profiles:AddButton("Auto Load Profile", function()
				if selectedProfile and HasFS then
					EnsureFolder(ConfigFolder)
					local wrote = SafeWriteFile(AutoloadFile, selectedProfile)
					if wrote then
						Sonner.success("“" .. tostring(selectedProfile) .. "” will load at startup.")
					else
						Sonner.error("Couldn't save your startup profile.")
					end
				elseif not selectedProfile then
					Sonner.warning("Pick a profile first.")
				else
					Sonner.error("Profiles need file access on this device.")
				end
			end)
			profiles:AddButton("Delete Profile", function()
				if selectedProfile and self:DeleteConfig(selectedProfile) then
					selectedProfile = nil
					RefreshList()
				end
			end)
			return settings, profiles
		end

		navigation.pendingValues = PendingConfigValues
		navigation.applyPendingConfig = ApplyPendingConfig
	end
end)()

-- Module/Window/Tabs.luau
modules["Window/Tabs"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local TrackConnection = Runtime.TrackConnection
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Icons = Assets.Icons
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]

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
end)()

-- Module/Window/TabGroups.luau
modules["Window/TabGroups"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Icons = Assets.Icons
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]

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
end)()

-- Module/Window/Search.luau
modules["Window/Search"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local TrackConnection = Runtime.TrackConnection
	local Assets = modules["Core/Assets"]
	local Icons = Assets.Icons
	local Interface = modules["Core/Interface"]

	return function(WindowAPI, navigation)
		local Options = navigation.Options
		local ModalController = navigation.ModalController
		local Language = navigation.Language
		local SearchIndex = navigation.SearchIndex
		local MainFrame = navigation.MainFrame
		local WindowConnections = navigation.WindowConnections
		local TopButtons = navigation.TopButtons
		local HeaderMedium = navigation.HeaderMedium
		local HeaderSemiBold = navigation.HeaderSemiBold

		local CustomCommands = {}
		function WindowAPI:AddCommand(commandOptions: {
			Title: string,
			Desc: string?,
			Group: string?,
			Icon: (string | number)?,
			Shortcut: string?,
			Callback: () -> (),
		})
			if type(commandOptions) == "table" and type(commandOptions.Title) == "string" then
				table.insert(CustomCommands, commandOptions)
			end
		end

		if Options.ShowSearch ~= false then
			local showSearch
			local function createSearch()
				local SearchModal = ModalController:CreateModal("Quick Actions", "search")
				SearchModal.Frame.Size = UDim2.fromScale(0.62, 0.65)
				local SearchBox = Interface.New("TextBox", {
					BackgroundColor3 = Color3.fromRGB(10, 10, 10),
					BackgroundTransparency = 0.35,
					Size = UDim2.new(1, 0, 0, 32),
					Text = "",
					PlaceholderText = "Search features and shortcuts…",
					PlaceholderColor3 = Color3.fromRGB(130, 130, 135),
					TextSize = 14,
					TextXAlignment = Enum.TextXAlignment.Left,
					LayoutOrder = -1,
					UICorner = { CornerRadius = Radius.Control },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.89,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
					Parent = SearchModal.Container,
				})
				Language.Watch(SearchBox, function()
					SearchBox.PlaceholderText = Language.Translate("Search features and shortcuts…")
				end)
				local ResultsList = Interface.New("Frame", {
					BackgroundTransparency = 1,
					AutomaticSize = Enum.AutomaticSize.Y,
					Size = UDim2.fromScale(1, 0),
					UIListLayout = { Padding = UDim.new(0, 5) },
					Parent = SearchModal.Container,
				})

				local topAction: (() -> ())? = nil
				local function RenderResults(query: string)
					for _, child in ipairs(ResultsList:GetChildren()) do
						if child:IsA("GuiObject") then
							child:Destroy()
						end
					end
					topAction = nil
					local searchText = query:lower()
					local count = 0

					for _, command in ipairs(CustomCommands) do
						local groupName = tostring(command.Group or "Command")
						if
							searchText == ""
							or command.Title:lower():find(searchText, 1, true)
							or Language.Translate(command.Title):lower():find(searchText, 1, true)
							or groupName:lower():find(searchText, 1, true)
						then
							count += 1
							if count > 40 then
								break
							end
							local function runCmd()
								SearchModal:Close()
								if type(command.Callback) == "function" then
									command.Callback()
								end
							end
							if not topAction then
								topAction = runCmd
							end
							local RowButton = Interface.New("TextButton", {
								BackgroundColor3 = Color3.new(1, 1, 1),
								BackgroundTransparency = 0.945,
								Size = UDim2.new(1, 0, 0, 32),
								Text = "",
								UICorner = { CornerRadius = Radius.Control },
								UIStroke = {
									Color = Color3.new(1, 1, 1),
									Transparency = 0.89,
									Thickness = 1,
									ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
								},
								UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
								Parent = ResultsList,
							})
							local leftPad = 0
							if command.Icon then
								Interface.NewIcon(command.Icon, {
									AnchorPoint = Vector2.new(0, 0.5),
									Position = UDim2.fromScale(0, 0.5),
									Size = UDim2.fromOffset(13, 13),
									IconTransparency = 0.2,
									Parent = RowButton,
								})
								leftPad = 20
							end
							Language.New("TextLabel", {
								Text = command.Title,
								TextSize = 13,
								FontFace = HeaderSemiBold,
								TextXAlignment = Enum.TextXAlignment.Left,
								Position = UDim2.fromOffset(leftPad, 0),
								Size = UDim2.new(0.66, -leftPad, 1, 0),
								TextTruncate = Enum.TextTruncate.AtEnd,
								Parent = RowButton,
							})
							Interface.New("TextLabel", {
								Text = command.Shortcut or Language.Translate(groupName),
								TextSize = 11,
								TextColor3 = Color3.fromRGB(175, 175, 180),
								TextXAlignment = Enum.TextXAlignment.Right,
								AnchorPoint = Vector2.new(1, 0),
								Position = UDim2.fromScale(1, 0),
								Size = UDim2.new(0.32, 0, 1, 0),
								TextTruncate = Enum.TextTruncate.AtEnd,
								Parent = RowButton,
							})
							RowButton.MouseEnter:Connect(function()
								Services.TweenService
									:Create(RowButton, DefaultTweenInfo, { BackgroundTransparency = 0.88 })
									:Play()
							end)
							RowButton.MouseLeave:Connect(function()
								Services.TweenService
									:Create(RowButton, DefaultTweenInfo, { BackgroundTransparency = 0.945 })
									:Play()
							end)
							RowButton.MouseButton1Click:Connect(runCmd)
						end
					end

					for _, item in ipairs(SearchIndex) do
						if
							searchText == ""
							or item.Label:lower():find(searchText, 1, true)
							or Language.Translate(item.Label):lower():find(searchText, 1, true)
							or item.TabName:lower():find(searchText, 1, true)
							or Language.Translate(item.TabName):lower():find(searchText, 1, true)
							or item.SectionTitle:lower():find(searchText, 1, true)
							or Language.Translate(item.SectionTitle):lower():find(searchText, 1, true)
						then
							count += 1
							if count > 40 then
								break
							end
							local RowButton = Interface.New("TextButton", {
								BackgroundColor3 = Color3.new(1, 1, 1),
								BackgroundTransparency = 0.955,
								Size = UDim2.new(1, 0, 0, 32),
								Text = "",
								UICorner = { CornerRadius = Radius.Control },
								UIStroke = {
									Color = Color3.new(1, 1, 1),
									Transparency = 0.91,
									Thickness = 1,
									ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
								},
								UIPadding = { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) },
								Parent = ResultsList,
							})
							Language.New("TextLabel", {
								Text = item.Label,
								TextSize = 14,
								TextXAlignment = Enum.TextXAlignment.Left,
								Size = UDim2.new(0.62, 0, 1, 0),
								TextTruncate = Enum.TextTruncate.AtEnd,
								Parent = RowButton,
							})
							Interface.New("TextLabel", {
								Text = Language.Translate(item.TabName) .. " / " .. Language.Translate(
									item.SectionTitle
								),
								TextSize = 12,
								TextColor3 = Color3.fromRGB(160, 160, 165),
								TextXAlignment = Enum.TextXAlignment.Right,
								AnchorPoint = Vector2.new(1, 0),
								Position = UDim2.fromScale(1, 0),
								Size = UDim2.new(0.38, 0, 1, 0),
								TextTruncate = Enum.TextTruncate.AtEnd,
								Parent = RowButton,
							})
							RowButton.MouseEnter:Connect(function()
								Services.TweenService
									:Create(RowButton, DefaultTweenInfo, { BackgroundTransparency = 0.9 })
									:Play()
							end)
							RowButton.MouseLeave:Connect(function()
								Services.TweenService
									:Create(RowButton, DefaultTweenInfo, { BackgroundTransparency = 0.955 })
									:Play()
							end)
							RowButton.MouseButton1Click:Connect(function()
								SearchModal:Close()
								WindowAPI:SelectTab(item.TabName)
								if item.Object and item.Object:IsA("GuiObject") then
									local originalTransparency = item.Object.BackgroundTransparency
									local originalColor = item.Object.BackgroundColor3
									item.Object.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
									item.Object.BackgroundTransparency = 0.2
									task.delay(0.45, function()
										if item.Object and item.Object.Parent then
											Services.TweenService
												:Create(item.Object, DefaultTweenInfo, {
													BackgroundTransparency = originalTransparency,
													BackgroundColor3 = originalColor,
												})
												:Play()
										end
									end)
								end
							end)
						end
					end
				end

				SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
					RenderResults(SearchBox.Text)
				end)
				SearchBox.FocusLost:Connect(function(enterPressed)
					if enterPressed and topAction then
						topAction()
					end
				end)
				local refreshScheduled = false
				navigation.refreshResults = function()
					if refreshScheduled or not SearchModal.Frame.Visible then
						return
					end
					refreshScheduled = true
					task.defer(function()
						refreshScheduled = false
						if WindowAPI.IsActive and SearchModal.Frame.Visible then
							RenderResults(SearchBox.Text)
						end
					end)
				end
				return function()
					if navigation.prepareTabs then
						navigation.prepareTabs()
					end
					if SearchBox.Text == "" then
						RenderResults("")
					else
						SearchBox.Text = ""
					end
					SearchModal:Open()
					task.defer(function()
						pcall(function()
							SearchBox:CaptureFocus()
						end)
					end)
				end
			end
			function WindowAPI:OpenCommand()
				if not WindowAPI.IsActive then
					return
				end
				if not showSearch then
					showSearch = createSearch()
				end
				showSearch()
			end
			TrackConnection(
				Services.UserInputService.InputBegan:Connect(function(input, gameProcessed)
					if gameProcessed then
						return
					end
					if
						input.KeyCode == Enum.KeyCode.K
						and (
							Services.UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
							or Services.UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
						)
					then
						if MainFrame.Visible then
							WindowAPI:OpenCommand()
						end
					end
				end),
				WindowConnections
			)

			local SearchPill = Interface.New("TextButton", {
				Name = "SearchPill",
				LayoutOrder = -10,
				Size = UDim2.fromOffset(118, 26),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.94,
				Text = "",
				UICorner = { CornerRadius = Radius.Pill },
				UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
				Parent = TopButtons,
			})
			local SearchPillStroke = Interface.New("UIStroke", {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.89,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = SearchPill,
			})
			local SearchPillIcon = Interface.NewIcon("search", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromOffset(13, 13),
				IconTransparency = 0.4,
				Parent = SearchPill,
			})
			Language.New("TextLabel", {
				Text = "Search",
				TextSize = 12,
				FontFace = HeaderMedium,
				TextTransparency = 0.45,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(19, 0),
				Size = UDim2.new(1, -19, 1, 0),
				Parent = SearchPill,
			})
			SearchPill.MouseEnter:Connect(function()
				Services.TweenService
					:Create(SearchPill, DefaultTweenInfo, { BackgroundTransparency = 0.89 })
					:Play()
				Services.TweenService:Create(SearchPillStroke, DefaultTweenInfo, { Transparency = 0.72 }):Play()
				Services.TweenService
					:Create(
						SearchPillIcon,
						DefaultTweenInfo,
						Icons.ResolveProperties(SearchPillIcon.ClassName, { IconTransparency = 0.1 })
					)
					:Play()
			end)
			SearchPill.MouseLeave:Connect(function()
				Services.TweenService
					:Create(SearchPill, DefaultTweenInfo, { BackgroundTransparency = 0.94 })
					:Play()
				Services.TweenService:Create(SearchPillStroke, DefaultTweenInfo, { Transparency = 0.89 }):Play()
				Services.TweenService
					:Create(
						SearchPillIcon,
						DefaultTweenInfo,
						Icons.ResolveProperties(SearchPillIcon.ClassName, { IconTransparency = 0.4 })
					)
					:Play()
			end)
			SearchPill.MouseButton1Click:Connect(function()
				WindowAPI:OpenCommand()
			end)
		end
	end
end)()

-- Module/Window/Chat.luau
modules["Window/Chat"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local LocalPlayer = Runtime.LocalPlayer
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local Icons = Assets.Icons
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]

	return function(WindowAPI, ContentHost, Language)
		local function CreateChatTabInto(
			TargetParent: GuiObject,
			options: {
				Title: string?,
				Icon: (string | number)?,

				Placeholder: string?,
				MaxLength: number?,
				AuthorName: string?,

				ShowRefresh: boolean?,
				ShowClear: boolean?,
				Actions: {
					{
						Type: ("Button" | "Toggle" | "Checkbox")?,
						Text: string?,
						Icon: (string | number)?,
						Default: boolean?,
						Callback: ((...any) -> ())?,
					}
				}?,
				WelcomeMessage: string?,

				OnSend: ((text: string, chatApi: any) -> ())?,
				OnFetch: ((chatApi: any) -> ())?,
			}?
		)
			options = options or {}
			local TabName = options.Title or "Chat"
			local IconName = if options.Icon ~= nil then NormalizeIcon(options.Icon) else "message-circle"
			local SemiBoldFont = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
			local MediumFont = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

			local Config = {
				Placeholder = options.Placeholder or "Write a message…",
				MaxLength = options.MaxLength or 280,
				AuthorName = options.AuthorName
					or ((LocalPlayer and (LocalPlayer.DisplayName or LocalPlayer.Name)) or "User"),

				OnSend = options.OnSend,
				OnFetch = options.OnFetch,
			}

			local TabButton = Interface.New("TextButton", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 32),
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
			local TabIcon = Interface.NewIcon(IconName, {
				Size = UDim2.fromOffset(15, 15),
				IconTransparency = 0.45,
				LayoutOrder = 1,
				Parent = TabButton,
			})
			local TabLabel = Language.New("TextLabel", {
				Text = TabName,
				TextSize = 14,
				TextTransparency = 0.42,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, -23, 1, 0),
				LayoutOrder = 2,
				Parent = TabButton,
			})

			local Page = Interface.New("Frame", {
				Name = "ChatPage_" .. TabName,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Visible = false,
				Parent = ContentHost,
			})

			local ChatHeader = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 34),
				UIPadding = { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 10) },
				Parent = Page,
			})
			Interface.New("Frame", {
				Position = UDim2.fromOffset(0, 34),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.92,
				Parent = Page,
			})

			local StatusGroup = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -64, 1, 0),
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 7),
				},
				Parent = ChatHeader,
			})
			local StatusDot = Interface.New("Frame", {
				Size = UDim2.fromOffset(7, 7),
				BackgroundColor3 = Color3.fromRGB(52, 199, 89),
				LayoutOrder = 1,
				UICorner = { CornerRadius = Radius.Pill },
				Parent = StatusGroup,
			})
			Language.New("TextLabel", {
				Text = TabName,
				TextSize = 13,
				FontFace = SemiBoldFont,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromScale(0, 1),
				LayoutOrder = 2,
				Parent = StatusGroup,
			})
			local StatusLabel = Interface.New("TextLabel", {
				Text = if Config.OnSend or Config.OnFetch then "Ready" else "Local chat",
				TextSize = 11,
				FontFace = MediumFont,
				TextTransparency = 0.45,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromScale(0, 1),
				LayoutOrder = 3,
				Parent = StatusGroup,
			})

			local HeaderActions = Interface.New("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 24),
				BackgroundTransparency = 1,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
				},
				Parent = ChatHeader,
			})
			local ActionOrder = 0
			local function MakeChatActionBtn(opts: {
				Icon: (string | number)?,
				Text: string?,
				Callback: (() -> ())?,
				LayoutOrder: number?,
			})
				ActionOrder += 1
				local hasText = opts.Text ~= nil and opts.Text ~= ""
				local actionButton = Interface.New("TextButton", {
					LayoutOrder = opts.LayoutOrder or ActionOrder,
					AutomaticSize = if hasText then Enum.AutomaticSize.X else Enum.AutomaticSize.None,
					Size = if hasText then UDim2.fromOffset(0, 24) else UDim2.fromOffset(24, 24),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.95,
					Text = "",
					UICorner = { CornerRadius = UDim.new(0, 6) },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.92,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					Parent = HeaderActions,
				})
				if hasText then
					Interface.New(
						"UIPadding",
						{ PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7), Parent = actionButton }
					)
					Interface.New("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 5),
						Parent = actionButton,
					})
					if opts.Icon and opts.Icon ~= "" then
						Interface.NewIcon(NormalizeIcon(opts.Icon), {
							Size = UDim2.fromOffset(12, 12),
							IconTransparency = 0.25,
							LayoutOrder = 1,
							Parent = actionButton,
						})
					end
					Interface.New("TextLabel", {
						Text = opts.Text,
						TextSize = 11,
						FontFace = MediumFont,
						TextTransparency = 0.2,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromScale(0, 1),
						LayoutOrder = 2,
						Parent = actionButton,
					})
				elseif opts.Icon and opts.Icon ~= "" then
					Interface.NewIcon(NormalizeIcon(opts.Icon), {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(13, 13),
						IconTransparency = 0.3,
						Parent = actionButton,
					})
				end
				actionButton.MouseEnter:Connect(function()
					Services.TweenService
						:Create(actionButton, DefaultTweenInfo, { BackgroundTransparency = 0.88 })
						:Play()
				end)
				actionButton.MouseLeave:Connect(function()
					Services.TweenService
						:Create(actionButton, DefaultTweenInfo, { BackgroundTransparency = 0.95 })
						:Play()
				end)
				actionButton.MouseButton1Click:Connect(function()
					if opts.Callback then
						opts.Callback()
					end
				end)
				return actionButton
			end

			local function MakeChatActionToggle(opts: {
				Text: string?,
				Default: boolean?,
				Callback: ((boolean) -> ())?,
				LayoutOrder: number?,
			})
				ActionOrder += 1
				local state = opts.Default == true
				local hasText = opts.Text ~= nil and opts.Text ~= ""
				local actionButton = Interface.New("TextButton", {
					LayoutOrder = opts.LayoutOrder or ActionOrder,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 24),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.95,
					Text = "",
					UICorner = { CornerRadius = UDim.new(0, 6) },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.92,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					UIPadding = {
						PaddingLeft = UDim.new(0, 6),
						PaddingRight = UDim.new(0, if hasText then 7 else 6),
					},
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 5),
					},
					Parent = HeaderActions,
				})
				local Box = Interface.New("Frame", {
					Size = UDim2.fromOffset(13, 13),
					BackgroundColor3 = if state
						then Color3.fromRGB(240, 240, 240)
						else Color3.fromRGB(18, 18, 18),
					BackgroundTransparency = if state then 0 else 0.72,
					LayoutOrder = 1,
					UICorner = { CornerRadius = UDim.new(0, 4) },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = 0.78,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					Parent = actionButton,
				})
				local Check = Interface.NewIcon("check", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(9, 9),
					IconColor3 = Color3.fromRGB(14, 14, 14),
					IconTransparency = if state then 0 else 1,
					Parent = Box,
				})
				if hasText then
					Interface.New("TextLabel", {
						Text = opts.Text,
						TextSize = 11,
						FontFace = MediumFont,
						TextTransparency = 0.2,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromScale(0, 1),
						LayoutOrder = 2,
						Parent = actionButton,
					})
				end
				local ToggleObj = { Value = state, Instance = actionButton }
				local function RefreshVisual()
					Services.TweenService
						:Create(Box, DefaultTweenInfo, {
							BackgroundColor3 = if ToggleObj.Value
								then Color3.fromRGB(240, 240, 240)
								else Color3.fromRGB(18, 18, 18),
							BackgroundTransparency = if ToggleObj.Value then 0 else 0.72,
						})
						:Play()
					Services.TweenService
						:Create(
							Check,
							DefaultTweenInfo,
							Icons.ResolveProperties(Check.ClassName, {
								IconTransparency = if ToggleObj.Value then 0 else 1,
							})
						)
						:Play()
				end
				function ToggleObj:SetValue(v: boolean)
					ToggleObj.Value = v == true
					RefreshVisual()
					if opts.Callback then
						opts.Callback(ToggleObj.Value)
					end
				end
				actionButton.MouseEnter:Connect(function()
					Services.TweenService
						:Create(actionButton, DefaultTweenInfo, { BackgroundTransparency = 0.88 })
						:Play()
				end)
				actionButton.MouseLeave:Connect(function()
					Services.TweenService
						:Create(actionButton, DefaultTweenInfo, { BackgroundTransparency = 0.95 })
						:Play()
				end)
				actionButton.MouseButton1Click:Connect(function()
					ToggleObj:SetValue(not ToggleObj.Value)
				end)
				return ToggleObj
			end

			local Feed = Interface.New("ScrollingFrame", {
				Name = "ChatFeed",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, 38),
				Size = UDim2.new(1, -2, 1, -92),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.fromScale(0, 0),
				ScrollBarThickness = 0,
				ScrollBarImageTransparency = 1,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				UIPadding = {
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					PaddingTop = UDim.new(0, 6),
					PaddingBottom = UDim.new(0, 8),
				},
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 7) },
				Parent = Page,
			})

			local followLatest = true
			local function ScrollToBottom()
				task.defer(function()
					if Feed and Feed.Parent then
						Feed.CanvasPosition = Vector2.new(0, math.max(0, Feed.AbsoluteCanvasSize.Y))
					end
				end)
			end
			Feed:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(function()
				if followLatest then
					ScrollToBottom()
				end
			end)
			Feed.InputChanged:Connect(function(inputEvent)
				if inputEvent.UserInputType == Enum.UserInputType.MouseWheel then
					local maxY = math.max(0, Feed.AbsoluteCanvasSize.Y - Feed.AbsoluteSize.Y)
					followLatest = (Feed.CanvasPosition.Y >= maxY - 24)
				end
			end)

			local Composer = Interface.New("Frame", {
				Name = "ChatComposer",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 10, 1, -10),
				Size = UDim2.new(1, -20, 0, 38),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.945,
				UICorner = { CornerRadius = Radius.Pill },
				Parent = Page,
			})
			local ComposerStroke = Interface.New("UIStroke", {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.89,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = Composer,
			})
			local ChatInput = Interface.New("TextBox", {
				Name = "ChatInput",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(14, 0),
				Size = UDim2.new(1, -56, 1, 0),
				Text = "",
				PlaceholderText = Config.Placeholder,
				PlaceholderColor3 = Color3.fromRGB(130, 130, 135),
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				ClearTextOnFocus = false,
				Parent = Composer,
			})
			local SendButton = Interface.New("TextButton", {
				Name = "SendButton",
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -5, 0.5, 0),
				Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = Color3.new(1, 1, 1),
				Text = "",
				UICorner = { CornerRadius = Radius.Pill },
				Parent = Composer,
			})
			Interface.NewIcon("arrow-up", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(15, 15),
				IconColor3 = Color3.fromRGB(14, 14, 14),
				Parent = SendButton,
			})

			ChatInput.Focused:Connect(function()
				Services.TweenService:Create(Composer, DefaultTweenInfo, { BackgroundTransparency = 0.91 }):Play()
				Services.TweenService:Create(ComposerStroke, DefaultTweenInfo, { Transparency = 0.65 }):Play()
			end)
			ChatInput.FocusLost:Connect(function(enterPressed)
				Services.TweenService
					:Create(Composer, DefaultTweenInfo, { BackgroundTransparency = 0.945 })
					:Play()
				Services.TweenService:Create(ComposerStroke, DefaultTweenInfo, { Transparency = 0.89 }):Play()
			end)

			local SeenIds: { [string]: boolean } = {}
			local MessageOrder = 0
			local ChatAPI = {
				Name = TabName,
				Button = TabButton,
				Label = TabLabel,
				Icon = TabIcon,
				Page = Page,
				Config = Config,
			}

			function ChatAPI:SetStatus(text: string, color: Color3?)
				StatusLabel.Text = tostring(text)
				if color then
					StatusDot.BackgroundColor3 = color
				end
			end

			function ChatAPI:Clear()
				for _, child in ipairs(Feed:GetChildren()) do
					if child:IsA("GuiObject") then
						child:Destroy()
					end
				end
				table.clear(SeenIds)
				MessageOrder = 0
			end

			function ChatAPI:MarkSeen(id: any)
				if id ~= nil then
					SeenIds[tostring(id)] = true
				end
			end

			function ChatAPI:AddMessage(message: {
				Id: any?,
				Author: string?,
				Text: string,
				Time: string?,
				IsSelf: boolean?,
				Tag: string?,
				System: boolean?,
			})
				if message.Id ~= nil then
					local key = tostring(message.Id)
					if SeenIds[key] then
						return nil
					end
					SeenIds[key] = true
				end
				MessageOrder += 1

				if message.System then
					local systemLabel = Interface.New("TextLabel", {
						Text = tostring(message.Text or ""),
						RichText = false,
						TextSize = 11,
						FontFace = MediumFont,
						TextTransparency = 0.45,
						TextWrapped = true,
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						LayoutOrder = MessageOrder,
						Parent = Feed,
					})
					followLatest = true
					ScrollToBottom()
					return systemLabel
				end

				local isSelf = message.IsSelf == true
				local Row = Interface.New("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					LayoutOrder = MessageOrder,
					UIListLayout = {
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = if isSelf
							then Enum.HorizontalAlignment.Right
							else Enum.HorizontalAlignment.Left,
					},
					Parent = Feed,
				})
				local Bubble = Interface.New("Frame", {
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = if isSelf then 0.89 else 0.95,
					Size = UDim2.fromScale(0, 0),
					AutomaticSize = Enum.AutomaticSize.XY,
					UISizeConstraint = { MaxSize = Vector2.new(360, math.huge) },
					UICorner = { CornerRadius = UDim.new(0, 10) },
					UIStroke = {
						Color = Color3.new(1, 1, 1),
						Transparency = if isSelf then 0.84 else 0.91,
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					UIPadding = {
						PaddingLeft = UDim.new(0, 10),
						PaddingRight = UDim.new(0, 10),
						PaddingTop = UDim.new(0, 7),
						PaddingBottom = UDim.new(0, 7),
					},
					UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 3) },
					Parent = Row,
				})

				local metaLine = tostring(message.Author or "User")
				if message.Tag and message.Tag ~= "" then
					metaLine = metaLine .. " [" .. tostring(message.Tag) .. "]"
				end
				if message.Time and message.Time ~= "" then
					metaLine = metaLine .. "  ·  " .. tostring(message.Time)
				end

				Interface.New("TextLabel", {
					Text = metaLine,
					RichText = false,
					TextSize = 11,
					FontFace = SemiBoldFont,
					TextTransparency = 0.4,
					TextXAlignment = Enum.TextXAlignment.Left,
					AutomaticSize = Enum.AutomaticSize.XY,
					Size = UDim2.fromScale(0, 0),
					LayoutOrder = 1,
					Parent = Bubble,
				})
				local BodyLabel = Interface.New("TextLabel", {
					Text = tostring(message.Text or ""),
					RichText = false,
					TextSize = 13,
					FontFace = MediumFont,
					TextTransparency = 0.05,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					AutomaticSize = Enum.AutomaticSize.XY,
					Size = UDim2.fromScale(0, 0),
					LayoutOrder = 2,
					Parent = Bubble,
				})

				followLatest = true
				ScrollToBottom()
				return {
					Frame = Row,
					Bubble = Bubble,
					Body = BodyLabel,
					SetText = function(_, t: string)
						BodyLabel.Text = tostring(t)
					end,
				}
			end

			function ChatAPI:Refresh()
				if Config.OnFetch then
					task.spawn(Config.OnFetch, self)
				end
			end

			function ChatAPI:Configure(changes: { [string]: any })
				if type(changes) ~= "table" then
					return
				end
				for k, v in pairs(changes) do
					(Config :: any)[k] = v
				end
				if changes.Placeholder then
					ChatInput.PlaceholderText = changes.Placeholder
				end
				self:SetStatus(
					if Config.OnSend or Config.OnFetch then "Ready" else "Local chat",
					Color3.fromRGB(52, 199, 89)
				)
			end

			local function HandleSend()
				local message = ChatInput.Text:match("^%s*(.-)%s*$")
				if message == "" then
					return
				end
				local maxLength = math.max(1, math.floor(tonumber(Config.MaxLength) or 280))
				local boundary = utf8.offset(message, maxLength + 1)
				if boundary then
					message = message:sub(1, boundary - 1)
				end
				ChatInput.Text = ""
				ChatAPI:AddMessage({
					Author = Config.AuthorName,
					Text = message,
					Time = os.date("%H:%M"),
					IsSelf = true,
				})
				if Config.OnSend then
					task.spawn(Config.OnSend, message, ChatAPI)
				end
			end

			SendButton.MouseButton1Click:Connect(HandleSend)
			ChatInput.FocusLost:Connect(function(enterPressed)
				if enterPressed then
					HandleSend()
				end
			end)

			function ChatAPI:AddAction(opts: {
				Icon: (string | number)?,
				Text: string?,
				Callback: (() -> ())?,
				LayoutOrder: number?,
			})
				return MakeChatActionBtn(opts or {})
			end
			function ChatAPI:AddActionToggle(opts: {
				Text: string?,
				Default: boolean?,
				Callback: ((boolean) -> ())?,
				LayoutOrder: number?,
			})
				return MakeChatActionToggle(opts or {})
			end
			ChatAPI.AddActionCheckbox = ChatAPI.AddActionToggle

			if type(options.Actions) == "table" then
				for _, action in ipairs(options.Actions) do
					if type(action) == "table" then
						if action.Type == "Toggle" or action.Type == "Checkbox" then
							ChatAPI:AddActionToggle(action)
						else
							ChatAPI:AddAction(action)
						end
					end
				end
			end
			if options.ShowRefresh ~= false then
				MakeChatActionBtn({
					Icon = "rbxassetid://102103131425772",
					Callback = function()
						ChatAPI:Refresh()
					end,
					LayoutOrder = 998,
				})
			end
			if options.ShowClear ~= false then
				MakeChatActionBtn({
					Icon = "rbxassetid://102640526976018",
					Callback = function()
						ChatAPI:Clear()
					end,
					LayoutOrder = 999,
				})
			end

			if options.WelcomeMessage and options.WelcomeMessage ~= "" then
				ChatAPI:AddMessage({ Text = options.WelcomeMessage, System = true })
			end

			TabButton.MouseButton1Click:Connect(function()
				WindowAPI:SelectTab(TabName)
			end)
			WindowAPI.Tabs[TabName] = ChatAPI
			if not WindowAPI.CurrentTab then
				WindowAPI:SelectTab(TabName)
			end
			return ChatAPI
		end

		return CreateChatTabInto
	end
end)()

-- Module/Window/Create.luau
modules["Window/Create"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local IsMobileDevice = Runtime.IsMobileDevice
	local GetViewportSize = Runtime.GetViewportSize
	local DefaultTweenInfo = Runtime.DefaultTweenInfo
	local Radius = Runtime.Radius
	local TrackConnection = Runtime.TrackConnection
	local ClearConnections = Runtime.ClearConnections
	local Storage = modules["Core/Storage"]
	local CreateConfigStore = Storage.CreateConfigStore
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local DefaultLogo = Assets.DefaultLogo
	local Icons = Assets.Icons
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]
	local Input = modules["Core/Input"]
	local CreateDragController = Input.CreateDragController
	local AttachResize = Input.AttachResize
	local Highlighter = modules["Core/Highlighter"]
	local Notifications = modules["Core/Notifications"]
	local CreateSonner = Notifications.CreateSonner
	local CreateTopToast = Notifications.CreateTopToast
	local CreateContextMenuController = modules["Core/ContextMenu"]
	local CreateModalController = modules["Core/Modal"]
	local CreateDialogFactory = modules["Core/Dialog"]
	local DropdownModule = modules["Core/DropdownOverlay"]
	local CreateDropdownOverlay = DropdownModule.CreateDropdownOverlay
	local CreateLanguageController = modules["Core/Language"]
	local CreateAnnouncementController = modules["Core/Announcements"]
	local CreateSectionBuilder = modules["Controls/Section"]
	local BackgroundModule = modules["Window/Background"]
	local CreateWindowBackground = BackgroundModule.CreateWindowBackground
	local createHeader = modules["Window/Header"]
	local installFooter = modules["Window/Footer"]
	local installSheet = modules["Window/Sheet"]
	local installProfiles = modules["Window/Profiles"]
	local installTabs = modules["Window/Tabs"]
	local installTabGroups = modules["Window/TabGroups"]
	local installSearch = modules["Window/Search"]
	local createChatBuilder = modules["Window/Chat"]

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
end)()

-- Module/Core/Status.luau
modules["Core/Status"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Radius = Runtime.Radius
	local Assets = modules["Core/Assets"]
	local Fonts = Assets.Fonts
	local NormalizeIcon = Assets.NormalizeIcon
	local Interface = modules["Core/Interface"]
	local makeStatusObj = modules["Core/Screen"]

	return function(StealthxUI)
		local STATUS_META = {
			error = { Accent = Color3.fromRGB(235, 100, 100), Icon = "circle-x", Tag = "ERROR" },
			ban = { Accent = Color3.fromRGB(235, 100, 100), Icon = "ban", Tag = "REJECTED" },
			warning = { Accent = Color3.fromRGB(232, 180, 92), Icon = "triangle-alert", Tag = "WARNING" },
			limit = { Accent = Color3.fromRGB(232, 180, 92), Icon = "gauge", Tag = "RATE LIMIT" },
			success = { Accent = Color3.fromRGB(120, 215, 155), Icon = "circle-check", Tag = "SUCCESS" },
			info = { Accent = Color3.fromRGB(240, 240, 240), Icon = "info", Tag = "INFO" },
		}

		local activeStandaloneStatus: ScreenGui? = nil

		function StealthxUI:ShowStatus(config: { [string]: any }?)
			config = if type(config) == "table" then config else {}
			local screenName = tostring(config._ScreenName or "StealthXStatusDialog")
			if
				activeStandaloneStatus
				and activeStandaloneStatus.Parent
				and activeStandaloneStatus.Name == screenName
			then
				activeStandaloneStatus:Destroy()
			end
			local guiParent = Interface.GetScreenParent()
			local previous = guiParent:FindFirstChild(screenName)
			if previous then
				previous:Destroy()
			end

			local SemiBoldInter = Font.new(Fonts.Inter.Family, Enum.FontWeight.SemiBold)
			local MediumInter = Font.new(Fonts.Inter.Family, Enum.FontWeight.Medium)

			local kind = tostring(config.Kind or "info"):lower()
			local meta = STATUS_META[kind] or STATUS_META.info
			local accent = meta.Accent
			local iconName = tostring(config.Icon or meta.Icon)
			local title = tostring(config.Title or "StealthxUI")
			local content = tostring(config.Content or config.Message or "")
			local footer = tostring(config.Footer or "")
			local expiry = tonumber(config.ExpiresAt)
			if expiry and expiry < 100000000000 then
				expiry = expiry * 1000
			end
			local serverTime = tonumber(config.ServerTime)
			local startedAt = os.clock()
			local actions = if type(config.Buttons) == "table" and #config.Buttons > 0
				then config.Buttons
				else { { Title = "Close", Primary = true } }

			local limits = {}
			if type(config.Daily) == "table" then
				table.insert(limits, config.Daily)
			end
			if type(config.Weekly) == "table" then
				table.insert(limits, config.Weekly)
			end
			for _, metric in ipairs(if type(config.Metrics) == "table" then config.Metrics else {}) do
				if type(metric) == "table" then
					table.insert(limits, metric)
				end
			end

			local camera = workspace.CurrentCamera
			local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
			local width = math.min(410, math.max(270, view.X - 32))
			local maxBodyH = math.max(120, math.min(340, view.Y - 190))

			local gui = makeStatusObj("ScreenGui", nil, {
				Name = screenName,
				ResetOnSpawn = false,
				IgnoreGuiInset = true,
				DisplayOrder = 500000,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			}) :: ScreenGui
			Interface.ProtectGui(gui)
			gui.Parent = guiParent
			activeStandaloneStatus = gui

			local Backdrop = Interface.New("TextButton", {
				Text = "",
				AutoButtonColor = false,
				Active = true,
				BackgroundColor3 = Color3.fromRGB(0, 0, 0),
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 1,
				Parent = gui,
			})

			local Card = Interface.New("CanvasGroup", {
				Name = "StatusCard",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 10),
				Size = UDim2.new(0, width, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Color3.fromRGB(16, 16, 16),
				BackgroundTransparency = 0.08,
				GroupTransparency = 1,
				ZIndex = 2,
				UICorner = { CornerRadius = Radius.Modal },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.86,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				Parent = gui,
			})
			local CardScale = Interface.New("UIScale", { Scale = 0.96, Parent = Card })

			local Inner = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 3,
				UIPadding = {
					PaddingLeft = UDim.new(0, 20),
					PaddingRight = UDim.new(0, 20),
					PaddingTop = UDim.new(0, 18),
					PaddingBottom = UDim.new(0, 18),
				},
				UIListLayout = {
					FillDirection = Enum.FillDirection.Vertical,
					Padding = UDim.new(0, 14),
					SortOrder = Enum.SortOrder.LayoutOrder,
				},
				Parent = Card,
			})

			local Header = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 30),
				LayoutOrder = 1,
				ZIndex = 4,
				Parent = Inner,
			})
			local IconBadge = Interface.New("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.94,
				ZIndex = 5,
				UICorner = { CornerRadius = Radius.Control },
				UIStroke = {
					Color = Color3.new(1, 1, 1),
					Transparency = 0.88,
					Thickness = 1,
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				},
				Parent = Header,
			})
			Interface.NewIcon(NormalizeIcon(iconName), {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(15, 15),
				IconColor3 = accent,
				IconTransparency = 0.05,
				ZIndex = 6,
				Parent = IconBadge,
			})

			Interface.New("TextLabel", {
				Position = UDim2.fromOffset(38, 0),
				Size = UDim2.new(1, -64, 1, 0),
				BackgroundTransparency = 1,
				Text = title,
				FontFace = SemiBoldInter,
				TextSize = 15,
				TextColor3 = Color3.fromRGB(248, 248, 248),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 5,
				Parent = Header,
			})

			local CloseIconBtn = Interface.NewIconButton("x", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(16, 16),
				IconTransparency = 0.45,
				ZIndex = 6,
				Parent = Header,
			})

			Interface.New("Frame", {
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.92,
				Size = UDim2.new(1, 0, 0, 1),
				LayoutOrder = 2,
				ZIndex = 4,
				Parent = Inner,
			})

			local Scroll = Interface.New("ScrollingFrame", {
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 40),
				AutomaticSize = Enum.AutomaticSize.None,
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.new(),
				ScrollBarThickness = 0,
				ScrollBarImageTransparency = 1,
				LayoutOrder = 3,
				ZIndex = 4,
				UIPadding = {
					PaddingLeft = UDim.new(0, 2),
					PaddingRight = UDim.new(0, 2),
					PaddingTop = UDim.new(0, 2),
					PaddingBottom = UDim.new(0, 2),
				},
				Parent = Inner,
			})
			local ScrollLayout = Interface.New("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				Padding = UDim.new(0, 9),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = Scroll,
			})
			local function SyncScrollHeight()
				if not Scroll or not Scroll.Parent then
					return
				end
				local contentH = math.ceil(ScrollLayout.AbsoluteContentSize.Y) + 4
				Scroll.Size = UDim2.new(1, 0, 0, math.clamp(contentH, 72, maxBodyH))
			end
			ScrollLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(SyncScrollHeight)

			local order = 0
			if content ~= "" then
				order += 1
				Interface.New("TextLabel", {
					LayoutOrder = order,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Text = content,
					FontFace = MediumInter,
					TextSize = 13,
					TextColor3 = Color3.fromRGB(198, 198, 198),
					TextWrapped = true,
					RichText = config.RichText ~= false,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					ZIndex = 5,
					Parent = Scroll,
				})
			end

			if expiry then
				order += 1
				local TimerRow = Interface.New("Frame", {
					LayoutOrder = order,
					Size = UDim2.new(1, 0, 0, 20),
					BackgroundTransparency = 1,
					ZIndex = 5,
					Parent = Scroll,
				})
				Interface.NewIcon("clock", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = UDim2.fromOffset(14, 14),
					IconColor3 = accent,
					IconTransparency = 0.05,
					ZIndex = 6,
					Parent = TimerRow,
				})
				local TimerLabel = Interface.New("TextLabel", {
					Position = UDim2.fromOffset(20, 0),
					Size = UDim2.new(1, -20, 1, 0),
					BackgroundTransparency = 1,
					Text = "Checking wait time…",
					FontFace = Fonts.Mono,
					TextSize = 12,
					TextColor3 = accent,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Center,
					ZIndex = 6,
					Parent = TimerRow,
				})
				task.spawn(function()
					while gui.Parent do
						local now = if serverTime
							then serverTime + (os.clock() - startedAt) * 1000
							else os.time() * 1000
						local remain = math.max(0, math.ceil((expiry - now) / 1000))
						TimerLabel.Text = if remain == 0
							then (config.ExpiredText or "You can try again now.")
							elseif remain >= 86400 then string.format(
								"Try again in %dd %02d:%02d:%02d",
								math.floor(remain / 86400),
								math.floor(remain / 3600) % 24,
								math.floor(remain % 3600 / 60),
								remain % 60
							)
							else string.format(
								"Try again in %02d:%02d:%02d",
								math.floor(remain / 3600),
								math.floor(remain % 3600 / 60),
								remain % 60
							)
						if remain == 0 then
							break
						end
						task.wait(1)
					end
				end)
			end

			for _, metric in ipairs(limits) do
				order += 1
				local used, maxVal = tonumber(metric.Used), tonumber(metric.Limit)
				local progress = tonumber(metric.Progress)
					or (if used and maxVal and maxVal > 0 then used / maxVal else 0)
				local value = metric.Value
					or (if used and maxVal then (tostring(used) .. " / " .. tostring(maxVal)) else "")

				local MetricCard = Interface.New("Frame", {
					LayoutOrder = order,
					Size = UDim2.new(1, 0, 0, 46),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.955,
					ZIndex = 5,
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
						PaddingTop = UDim.new(0, 8),
						PaddingBottom = UDim.new(0, 9),
					},
					Parent = Scroll,
				})
				Interface.New("TextLabel", {
					Size = UDim2.new(0.65, 0, 0, 16),
					BackgroundTransparency = 1,
					Text = tostring(metric.Label or "Usage"),
					FontFace = MediumInter,
					TextSize = 12,
					TextColor3 = Color3.fromRGB(205, 205, 205),
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 6,
					Parent = MetricCard,
				})
				Interface.New("TextLabel", {
					Position = UDim2.new(0.65, 0, 0, 0),
					Size = UDim2.new(0.35, 0, 0, 16),
					BackgroundTransparency = 1,
					Text = tostring(value),
					FontFace = Fonts.Mono,
					TextSize = 11,
					TextColor3 = Color3.fromRGB(242, 242, 242),
					TextXAlignment = Enum.TextXAlignment.Right,
					ZIndex = 6,
					Parent = MetricCard,
				})
				local Track = Interface.New("Frame", {
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.fromScale(0, 1),
					Size = UDim2.new(1, 0, 0, 4),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.9,
					ZIndex = 6,
					UICorner = { CornerRadius = UDim.new(1, 0) },
					Parent = MetricCard,
				})
				Interface.New("Frame", {
					Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1),
					BackgroundColor3 = accent,
					BackgroundTransparency = 0.05,
					ZIndex = 7,
					UICorner = { CornerRadius = UDim.new(1, 0) },
					Parent = Track,
				})
			end

			if footer ~= "" then
				order += 1
				Interface.New("TextLabel", {
					LayoutOrder = order,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Text = footer,
					FontFace = MediumInter,
					TextSize = 11,
					TextColor3 = Color3.fromRGB(145, 145, 145),
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 5,
					Parent = Scroll,
				})
			end

			local controller: any = { Closed = false, Screen = gui }
			function controller:Close(immediate: boolean?)
				if self.Closed then
					return
				end
				self.Closed = true
				if immediate or not gui.Parent then
					pcall(function()
						gui:Destroy()
					end)
					return
				end
				Services.TweenService
					:Create(Backdrop, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
					:Play()
				Services.TweenService
					:Create(Card, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
						GroupTransparency = 1,
						Position = UDim2.new(0.5, 0, 0.5, 10),
					})
					:Play()
				Services.TweenService
					:Create(CardScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 0.96 })
					:Play()
				task.delay(0.2, function()
					if gui.Parent then
						pcall(function()
							gui:Destroy()
						end)
					end
				end)
			end
			controller.close = controller.Close

			local FooterBar = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 34),
				LayoutOrder = 4,
				ZIndex = 4,
				UIListLayout = {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 8),
					SortOrder = Enum.SortOrder.LayoutOrder,
				},
				Parent = Inner,
			})

			for index, actionConfig in ipairs(actions) do
				local primary = actionConfig.Primary
				if primary == nil then
					primary = (index == 1)
				end
				local ActionBtn = Interface.New("TextButton", {
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, 32),
					BackgroundColor3 = if primary
						then Color3.fromRGB(255, 255, 255)
						else Color3.fromRGB(22, 22, 22),
					BackgroundTransparency = 0,
					Text = tostring(actionConfig.Title or "Close"),
					FontFace = if primary then SemiBoldInter else MediumInter,
					TextSize = 13,
					TextColor3 = if primary then Color3.fromRGB(10, 10, 10) else Color3.fromRGB(240, 240, 240),
					LayoutOrder = if primary then (100 + index) else index,
					ZIndex = 5,
					UICorner = { CornerRadius = Radius.Control },
					UIPadding = { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) },
					Parent = FooterBar,
				})
				if not primary then
					Interface.New("UIStroke", {
						Color = Color3.fromRGB(42, 42, 42),
						Thickness = 1,
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
						Parent = ActionBtn,
					})
				end
				ActionBtn.Activated:Connect(function()
					if type(actionConfig.Callback) == "function" then
						local ok, err = pcall(actionConfig.Callback)
						if not ok then
							warn("[StealthxUI] Status action failed: " .. tostring(err))
						end
					end
					if actionConfig.Close ~= false then
						controller:Close()
					end
				end)
			end

			CloseIconBtn.MouseButton1Click:Connect(function()
				controller:Close()
			end)
			if config.DismissOnBackdrop == true then
				Backdrop.MouseButton1Click:Connect(function()
					controller:Close()
				end)
			end

			SyncScrollHeight()
			task.defer(SyncScrollHeight)
			Services.TweenService
				:Create(Backdrop, TweenInfo.new(0.18, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
					BackgroundTransparency = 0.5,
				})
				:Play()
			Services.TweenService
				:Create(Card, TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
					GroupTransparency = 0,
					Position = UDim2.fromScale(0.5, 0.5),
				})
				:Play()
			Services.TweenService
				:Create(CardScale, TweenInfo.new(0.22, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
					Scale = 1,
				})
				:Play()

			return controller
		end

		function StealthxUI:ShowRateLimit(config: { [string]: any }?)
			config = if type(config) == "table" then config else {}
			config.Kind = "limit"
			config.Title = config.Title or "Too Many Requests"
			return self:ShowStatus(config)
		end

		function StealthxUI:ShowAlert(config: { [string]: any }?)
			return self:ShowStatus(config)
		end

		function StealthxUI:ShowWarning(config: { [string]: any }?)
			config = if type(config) == "table" then config else {}
			config.Kind = "warning"
			config.Title = config.Title or "Heads Up"
			return self:ShowStatus(config)
		end

		function StealthxUI:ShowError(config: { [string]: any }?)
			config = if type(config) == "table" then config else {}
			config.Kind = "error"
			config.Title = config.Title or "Something Went Wrong"
			return self:ShowStatus(config)
		end

		function StealthxUI:ShowExecutionRejected(config: { [string]: any }?)
			config = if type(config) == "table" then config else {}
			config.Kind = "ban"
			config.Title = config.Title or "Access Denied"
			return self:ShowStatus(config)
		end
	end
end)()

-- Module/Core/Loading.luau
modules["Core/Loading"] = (function()
	local Runtime = modules["Core/Runtime"]
	local Services = Runtime.Services
	local Interface = modules["Core/Interface"]
	local makeStatusObj = modules["Core/Screen"]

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
				Image = tostring(config.SplashImage or DEFAULT_LOADER_SPLASH),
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
				Image = tostring(stages[1].icon or ""),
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
				phaseIcon.Image = tostring(stage.icon or "")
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
end)()

-- Module/init.luau
local Signal = modules["Core/Signal"]
local Assets = modules["Core/Assets"]
local Icons = Assets.Icons
local ResolveAsset = Assets.ResolveAsset
local Interface = modules["Core/Interface"]
local Highlighter = modules["Core/Highlighter"]
local Notifications = modules["Core/Notifications"]
local CreateTopToast = Notifications.CreateTopToast
local makeStatusObj = modules["Core/Screen"]
local Background = modules["Window/Background"]
local CreateWindowBackground = Background.CreateWindowBackground
local CreateLogoAnimation = Background.CreateLogoAnimation
local installWindow = modules["Window/Create"]
local installStatus = modules["Core/Status"]
local installLoading = modules["Core/Loading"]

local StealthxUI = {
	Version = "3.0.0",
	Windows = {},
}

function StealthxUI:IsWindowActive(key: string?): boolean
	for _, window in ipairs(self.Windows) do
		if window.IsActive and (key == nil or window.WindowKey == key) then
			return true
		end
	end
	return false
end

function StealthxUI:DestroyActiveWindows(key: string?)
	for _, window in ipairs(table.clone(self.Windows)) do
		if key == nil or window.WindowKey == key then
			window:Unload()
		end
	end
end

Interface.CreateLogoAnimation = CreateLogoAnimation
Interface.CreateWindowBackground = CreateWindowBackground
installStatus(StealthxUI)
installLoading(StealthxUI)
installWindow(StealthxUI)
local standaloneTopToast = nil
local function getStandaloneTopToast()
	if standaloneTopToast and standaloneTopToast.Container and standaloneTopToast.Container.Parent then
		return standaloneTopToast
	end
	local guiParent = Interface.GetScreenParent()
	local existing = guiParent:FindFirstChild("StealthXStandaloneNotify")
	if existing and existing:IsA("ScreenGui") then
		existing:Destroy()
	end
	local gui = makeStatusObj("ScreenGui", nil, {
		Name = "StealthXStandaloneNotify",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 500010,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}) :: ScreenGui
	Interface.ProtectGui(gui)
	gui.Parent = guiParent
	standaloneTopToast = CreateTopToast(gui)
	return standaloneTopToast
end

function StealthxUI:TopNotify(optsOrText: any, duration: number?, icon: string?)
	return getStandaloneTopToast():Show(optsOrText, duration, icon)
end
StealthxUI.Notify = StealthxUI.TopNotify

StealthxUI.Interface = Interface
StealthxUI.Icons = Icons
StealthxUI.Highlighter = Highlighter
StealthxUI.Signal = Signal
StealthxUI.ResolveAsset = ResolveAsset

return StealthxUI
