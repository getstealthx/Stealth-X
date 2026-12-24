local Runtime = require(script.Parent.Runtime)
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
