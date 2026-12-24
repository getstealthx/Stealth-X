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
