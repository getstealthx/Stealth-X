local Host = require(script.Parent.Host)
local protectGui = Host.protectGui
local Runtime = require(script.Parent.Runtime)
local LocalPlayer = Runtime.LocalPlayer
local Assets = require(script.Parent.Assets)
local Fonts = Assets.Fonts
local Icons = Assets.Icons

local Interface = {}
local DefaultProperties = {
	Frame = { BorderSizePixel = 0 },
	ScrollingFrame = { BorderSizePixel = 0, ScrollBarThickness = 0, ScrollBarImageTransparency = 1 },
	ImageLabel = { BackgroundTransparency = 1, BorderSizePixel = 0 },
	ImageButton = { BackgroundTransparency = 1, BorderSizePixel = 0 },
	TextLabel = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = Fonts.Inter,
		RichText = true,
		TextColor3 = Color3.new(1, 1, 1),
	},
	TextButton = {
		AutoButtonColor = false,
		BorderSizePixel = 0,
		FontFace = Fonts.Inter,
		RichText = true,
		TextColor3 = Color3.new(1, 1, 1),
	},
	TextBox = {
		BorderSizePixel = 0,
		FontFace = Fonts.Inter,
		ClipsDescendants = true,
		RichText = false,
		TextColor3 = Color3.new(1, 1, 1),
	},
	UIListLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
}

function Interface.New(ClassName: string, Properties: { [any]: any }?)
	local Object = Instance.new(ClassName)
	local defaults = DefaultProperties[ClassName]
	if defaults then
		for Key, Value in pairs(defaults) do
			if Properties == nil or Properties[Key] == nil then
				(Object :: any)[Key] = Value
			end
		end
	end

	local targetParent = nil
	if Properties then
		for Key, Value in pairs(Properties) do
			if Key == "Parent" then
				targetParent = Value
			elseif type(Value) == "table" then
				local child = Interface.New(Key, Value)
				child.Parent = Object
			elseif type(Key) ~= "string" and typeof(Value) == "Instance" then
				local child = Value:Clone()
				child.Parent = Object
			else
				(Object :: any)[Key] = Value
			end
		end
	end

	if targetParent ~= nil then
		Object.Parent = targetParent
	end
	return Object
end

local function CreateIcon(Icon: string, Button: boolean, Properties: { [string]: any }?)
	local ClassName = Icons.GetClassName(Icon, Button)
	local Resolved = { Name = "Icon", BackgroundTransparency = 1 }
	for Key, Value in pairs(Icons.ResolveProperties(ClassName, Properties or {})) do
		Resolved[Key] = Value
	end
	local Object = Interface.New(ClassName, Resolved)
	Icons.SetIcon(Object, Icon)
	return Object
end

function Interface.NewIcon(Icon: string, Properties: { [string]: any }?)
	return CreateIcon(Icon, false, Properties)
end

function Interface.NewIconButton(Icon: string, Properties: { [string]: any }?)
	return CreateIcon(Icon, true, Properties)
end

local CarriedIconProperties = {
	"Name",
	"AnchorPoint",
	"Position",
	"Size",
	"SizeConstraint",
	"AutomaticSize",
	"LayoutOrder",
	"ZIndex",
	"Rotation",
	"Visible",
	"Active",
	"BackgroundColor3",
	"BackgroundTransparency",
}

function Interface.SetIcon(Object: Instance, Icon: string)
	if Icons.CanDisplay(Object, Icon) then
		Icons.SetIcon(Object, Icon)
		return Object
	end

	local Properties = {
		IconColor3 = Icons.GetProperty(Object, "IconColor3"),
		IconTransparency = Icons.GetProperty(Object, "IconTransparency"),
	}
	for _, Prop in ipairs(CarriedIconProperties) do
		Properties[Prop] = (Object :: any)[Prop]
	end

	local Replacement = CreateIcon(Icon, Object:IsA("GuiButton"), Properties)
	for _, Child in ipairs(Object:GetChildren()) do
		Child.Parent = Replacement
	end
	Replacement.Parent = Object.Parent
	Object:Destroy()
	return Replacement
end

function Interface.ProtectGui(gui: Instance)
	if protectGui and gui then
		pcall(protectGui, gui)
	end
end

function Interface.GetScreenParent(): Instance
	return LocalPlayer:WaitForChild("PlayerGui")
end

return Interface
