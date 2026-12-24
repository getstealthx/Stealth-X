local library = entry()
local moduleScript = Instance.new("ModuleScript", game:GetService("ReplicatedStorage"))
moduleScript.Name = "StealthxUI"
local function require(target)
	assert(target == moduleScript)
	return library
end

local loading = library:CreateLoadingScreen()
loading:SetStep(2)
loading:Close(true)
local status = library:ShowAlert({ Title = "Welcome", Content = "Ready" })
status:Close(true)
local signal = library.Signal.new()
local calls = 0
signal:Once(function()
	calls += 1
end)
signal:Connect(function()
	calls += 1
end)
signal:Fire()
signal:Fire()
assert(calls == 3 and #signal.Connections == 1)

local existing = Instance.new("ScreenGui", game:GetPlayerGui())
existing.Name = "Settings"
local first = library:CreateWindow({
	Title = "Settings",
	bgAnimated = true,
	logoAnimated = true,
	User = {
		Anonymous = true,
	},
})
assert(existing.Parent ~= nil)
local window = library:CreateWindow({ Title = "Settings" })
assert(not first.IsActive and #library.Windows == 1)
window:SetLogo("home")
window:SetLogoAnimated(true)
window:SetBackgroundImage(123)
window:SetBgAnimated(true)
window:Toggle(false)
window:Toggle(true)
assert(window.BackgroundImage.Image == "rbxassetid://123")
assert(window.BackgroundImage.Visible)
window:SetBackgroundImageEnabled(false)
assert(not window.BackgroundImage.Visible)
library.Icons.Register("example", 123)
assert(library.Icons.GetAssetId("example") == "rbxassetid://123")
local tab = window:AddTab("Preferences", "example")
local settings, profiles = window:BuildConfigSection(tab)
assert(settings and not profiles)
local drawer = window:CreateSheet({ Title = "Preview" })
drawer:AddLabel("Contents")
drawer:Open()
drawer:Close()
window:AddLanguage("id", { Name = "Indonesia", Texts = { Preferences = "Pengaturan" } })
assert(window:SetLanguage("id") and window:Translate("Preferences") == "Pengaturan")
window:ShowAnnouncement({ Title = "News", Content = "Local display" })
window:TopNotify("Ready")
local sent
local notes = window:AddTabSection("Tools"):AddChatTab({
	Title = "Notes",
	MaxLength = 2,
	OnSend = function(text)
		sent = text
	end,
})
for _, child in ipairs(notes.Page:GetDescendants()) do
	if child:IsA("TextBox") then
		child.Text = "  héllo "
		child.FocusLost:Fire(true)
	end
end
assert(sent == "hé")
assert(notes:AddMessage({ Id = 1, Text = "Hello" }))
assert(not notes:AddMessage({ Id = 1, Text = "Duplicate" }))
library:DestroyActiveWindows()
assert(not library:IsWindowActive() and requestCount == 0)
print("PASS client without file access, icons, animations, events, translations and local messages")
