local Utilities = require(script.Parent.Utilities)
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
