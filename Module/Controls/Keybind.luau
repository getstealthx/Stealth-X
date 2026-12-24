local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local TrackConnection = Runtime.TrackConnection
local Utilities = require(script.Parent.Parent.Core.Utilities)
local FormatKeyName = Utilities.FormatKeyName
local ResolveKeyEnum = Utilities.ResolveKeyEnum
local Assets = require(script.Parent.Parent.Core.Assets)
local Fonts = Assets.Fonts
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local ContextMenu = context.ContextMenu
	local ConfigStore = context.ConfigStore
	local Flags = context.Flags
	local ConnectionBucket = context.ConnectionBucket
	local AttachElementHelpers = context.AttachElementHelpers
	local CreateElementCard = context.CreateElementCard

	function Section:AddKeybind(
		flagName: string,
		Options: {
			Text: string?,
			Title: string?,
			Desc: string?,
			Icon: (string | number)?,
			Default: (Enum.KeyCode | Enum.UserInputType | string)?,
			Mode: ("Toggle" | "Hold" | "Always")?,
			Callback: ((active: boolean) -> ())?,
			ChangedCallback: ((newKey: EnumItem?) -> ())?,
		}
	)
		local flagKey = self.Prefix .. flagName
		local labelText = Options.Text or Options.Title or "Shortcut"
		local saved = ConfigStore:Get(flagKey, nil)
		local defaultKey = ResolveKeyEnum(Options.Default)
		local defaultMode = Options.Mode or "Toggle"

		local initialKey = if type(saved) == "table" then ResolveKeyEnum(saved.Key) else defaultKey
		local initialMode = if type(saved) == "table" and saved.Mode then saved.Mode else defaultMode

		local Keybind = {
			Type = "Keybind",
			Idx = flagKey,
			Default = defaultKey,
			DefaultMode = defaultMode,
			Value = initialKey,
			Mode = initialMode,
			Active = initialMode == "Always",
			Listening = false,
		}

		local Row = CreateElementCard(self.Parent, {
			Title = labelText,
			Desc = Options.Desc,
			Icon = Options.Icon,
			Clickable = false,
			RightReserve = 72,
		})

		local KeyButton = Interface.New("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(48, 24),
			BackgroundColor3 = Color3.fromRGB(10, 10, 10),
			BackgroundTransparency = 0.58,
			Text = FormatKeyName(initialKey),
			TextSize = 12,
			FontFace = Fonts.Mono,
			UICorner = { CornerRadius = UDim.new(0, 8) },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.88,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) },
			Parent = Row,
		})

		local function Persist()
			ConfigStore:Set(flagKey, {
				Key = if Keybind.Value then Keybind.Value.Name else "None",
				Mode = Keybind.Mode,
			})
		end

		local function RefreshText()
			KeyButton.Text = if Keybind.Listening then "..." else FormatKeyName(Keybind.Value)
			KeyButton.TextColor3 = if Keybind.Listening
				then Color3.fromRGB(255, 210, 90)
				else Color3.new(1, 1, 1)
		end

		function Keybind:GetState(): boolean
			if self.Mode == "Always" then
				return true
			end
			return self.Active
		end

		function Keybind:SetKey(newKey: EnumItem | string | nil)
			self.Value = ResolveKeyEnum(newKey)
			self.Listening = false
			Persist()
			RefreshText()
			if Options.ChangedCallback then
				Options.ChangedCallback(self.Value)
			end
		end

		function Keybind:SetMode(newMode: "Toggle" | "Hold" | "Always")
			self.Mode = newMode
			self.Active = newMode == "Always"
			Persist()
		end

		function Keybind:Reset()
			self:SetKey(self.Default)
			self:SetMode(self.DefaultMode)
		end

		function Keybind:Serialize()
			return { Key = if self.Value then self.Value.Name else "None", Mode = self.Mode }
		end
		function Keybind:Deserialize(v)
			if type(v) == "table" then
				if v.Key ~= nil then
					self:SetKey(v.Key)
				end
				if v.Mode then
					self:SetMode(v.Mode)
				end
			end
		end

		local ModeMenu = ContextMenu:Create(KeyButton, {
			{
				Text = "Toggle",
				TextProperties = function()
					return { TextTransparency = if Keybind.Mode == "Toggle" then 0 else 0.5 }
				end,
				Callback = function()
					Keybind:SetMode("Toggle")
				end,
			},
			{
				Text = "Hold",
				TextProperties = function()
					return { TextTransparency = if Keybind.Mode == "Hold" then 0 else 0.5 }
				end,
				Callback = function()
					Keybind:SetMode("Hold")
				end,
			},
			{
				Text = "Always On",
				TextProperties = function()
					return { TextTransparency = if Keybind.Mode == "Always" then 0 else 0.5 }
				end,
				Callback = function()
					Keybind:SetMode("Always")
				end,
			},
		})

		KeyButton.MouseButton1Click:Connect(function()
			Keybind.Listening = true
			RefreshText()
		end)
		KeyButton.MouseButton2Click:Connect(function()
			ModeMenu.Toggle()
		end)

		local function MatchesInput(inputObject: InputObject): boolean
			if not Keybind.Value then
				return false
			end
			if Keybind.Value.EnumType == Enum.KeyCode then
				return inputObject.KeyCode == Keybind.Value
			end
			return inputObject.UserInputType == Keybind.Value
		end

		TrackConnection(
			Services.UserInputService.InputBegan:Connect(function(inputObject, gpe)
				if Keybind.Listening then
					if inputObject.UserInputType == Enum.UserInputType.Keyboard then
						if
							inputObject.KeyCode == Enum.KeyCode.Escape
							or inputObject.KeyCode == Enum.KeyCode.Backspace
						then
							Keybind:SetKey(nil)
						elseif inputObject.KeyCode ~= Enum.KeyCode.Unknown then
							Keybind:SetKey(inputObject.KeyCode)
						end
					elseif
						inputObject.UserInputType == Enum.UserInputType.MouseButton2
						or inputObject.UserInputType == Enum.UserInputType.MouseButton3
					then
						Keybind:SetKey(inputObject.UserInputType)
					end
					return
				end

				if gpe or not MatchesInput(inputObject) then
					return
				end
				if Keybind.Mode == "Toggle" then
					Keybind.Active = not Keybind.Active
					if Options.Callback then
						Options.Callback(Keybind.Active)
					end
				elseif Keybind.Mode == "Hold" then
					Keybind.Active = true
					if Options.Callback then
						Options.Callback(true)
					end
				end
			end),
			ConnectionBucket
		)

		TrackConnection(
			Services.UserInputService.InputEnded:Connect(function(inputObject)
				if Keybind.Mode == "Hold" and MatchesInput(inputObject) and Keybind.Active then
					Keybind.Active = false
					if Options.Callback then
						Options.Callback(false)
					end
				end
			end),
			ConnectionBucket
		)

		AttachElementHelpers(Keybind, Row, Options)
		Flags[flagKey] = Keybind
		self:_IndexSearch(labelText, Row)
		return Keybind
	end
end
