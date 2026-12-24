local Runtime = require(script.Parent.Parent.Core.Runtime)
local Radius = Runtime.Radius
local Interface = require(script.Parent.Parent.Core.Interface)
local Input = require(script.Parent.Parent.Core.Input)
local InputUtils = Input.InputUtils

return function(Section, context)
	local GetElementSpacing = context.GetElementSpacing
	local TrackSpacingLayout = context.TrackSpacingLayout

	function Section:AddHStack(Options: { Padding: number?, EqualWidth: boolean?, EqualHeight: boolean? }?)
		Options = Options or {}
		local useGlobal = Options.Padding == nil
		local pad = if useGlobal and GetElementSpacing then GetElementSpacing() else (Options.Padding or 6)
		local equalWidth = Options.EqualWidth ~= false
		local equalHeight = Options.EqualHeight ~= false

		local ListLayout = Interface.New("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Left,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, pad),
		})
		local Stack = Interface.New("Frame", {
			Name = "HStack",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = self.Parent,
		})
		ListLayout.Parent = Stack

		local function getEffectiveScale(): number
			local current: Instance? = Stack
			local total = 1
			while current do
				local uiScale = current:FindFirstChildOfClass("UIScale")
				if uiScale and uiScale.Scale > 0 then
					total *= uiScale.Scale
				end
				current = current.Parent
			end
			return math.max(0.1, total)
		end

		local function measureNaturalHeight(child: GuiObject, scale: number): number
			local fixedAttr = tonumber(child:GetAttribute("_FixedHeight"))
			if child.AutomaticSize == Enum.AutomaticSize.None then
				return fixedAttr or child.Size.Y.Offset
			end
			local padding = child:FindFirstChildOfClass("UIPadding")
			local padY = if padding then (padding.PaddingTop.Offset + padding.PaddingBottom.Offset) else 0
			local innerList = child:FindFirstChildOfClass("UIListLayout")
			if innerList and innerList.FillDirection == Enum.FillDirection.Vertical then
				local contentH = innerList.AbsoluteContentSize.Y / scale
				if contentH > 0 then
					return math.ceil(contentH + padY)
				end
			end
			local leftGroup = child:FindFirstChild("LeftGroup")
			if leftGroup and leftGroup:IsA("GuiObject") and leftGroup.Visible then
				local leftHeight = leftGroup.AbsoluteSize.Y / scale
				if leftHeight > 0 then
					return math.ceil(leftHeight + padY)
				end
			end
			return math.ceil(child.AbsoluteSize.Y / scale)
		end

		local syncingHeight = false
		local function SyncHeights()
			if not equalHeight or syncingHeight then
				return
			end
			syncingHeight = true
			local scale = getEffectiveScale()
			local items = {}
			local maxHeight = 0
			for _, child in ipairs(Stack:GetChildren()) do
				if child:IsA("GuiObject") and child.Visible then
					table.insert(items, child)
					local childHeight = measureNaturalHeight(child, scale)
					if childHeight > maxHeight then
						maxHeight = childHeight
					end
				end
			end
			if #items > 1 and maxHeight > 0 then
				for _, child in ipairs(items) do
					if child.Size.Y.Offset ~= maxHeight then
						child.Size = UDim2.new(child.Size.X.Scale, child.Size.X.Offset, 0, maxHeight)
					end
				end
			elseif #items == 1 then
				local child = items[1]
				local targetY = if child.AutomaticSize == Enum.AutomaticSize.None
					then (tonumber(child:GetAttribute("_FixedHeight")) or 40)
					else 0
				if child.Size.Y.Offset ~= targetY then
					child.Size = UDim2.new(child.Size.X.Scale, child.Size.X.Offset, 0, targetY)
				end
			end
			syncingHeight = false
		end

		local heightQueued = false
		local function ScheduleSyncHeights()
			if not equalHeight or heightQueued then
				return
			end
			heightQueued = true
			task.defer(function()
				if InputUtils.IsResizing() then
					task.delay(0.12, function()
						heightQueued = false
						ScheduleSyncHeights()
					end)
					return
				end
				heightQueued = false
				SyncHeights()
			end)
		end

		local function Reflow()
			if equalWidth then
				local curPad = ListLayout.Padding.Offset
				local items = {}
				for _, child in ipairs(Stack:GetChildren()) do
					if child:IsA("GuiObject") and child.Visible then
						table.insert(items, child)
					end
				end
				local count = #items
				if count > 0 then
					local totalGap = curPad * (count - 1)
					local perGap = totalGap / count
					for _, child in ipairs(items) do
						child.Size =
							UDim2.new(1 / count, -math.ceil(perGap), child.Size.Y.Scale, child.Size.Y.Offset)
					end
				end
			end
			ScheduleSyncHeights()
		end

		if useGlobal and TrackSpacingLayout then
			TrackSpacingLayout(ListLayout, Reflow)
		end
		Stack.ChildAdded:Connect(function(child)
			if equalHeight and child:IsA("GuiObject") then
				child:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleSyncHeights)
				child:GetPropertyChangedSignal("Visible"):Connect(Reflow)
				local innerLayout = child:FindFirstChildOfClass("UIListLayout")
				if innerLayout then
					innerLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(ScheduleSyncHeights)
				end
			end
			task.defer(Reflow)
		end)
		Stack.ChildRemoved:Connect(function()
			task.defer(Reflow)
		end)
		Stack:GetPropertyChangedSignal("AbsoluteSize"):Connect(ScheduleSyncHeights)

		return Section.new(Stack, self.Prefix, self.Meta)
	end
	Section.AddGroup = Section.AddHStack
	Section.Group = Section.AddHStack

	function Section:AddVStack(Options: { Padding: number?, Box: boolean? }?)
		Options = Options or {}
		local isBoxed = Options.Box == true
		local useGlobal = Options.Padding == nil
		local pad = if useGlobal and GetElementSpacing then GetElementSpacing() else (Options.Padding or 6)
		local ListLayout = Interface.New("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			Padding = UDim.new(0, pad),
		})
		local Stack = Interface.New("Frame", {
			Name = "VStack",
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = if isBoxed then 0.965 else 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = self.Parent,
		})
		ListLayout.Parent = Stack
		if useGlobal and TrackSpacingLayout then
			TrackSpacingLayout(ListLayout)
		end
		if isBoxed then
			Interface.New("UICorner", { CornerRadius = Radius.Control, Parent = Stack })
			Interface.New("UIStroke", {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.91,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = Stack,
			})
			Interface.New("UIPadding", {
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 8),
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 8),
				Parent = Stack,
			})
		end
		return Section.new(Stack, self.Prefix, self.Meta)
	end
end
