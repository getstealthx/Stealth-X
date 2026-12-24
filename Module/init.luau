local Signal = require(script.Core.Signal)
local Assets = require(script.Core.Assets)
local Icons = Assets.Icons
local ResolveAsset = Assets.ResolveAsset
local Interface = require(script.Core.Interface)
local Highlighter = require(script.Core.Highlighter)
local Notifications = require(script.Core.Notifications)
local CreateTopToast = Notifications.CreateTopToast
local makeStatusObj = require(script.Core.Screen)
local Background = require(script.Window.Background)
local CreateWindowBackground = Background.CreateWindowBackground
local CreateLogoAnimation = Background.CreateLogoAnimation
local installWindow = require(script.Window.Create)
local installStatus = require(script.Core.Status)
local installLoading = require(script.Core.Loading)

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
