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
