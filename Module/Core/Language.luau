local Assets = require(script.Parent.Assets)
local NormalizeIcon = Assets.NormalizeIcon
local Interface = require(script.Parent.Interface)

-- Keep source strings separate from rendered text. Only explicit UI labels participate.
local function CreateLanguageController(store)
	local api = {}
	local bindings, languages, order = {}, {}, {}
	local current, button, menu
	local preferred = store:Get("__StealthxLanguage", nil)

	function api.Translate(source)
		local active = languages[current]
		return (active and active.Texts[source]) or source
	end

	local function render(label, entry)
		entry.rendered = api.Translate(entry.source)
		if label.Text ~= entry.rendered then
			label.Text = entry.rendered
		end
	end

	function api.New(class, props)
		local label = Interface.New(class, props)
		local entry = { source = label.Text }
		bindings[label] = entry
		render(label, entry)
		-- Existing setters and direct label updates supply new source text.
		label:GetPropertyChangedSignal("Text"):Connect(function()
			if label.Text ~= entry.rendered then
				entry.source = label.Text
				render(label, entry)
			end
		end)
		label.Destroying:Connect(function()
			bindings[label] = nil
		end)
		return label
	end

	local observers = {}
	function api.Watch(owner, callback)
		observers[owner] = callback
		owner.Destroying:Connect(function()
			observers[owner] = nil
		end)
		callback()
	end

	function api.Install(window, parent, context, titleHolder, createTopButton)
		local globe, custom, displayed
		local function isEmoji(value)
			return type(value) == "string" and value:find("[\128-\255]") ~= nil
		end

		local function updateIcon()
			local value = languages[current].Icon
			if value == displayed then
				return
			end
			if custom then
				custom:Destroy()
				custom = nil
			end
			displayed = value
			if isEmoji(value) then
				custom = Interface.New("TextLabel", {
					Name = "LanguageEmoji",
					Text = value,
					TextSize = 18,
					BackgroundTransparency = 1,
					TextColor3 = Color3.new(1, 1, 1),
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(24, 24),
					Parent = button,
				})
			elseif value and value ~= "" and value ~= "globe" then
				custom = Interface.NewIcon(NormalizeIcon(value), {
					Name = "LanguageIcon",
					Size = UDim2.fromScale(1, 1),
					IconTransparency = 0.12,
					Parent = button,
				})
				if custom:IsA("ImageLabel") and custom.Image == "" then
					custom:Destroy()
					custom = nil
				end
			end
			globe.Visible = custom == nil
		end

		local function refresh()
			updateIcon()
			for _, callback in pairs(observers) do
				callback()
			end
			for label, entry in pairs(bindings) do
				if label.Text ~= entry.rendered then
					entry.source = label.Text
				end
				render(label, entry)
			end
		end

		function window:GetLanguage()
			return current
		end
		function window:Translate(source: string)
			return api.Translate(source)
		end
		function window:SetLanguage(code: string)
			if not languages[code] then
				return false
			end
			current, preferred = code, code
			store:Set("__StealthxLanguage", code)
			menu.Close()
			refresh()
			return true
		end

		function window:AddLanguage(code: string, options)
			assert(type(code) == "string" and code ~= "", "Expected language code")
			assert(
				type(options) == "table" and type(options.Texts or {}) == "table",
				"Expected language options"
			)
			assert(
				options.Icon == nil or type(options.Icon) == "string" or type(options.Icon) == "number",
				"Expected emoji, icon name or asset ID"
			)
			local texts = options.Texts or {}
			for key, value in pairs(texts) do
				assert(type(key) == "string" and type(value) == "string", "Translations must be strings")
			end
			if not languages[code] then
				table.insert(order, code)
			end
			languages[code] = { Name = tostring(options.Name or code), Texts = texts, Icon = options.Icon }
			if not button then
				button, globe = createTopButton("globe", -11)
				button.Name = "LanguageDropdown"
				local layout = parent:FindFirstChildOfClass("UIListLayout")
				local function resize()
					local scale = context.GetDPIScale()
					local width = layout.AbsoluteContentSize.X / math.max(0.1, scale)
					titleHolder.Size = UDim2.new(1, -math.max(245, math.ceil(width) + 60), 0, 22)
				end
				layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(resize)
				resize()
				menu = context:Create(button, {}, false, { MaxHeight = 220, MinWidth = 175 })
				button.MouseButton1Click:Connect(menu.Toggle)
				window:OnUnload(function()
					menu.Close()
					menu:SetOptions({})
					table.clear(bindings)
					table.clear(observers)
				end)
			end
			local items = {}
			for _, id in ipairs(order) do
				table.insert(items, {
					Text = function()
						local lang = languages[id]
						local prefix = if isEmoji(lang.Icon) then lang.Icon .. "  " else ""
						return prefix .. lang.Name .. (if current == id then "  ✓" else "")
					end,
					Callback = function()
						window:SetLanguage(id)
					end,
				})
			end
			menu.Close()
			menu:SetOptions(items)
			if not current or preferred == code or (options.Default and not languages[preferred]) then
				current = code
			end
			refresh()
			return self
		end
	end
	return api
end

return CreateLanguageController
