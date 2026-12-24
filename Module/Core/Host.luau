-- Optional host functions are absent in a standard LocalScript.
local protectGui = (type(syn) == "table" and typeof(syn.protect_gui) == "function" and syn.protect_gui)
	or (typeof(protect_gui) == "function" and protect_gui)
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

return {
	protectGui = protectGui,
	copyToClipboard = copyToClipboard,
	getCustomAsset = getCustomAsset,
	IdentifyExecutorName = IdentifyExecutorName,
}
