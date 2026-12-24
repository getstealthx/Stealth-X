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
