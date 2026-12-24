local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StealthxUI = require(ReplicatedStorage:WaitForChild("StealthxUI"))

local window = StealthxUI:CreateWindow({
	Title = "Control room",
	Subtitle = "StealthxUI",
	ToggleKey = Enum.KeyCode.RightControl,
	User = { Anonymous = true },
})

local home = window:AddTab("Home", "home")
local appearance = home:AddLeftSection("Appearance")
local preview = home:AddRightSection("Preview")

local progress = preview:AddProgressBar("progress", {
	Title = "Completion",
	Min = 0,
	Max = 100,
	Value = 40,
})

appearance:AddSlider("amount", {
	Title = "Progress",
	Min = 0,
	Max = 100,
	Default = 40,
	Callback = function(value)
		progress:SetValue(value)
	end,
})

appearance:AddToggle("glass", {
	Title = "Translucent panels",
	Default = true,
	Callback = function(enabled)
		window:SetAcrylic(enabled)
	end,
})

local format = appearance:AddDropdown("style", {
	Title = "Message style",
	Values = { "Short", "Detailed" },
	Default = "Short",
})

preview:AddButton("Show message", function()
	local message = if format.Value == "Short" then "Ready" else "Your interface is ready to use."
	window:TopNotify(message)
end)

window:AddTab("Settings", "settings", function(tab)
	window:BuildConfigSection(tab)
end)
