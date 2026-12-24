local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ Connections = {} }, Signal)
end

function Signal:Connect(callback)
	local connection = { Connected = true, Enabled = true, Callback = callback }
	local connections = self.Connections
	function connection:Disconnect()
		if not self.Connected then
			return
		end
		self.Connected = false
		local index = table.find(connections, self)
		if index then
			table.remove(connections, index)
		end
	end
	function connection:Enable()
		self.Enabled = true
	end
	function connection:Disable()
		self.Enabled = false
	end
	table.insert(self.Connections, connection)
	return connection
end

function Signal:Once(callback)
	local connection
	connection = self:Connect(function(...)
		connection:Disconnect()
		callback(...)
	end)
	return connection
end

function Signal:Fire(...)
	for _, connection in ipairs(table.clone(self.Connections)) do
		if connection.Connected and connection.Enabled then
			task.spawn(connection.Callback, ...)
		end
	end
end

return Signal
