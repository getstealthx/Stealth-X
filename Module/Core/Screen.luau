local function makeStatusObj(className: string, parent: Instance?, properties: { [string]: any }?)
	local object = Instance.new(className)
	for key, value in pairs(properties or {}) do
		(object :: any)[key] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

return makeStatusObj
