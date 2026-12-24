-- Luau CLI doubles for UI construction, signals, timers, assets and a local transport.
-- No networking, game account, files outside this process or real rendering.
local rawType = type
function typeof(x)
	return if rawType(x) == "table" and rawget(x, "_kind") then x._kind else rawType(x)
end
function type(x)
	return if typeof(x) ~= rawType(x) then "userdata" else rawType(x)
end
function warn(...)
	error(table.concat({ ... }, " "), 2)
end

local queue = {}
task = {}
local function step(t, ...)
	local ok, err = coroutine.resume(t, ...)
	if not ok then
		error(debug.traceback(t, tostring(err)), 2)
	end
end
function task.spawn(f, ...)
	local t = if type(f) == "thread" then f else coroutine.create(f)
	step(t, ...)
	return t
end
function task.defer(f, ...)
	local t = coroutine.create(f)
	table.insert(queue, { t, ... })
	return t
end
function task.wait()
	table.insert(queue, { coroutine.running(), 1 / 60 })
	return coroutine.yield()
end
function task.delay(_, f, ...)
	return task.defer(f, ...)
end
function task.cancel(t)
	coroutine.close(t)
end
function frames(n)
	for _ = 1, n do
		local pending = queue
		queue = {}
		for _, job in ipairs(pending) do
			if coroutine.status(job[1]) == "suspended" then
				step(table.unpack(job))
			end
		end
	end
end
function signal()
	local e = { listeners = {} }
	function e:Connect(cb)
		local c = { Connected = true, callback = cb }
		function c:Disconnect()
			self.Connected = false
		end
		table.insert(self.listeners, c)
		return c
	end
	function e:Once(cb)
		local c
		c = self:Connect(function(...)
			c:Disconnect()
			cb(...)
		end)
		return c
	end
	function e:Fire(...)
		for _, c in ipairs(self.listeners) do
			if c.Connected then
				c.callback(...)
			end
		end
	end
	function e:Wait()
		local thread = coroutine.running()
		self:Once(function(...)
			task.spawn(thread, ...)
		end)
		return coroutine.yield()
	end
	function e:count()
		local n = 0
		for _, c in ipairs(self.listeners) do
			if c.Connected then
				n += 1
			end
		end
		return n
	end
	return e
end
Enum = setmetatable({}, {
	__index = function(t, k)
		local group = setmetatable({}, {
			__index = function(g, n)
				local item = { _kind = "EnumItem", Name = n, Value = 1, EnumType = g }
				g[n] = item
				return item
			end,
		})
		t[k] = group
		return group
	end,
})
local function value(k)
	return { _kind = k }
end
local function vec(x, y, z)
	return setmetatable(
		{ _kind = if z then "Vector3" else "Vector2", X = x or 0, Y = y or 0, Z = z or 0, Magnitude = 1 },
		{
			__add = function(a, b)
				return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
			end,
			__sub = function(a, b)
				return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
			end,
			__mul = function(a, b)
				return vec(a.X * b, a.Y * b, a.Z * b)
			end,
			__div = function(a, b)
				return vec(a.X / b, a.Y / b, a.Z / b)
			end,
		}
	)
end
Vector2 = { new = vec, zero = vec() }
Vector3 = { new = vec, zero = vec(0, 0, 0) }
UDim = {
	new = function(s, o)
		return { _kind = "UDim", Scale = s or 0, Offset = o or 0 }
	end,
}
UDim2 = {
	new = function(a, b, c, d)
		return { _kind = "UDim2", X = UDim.new(a, b), Y = UDim.new(c, d) }
	end,
}
function UDim2.fromScale(a, b)
	return UDim2.new(a, 0, b, 0)
end
function UDim2.fromOffset(a, b)
	return UDim2.new(0, a, 0, b)
end
CFrame = {
	new = function()
		return { _kind = "CFrame", Position = vec(0, 0, 0) }
	end,
}
CFrame.lookAt = CFrame.new
local function color(r, g, b)
	return {
		_kind = "Color3",
		R = r,
		G = g,
		B = b,
		ToHex = function()
			return "ffffff"
		end,
		ToHSV = function()
			return 0, 0, 1
		end,
	}
end
Color3 = { new = color, fromRGB = color, fromHSV = color, fromHex = color }
function Color3.toHSV()
	return 0, 0, 1
end
Font = {
	new = function(f, w)
		return { _kind = "Font", Family = f, Weight = w }
	end,
}
Font.fromId = Font.new
Font.fromEnum = Font.new
TweenInfo = {
	new = function()
		return value("TweenInfo")
	end,
}
NumberSequence = TweenInfo
NumberSequenceKeypoint = TweenInfo
ColorSequence = TweenInfo
ColorSequenceKeypoint = TweenInfo
local events = {}
for name in
	string.gmatch(
		"Activated MouseButton1Click MouseButton1Down MouseButton1Up MouseButton2Click MouseButton2Down MouseEnter MouseLeave MouseMoved InputBegan InputChanged InputEnded AncestryChanged Destroying Changed ChildAdded ChildRemoved Focused FocusLost AbsoluteSizeChanged TouchTap Heartbeat RenderStepped Event Completed DescendantAdded DescendantRemoving",
		"%w+"
	)
do
	events[name] = true
end
local api = {}
local gui = {
	Frame = true,
	TextButton = true,
	TextLabel = true,
	TextBox = true,
	ImageLabel = true,
	ImageButton = true,
	ViewportFrame = true,
	ScrollingFrame = true,
	CanvasGroup = true,
}
function api:IsA(k)
	return self.ClassName == k
		or k == "Instance"
		or k == "GuiObject" and gui[self.ClassName]
		or k == "LayerCollector" and self.ClassName == "ScreenGui"
		or k == "GuiButton" and (self.ClassName == "TextButton" or self.ClassName == "ImageButton")
end
function api:GetPropertyChangedSignal(k)
	if not self._signals[k] then
		self._signals[k] = signal()
	end
	return self._signals[k]
end
function api:GetChildren()
	return table.clone(self._children)
end
function api:GetDescendants()
	local res = {}
	for _, c in ipairs(self._children) do
		table.insert(res, c)
		for _, d in ipairs(c:GetDescendants()) do
			table.insert(res, d)
		end
	end
	return res
end
function api:FindFirstChild(k, recursive)
	for _, v in ipairs(if recursive then self:GetDescendants() else self._children) do
		if v.Name == k then
			return v
		end
	end
end
function api:FindFirstChildOfClass(k)
	for _, v in ipairs(self._children) do
		if v.ClassName == k then
			return v
		end
	end
end
function api:FindFirstAncestorOfClass(k)
	local node = self.Parent
	while node do
		if node.ClassName == k then
			return node
		end
		node = node.Parent
	end
end
function api:SetAttribute(k, v)
	self._attrs[k] = v
end
function api:GetAttribute(k)
	return self._attrs[k]
end
function api:Destroy()
	self.Destroying:Fire()
	for _, child in ipairs(self:GetChildren()) do
		child:Destroy()
	end
	self.Parent = nil
end
function api:Clone()
	return Instance.new(self.ClassName)
end
function api:CaptureFocus() end
function api:ReleaseFocus() end
function api:Fire(...)
	self.Event:Fire(...)
end
function api:IsFocused()
	return false
end
function api:GetBoundingBox()
	return CFrame.new(), vec(1, 1, 1)
end
local mt = {}
function mt.__index(t, k)
	if api[k] then
		return api[k]
	end
	if events[k] and not t._p[k] then
		t._p[k] = signal()
	end
	return t._p[k]
end
function mt.__newindex(t, k, v)
	local old = t._p[k]
	if old == v then
		return
	end
	t._p[k] = v
	if k == "Parent" then
		if old then
			table.remove(old._children, table.find(old._children, t))
		end
		if v then
			table.insert(v._children, t)
		end
		if t._p.AncestryChanged then
			t.AncestryChanged:Fire(t, v)
		end
	end
	if t._signals[k] then
		t._signals[k]:Fire()
	end
end
Instance = {}
function Instance.new(k, parent)
	local p = {
		Name = k,
		ClassName = k,
		Visible = true,
		Enabled = true,
		AbsoluteSize = vec(1280, 720),
		AbsolutePosition = vec(0, 0),
		AbsoluteCanvasSize = vec(320, 200),
		AbsoluteWindowSize = vec(320, 200),
		AbsoluteContentSize = vec(320, 200),
		TextBounds = vec(60, 14),
		Position = UDim2.new(),
		Size = UDim2.new(),
		AnchorPoint = vec(),
		CanvasPosition = vec(),
		Text = "",
		BackgroundTransparency = 0,
		TextTransparency = 0,
		ImageTransparency = 0,
		LayoutOrder = 0,
		Archivable = true,
	}
	local x = setmetatable({ _kind = "Instance", _children = {}, _signals = {}, _attrs = {}, _p = p }, mt)
	x.Parent = parent
	return x
end
local services = {}
game = { PlaceId = 100 }
function game:GetService(name)
	if not services[name] then
		services[name] = Instance.new(name)
	end
	return services[name]
end
workspace = game:GetService("Workspace")
local player = Instance.new("Player")
player.Name = "Example"
player.UserId = 423
game:GetService("Players").LocalPlayer = player
game:GetService("TweenService").Create = function(_, obj, _, props)
	return {
		Play = function()
			for k, v in pairs(props) do
				obj[k] = v
			end
		end,
		Cancel = function() end,
		Pause = function() end,
		Completed = signal(),
	}
end
local storage = {}
function isfile(name)
	return storage[name] ~= nil
end
function isfolder()
	return true
end
function makefolder() end
function readfile(name)
	return storage[name]
end
function writefile(name, data)
	storage[name] = data
end
local http = game:GetService("HttpService")
http.JSONEncode = function(_, t)
	return "saved"
end
http.JSONDecode = function(_, body)
	if body == "profile" then
		return { late = true }
	end
	return {}
end
local function unexpectedRequest()
	requestCount += 1
	error("Unexpected request")
end
requestCount = 0
request = unexpectedRequest
game.HttpGet = unexpectedRequest
http.RequestAsync = unexpectedRequest
http.GetAsync = unexpectedRequest
http.PostAsync = unexpectedRequest
http.GenerateGUID = function()
	return "test"
end
local playerGui = Instance.new("PlayerGui", player)
function api:WaitForChild(name)
	return assert(self:FindFirstChild(name), name)
end
function api:Pause() end
function game:GetPlayerGui()
	return playerGui
end
