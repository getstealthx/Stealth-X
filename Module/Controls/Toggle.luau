local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Radius = Runtime.Radius
local Assets = require(script.Parent.Parent.Core.Assets)
local Icons = Assets.Icons
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local ConfigStore = context.ConfigStore
	local Flags = context.Flags
	local AttachElementHelpers = context.AttachElementHelpers
	local CreateElementCard = context.CreateElementCard

	function Section:AddToggle(
		flagName: string,
		Options: {
			Text: string?,
			Title: string?,
			Desc: string?,
			Icon: (string | number)?,
			Type: ("Toggle" | "Checkbox")?,
			Default: boolean?,
			Transient: boolean?,
			Risky: boolean?,
			PreSetCallback: ((boolean) -> boolean?)?,
			Callback: ((boolean) -> ())?,
		}
	)
		if Options.Type == "Checkbox" then
			return self:AddCheckbox(flagName, Options)
		end
		local flagKey = self.Prefix .. flagName
		local labelText = Options.Text or Options.Title or "Toggle"
		local Toggle = {
			Type = "Toggle",
			Idx = flagKey,
			Default = Options.Default or false,
			Value = if Options.Transient
				then Options.Default == true
				else ConfigStore:Get(flagKey, Options.Default or false),
			Risky = Options.Risky or false,
		}

		local UI, _, DescLabel = CreateElementCard(self.Parent, {
			Title = labelText,
			Desc = Options.Desc,
			Icon = Options.Icon,
			TitleColor = if Toggle.Risky then Color3.fromRGB(255, 145, 50) else Color3.new(1, 1, 1),
			Clickable = true,
			RightReserve = 46,
		})

		local OnColor = Color3.fromRGB(52, 199, 89)
		local OffColor = Color3.fromRGB(36, 36, 36)
		local KnobOnColor = Color3.new(1, 1, 1)
		local KnobOffColor = Color3.fromRGB(180, 180, 180)
		local Track = Interface.New("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(38, 22),
			BackgroundColor3 = OffColor,
			UICorner = { CornerRadius = Radius.Pill },
			Parent = UI,
		})
		local TrackStroke = Interface.New("UIStroke", {
			Color = Color3.new(1, 1, 1),
			Transparency = 0.8,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = Track,
		})
		local Knob = Interface.New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = KnobOffColor,
			Size = UDim2.fromOffset(16, 16),
			UICorner = { CornerRadius = Radius.Pill },
			Parent = Track,
		})

		local function UpdateVisual(instant: boolean?)
			local color = if Toggle.Value then OnColor else OffColor
			local trackTransparency = if Toggle.Value then 0 else 0.15
			local strokeTransparency = if Toggle.Value then 1 else 0.8
			local knobColor = if Toggle.Value then KnobOnColor else KnobOffColor
			local position = if Toggle.Value then UDim2.new(1, -11, 0.5, 0) else UDim2.new(0, 11, 0.5, 0)
			local size = if Toggle.Value then UDim2.fromOffset(18, 18) else UDim2.fromOffset(16, 16)
			if instant then
				Track.BackgroundColor3 = color
				Track.BackgroundTransparency = trackTransparency
				TrackStroke.Transparency = strokeTransparency
				Knob.BackgroundColor3 = knobColor
				Knob.Position = position
				Knob.Size = size
				return
			end
			Services.TweenService
				:Create(
					Track,
					DefaultTweenInfo,
					{ BackgroundColor3 = color, BackgroundTransparency = trackTransparency }
				)
				:Play()
			Services.TweenService
				:Create(TrackStroke, DefaultTweenInfo, { Transparency = strokeTransparency })
				:Play()
			Services.TweenService
				:Create(
					Knob,
					DefaultTweenInfo,
					{ BackgroundColor3 = knobColor, Position = position, Size = size }
				)
				:Play()
		end

		function Toggle:SetValue(newValue: boolean)
			if Options.PreSetCallback and Options.PreSetCallback(newValue) == false then
				return
			end
			if not Options.Transient then
				ConfigStore:Set(flagKey, newValue)
			end
			Toggle.Value = newValue
			UpdateVisual()
			if Options.Callback then
				Options.Callback(Toggle.Value)
			end
		end
		function Toggle:SetDesc(text: string)
			if DescLabel then
				DescLabel.Text = text
			end
		end
		function Toggle:Reset()
			Toggle:SetValue(Toggle.Default)
		end
		function Toggle:Serialize()
			return Toggle.Value
		end
		function Toggle:Deserialize(v)
			if type(v) == "boolean" then
				Toggle:SetValue(v)
			end
		end

		AttachElementHelpers(Toggle, UI, Options)
		UI.MouseButton1Click:Connect(function()
			if Toggle.Locked then
				return
			end
			Toggle:SetValue(not Toggle.Value)
		end)
		UpdateVisual(true)
		if not Options.Transient then
			Flags[flagKey] = Toggle
		end
		self:_IndexSearch(labelText, UI)
		return Toggle
	end
	function Section:AddCheckbox(
		flagName: string,
		Options: {
			Text: string?,
			Title: string?,
			Desc: string?,
			Icon: (string | number)?,
			Type: ("Toggle" | "Checkbox")?,
			Default: boolean?,
			Risky: boolean?,
			PreSetCallback: ((boolean) -> boolean?)?,
			Callback: ((boolean) -> ())?,
		}
	)
		local flagKey = self.Prefix .. flagName
		local labelText = Options.Text or Options.Title or "Checkbox"
		local Checkbox = {
			Type = "Checkbox",
			Idx = flagKey,
			Default = Options.Default or false,
			Value = ConfigStore:Get(flagKey, Options.Default or false),
			Risky = Options.Risky or false,
		}

		local UI = CreateElementCard(self.Parent, {
			Title = labelText,
			Desc = Options.Desc,
			Icon = Options.Icon,
			TitleColor = if Checkbox.Risky then Color3.fromRGB(255, 145, 50) else Color3.new(1, 1, 1),
			Clickable = true,
			RightReserve = 30,
		})

		local OnColor = Color3.fromRGB(240, 240, 240)
		local OffColor = Color3.fromRGB(18, 18, 18)
		local Box = Interface.New("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = OffColor,
			UICorner = { CornerRadius = UDim.new(0, 6) },
			Parent = UI,
		})
		local BoxStroke = Interface.New("UIStroke", {
			Color = Color3.new(1, 1, 1),
			Transparency = 0.8,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = Box,
		})
		local CheckIcon = Interface.NewIcon("check", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(13, 13),
			IconColor3 = Color3.fromRGB(12, 12, 12),
			IconTransparency = 1,
			Parent = Box,
		})

		local function UpdateVisual(instant: boolean?)
			local color = if Checkbox.Value then OnColor else OffColor
			local boxTransparency = if Checkbox.Value then 0 else 0.72
			local strokeTransparency = if Checkbox.Value then 0.2 else 0.8
			local iconTransparency = if Checkbox.Value then 0 else 1
			local iconSize = if Checkbox.Value then UDim2.fromOffset(13, 13) else UDim2.fromOffset(8, 8)
			if instant then
				Box.BackgroundColor3 = color
				Box.BackgroundTransparency = boxTransparency
				BoxStroke.Transparency = strokeTransparency
				Icons.SetProperties(CheckIcon, { IconTransparency = iconTransparency })
				CheckIcon.Size = iconSize
				return
			end
			Services.TweenService
				:Create(
					Box,
					DefaultTweenInfo,
					{ BackgroundColor3 = color, BackgroundTransparency = boxTransparency }
				)
				:Play()
			Services.TweenService
				:Create(BoxStroke, DefaultTweenInfo, { Transparency = strokeTransparency })
				:Play()
			local iconProps =
				Icons.ResolveProperties(CheckIcon.ClassName, { IconTransparency = iconTransparency })
			iconProps.Size = iconSize
			Services.TweenService:Create(CheckIcon, DefaultTweenInfo, iconProps):Play()
		end

		function Checkbox:SetValue(newValue: boolean)
			if Options.PreSetCallback and Options.PreSetCallback(newValue) == false then
				return
			end
			ConfigStore:Set(flagKey, newValue)
			Checkbox.Value = newValue
			UpdateVisual()
			if Options.Callback then
				Options.Callback(Checkbox.Value)
			end
		end
		function Checkbox:Reset()
			Checkbox:SetValue(Checkbox.Default)
		end
		function Checkbox:Serialize()
			return Checkbox.Value
		end
		function Checkbox:Deserialize(v)
			if type(v) == "boolean" then
				Checkbox:SetValue(v)
			end
		end

		AttachElementHelpers(Checkbox, UI, Options)
		UI.MouseButton1Click:Connect(function()
			if Checkbox.Locked then
				return
			end
			Checkbox:SetValue(not Checkbox.Value)
		end)
		UpdateVisual(true)
		Flags[flagKey] = Checkbox
		self:_IndexSearch(labelText, UI)
		return Checkbox
	end
	Section.CreateCheckbox = Section.AddCheckbox
end
