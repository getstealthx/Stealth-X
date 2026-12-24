local Runtime = require(script.Parent.Runtime)
local Services = Runtime.Services
local TrackConnection = Runtime.TrackConnection
local Interface = require(script.Parent.Interface)

local InputUtils = {}
-- AbsolutePosition/InputObject.Position use CoreUISafeInsets coordinates.
-- Convert to the actual GUI parent's local coordinate space for pop-out UI.
function InputUtils.GetLocalOrigin(Parent: Instance): Vector2
	if Parent:IsA("ScreenGui") then
		local ok, area = pcall(function()
			return Services.GuiService:GetInsetArea(Parent.ScreenInsets)
		end)
		if ok and typeof(area) == "Rect" then
			return area.Min
		end
	end
	return if Parent:IsA("GuiBase2d") then Parent.AbsolutePosition else Vector2.zero
end

function InputUtils.IsMouseOverFrame(Frame: GuiObject, Position: Vector3): boolean
	local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize
	return Position.X >= AbsPos.X
		and Position.X <= AbsPos.X + AbsSize.X
		and Position.Y >= AbsPos.Y
		and Position.Y <= AbsPos.Y + AbsSize.Y
end

function InputUtils.IsClickInput(InputObject: InputObject): boolean
	return InputObject.UserInputState == Enum.UserInputState.Begin
		and (
			InputObject.UserInputType == Enum.UserInputType.MouseButton1
			or InputObject.UserInputType == Enum.UserInputType.Touch
		)
end

function InputUtils.IsMoveInput(InputObject: InputObject): boolean
	return InputObject.UserInputState == Enum.UserInputState.Change
		and (
			InputObject.UserInputType == Enum.UserInputType.MouseMovement
			or InputObject.UserInputType == Enum.UserInputType.Touch
		)
end

InputUtils.LastResize = 0
function InputUtils.IsResizing(): boolean
	return os.clock() - InputUtils.LastResize < 0.12
end

local function CreateDragController(connectionBucket: { RBXScriptConnection })
	local Drag = {
		Dragging = false,
		Frame = nil,
		FramePosition = nil,
		FrameSize = nil,
		StartPosition = nil,
		ActiveInput = nil,
		ChangedConnection = nil,
		EndedConnection = nil,
		Callback = nil,
		GetDPIScale = nil,
		Gesture = nil,
	}

	local function DefaultCallback(_, Input: InputObject)
		local scale = Drag.GetDPIScale and Drag.GetDPIScale() or 1
		local Delta = (Input.Position - Drag.StartPosition) / scale
		local FramePos: UDim2 = Drag.FramePosition
		Drag.Frame.Position = UDim2.new(
			FramePos.X.Scale,
			math.floor(FramePos.X.Offset + Delta.X + 0.5),
			FramePos.Y.Scale,
			math.floor(FramePos.Y.Offset + Delta.Y + 0.5)
		)
	end

	local pendingInput: InputObject? = nil
	local moveConn: RBXScriptConnection? = nil
	local stepConn: RBXScriptConnection? = nil

	local function StopActiveDrag()
		Drag.Dragging = false
		Drag.Frame = nil
		Drag.ActiveInput = nil
		Drag.Callback = nil
		Drag.GetDPIScale = nil
		pendingInput = nil
		if moveConn then
			pcall(moveConn.Disconnect, moveConn)
			moveConn = nil
		end
		if stepConn then
			pcall(stepConn.Disconnect, stepConn)
			stepConn = nil
		end
		if Drag.ChangedConnection and Drag.ChangedConnection.Connected then
			pcall(Drag.ChangedConnection.Disconnect, Drag.ChangedConnection)
			Drag.ChangedConnection = nil
		end
		if Drag.EndedConnection and Drag.EndedConnection.Connected then
			pcall(Drag.EndedConnection.Disconnect, Drag.EndedConnection)
			Drag.EndedConnection = nil
		end
	end

	function Drag.Setup(Frame: GuiObject, DragFrame: GuiObject, Callback, Options)
		Callback = Callback or DefaultCallback
		Options = Options or {}
		local Gesture = { Moved = false }

		TrackConnection(
			DragFrame.InputBegan:Connect(function(Input: InputObject)
				if not InputUtils.IsClickInput(Input) then
					return
				end

				StopActiveDrag()
				Drag.Dragging = true
				Gesture.Moved = false
				Drag.Gesture = Gesture
				Drag.Frame = Frame
				Drag.FramePosition = Frame.Position
				Drag.StartPosition = Input.Position
				Drag.ActiveInput = Input
				Drag.FrameSize = Frame.Size
				Drag.Callback = Callback
				Drag.GetDPIScale = Options.GetDPIScale

				moveConn = TrackConnection(
					Services.UserInputService.InputChanged:Connect(function(MoveInput: InputObject)
						if not (Drag.Dragging and Drag.Callback and InputUtils.IsMoveInput(MoveInput)) then
							return
						end
						local active = Drag.ActiveInput
						if
							active
							and active.UserInputType == Enum.UserInputType.Touch
							and MoveInput ~= active
						then
							return
						end
						if (MoveInput.Position - Drag.StartPosition).Magnitude > 6 then
							Drag.Gesture.Moved = true
						end
						pendingInput = MoveInput
					end),
					connectionBucket
				)

				stepConn = TrackConnection(
					Services.RunService.RenderStepped:Connect(function()
						local inputEvent = pendingInput
						if not inputEvent then
							return
						end
						pendingInput = nil
						if Drag.Dragging and Drag.Callback then
							Drag.Callback(Drag, inputEvent)
						end
					end),
					connectionBucket
				)

				Drag.ChangedConnection = TrackConnection(
					Input.Changed:Connect(function()
						if
							Input.UserInputState ~= Enum.UserInputState.End
							and Input.UserInputState ~= Enum.UserInputState.Cancel
						then
							return
						end
						StopActiveDrag()
					end),
					connectionBucket
				)

				Drag.EndedConnection = TrackConnection(
					Services.UserInputService.InputEnded:Connect(function(EndInput: InputObject)
						if not Drag.Dragging then
							return
						end
						if
							EndInput == Input
							or (
								Input.UserInputType == Enum.UserInputType.MouseButton1
								and EndInput.UserInputType == Enum.UserInputType.MouseButton1
							)
						then
							StopActiveDrag()
						end
					end),
					connectionBucket
				)
			end),
			connectionBucket
		)

		return Gesture
	end

	return Drag
end

local function AttachResize(
	DragController,
	Options: {
		MainFrame: GuiObject,
		MinimumSize: Vector2 | UDim2?,
		MaximumSize: UDim2?,
		HandleSize: number?,
		CornerHandleSize: number?,
		Mirrored: boolean?,
		LockedPosition: boolean | UDim2?,
		GetDPIScale: (() -> number)?,
	}
)
	local MainFrame = Options.MainFrame
	local HandleSize = Options.HandleSize or 6
	local CornerHandleSize = Options.CornerHandleSize or 20
	local Mirrored = Options.Mirrored or false
	local LockedPosition = Options.LockedPosition
	local GetDPIScale = Options.GetDPIScale or function()
		return 1
	end
	local ScreenGui = MainFrame:FindFirstAncestorOfClass("ScreenGui")
	local Parent = MainFrame.Parent :: GuiObject

	local MinimumSize = if typeof(Options.MinimumSize) == "Vector2"
		then UDim2.fromOffset(Options.MinimumSize.X, Options.MinimumSize.Y)
		elseif typeof(Options.MinimumSize) == "UDim2" then Options.MinimumSize
		else UDim2.fromOffset(200, 150)
	local MaximumSize = Options.MaximumSize

	local function Calculate(initPos: UDim2, initSize: UDim2, delta: Vector2, rx: string?, ry: string?)
		if Mirrored then
			local parentSize = Parent.AbsoluteSize
			local ox, oy = initSize.X.Offset, initSize.Y.Offset
			if rx then
				local dx = if rx == "Right" then 2 * delta.X elseif rx == "Left" then -2 * delta.X else 0
				local minW = MinimumSize.X.Scale * parentSize.X + MinimumSize.X.Offset
				local maxW = if MaximumSize
					then (MaximumSize.X.Scale * parentSize.X + MaximumSize.X.Offset)
					else math.huge
				local scaledWidth = initSize.X.Scale * parentSize.X
				local rawX = math.clamp(initSize.X.Offset + dx, minW - scaledWidth, maxW - scaledWidth)
				ox = math.floor(rawX / 2 + 0.5) * 2
			end
			if ry then
				local dy = if ry == "Bottom" then 2 * delta.Y elseif ry == "Top" then -2 * delta.Y else 0
				local minH = MinimumSize.Y.Scale * parentSize.Y + MinimumSize.Y.Offset
				local maxHeight = if MaximumSize
					then (MaximumSize.Y.Scale * parentSize.Y + MaximumSize.Y.Offset)
					else math.huge
				local scaledHeight = initSize.Y.Scale * parentSize.Y
				local rawY = math.clamp(initSize.Y.Offset + dy, minH - scaledHeight, maxHeight - scaledHeight)
				oy = math.floor(rawY / 2 + 0.5) * 2
			end
			local finalPos = if typeof(LockedPosition) == "UDim2" then LockedPosition else initPos
			return UDim2.new(initSize.X.Scale, ox, initSize.Y.Scale, oy), finalPos
		else
			local screenSize = ScreenGui.AbsoluteSize
			local posOx, posOy = initPos.X.Offset, initPos.Y.Offset
			local initW = initSize.X.Scale * Parent.AbsoluteSize.X + initSize.X.Offset
			local initH = initSize.Y.Scale * Parent.AbsoluteSize.Y + initSize.Y.Offset
			local newW, newH = initW, initH

			local minW = MinimumSize.X.Scale * screenSize.X + MinimumSize.X.Offset
			local minH = MinimumSize.Y.Scale * screenSize.Y + MinimumSize.Y.Offset
			local maxW = if MaximumSize
				then (MaximumSize.X.Scale * screenSize.X + MaximumSize.X.Offset)
				else math.huge
			local maxHeight = if MaximumSize
				then (MaximumSize.Y.Scale * screenSize.Y + MaximumSize.Y.Offset)
				else math.huge

			local cx = screenSize.X * initPos.X.Scale + initPos.X.Offset
			local cy = screenSize.Y * initPos.Y.Scale + initPos.Y.Offset
			local leftEdge, rightEdge = cx - initSize.X.Offset / 2, cx + initSize.X.Offset / 2
			local topEdge, bottomEdge = cy - initSize.Y.Offset / 2, cy + initSize.Y.Offset / 2

			if rx == "Left" then
				local nextLeft = leftEdge + delta.X
				newW = math.clamp(rightEdge - nextLeft, minW, maxW)
				nextLeft = rightEdge - newW
				if not LockedPosition then
					posOx = (nextLeft + newW / 2) - screenSize.X * initPos.X.Scale
				end
			elseif rx == "Right" then
				local nextRight = rightEdge + delta.X
				newW = math.clamp(nextRight - leftEdge, minW, maxW)
				if not LockedPosition then
					posOx = (leftEdge + newW / 2) - screenSize.X * initPos.X.Scale
				end
			end

			if ry == "Top" then
				local nextTop = topEdge + delta.Y
				newH = math.clamp(bottomEdge - nextTop, minH, maxHeight)
				nextTop = bottomEdge - newH
				if not LockedPosition then
					posOy = (nextTop + newH / 2) - screenSize.Y * initPos.Y.Scale
				end
			elseif ry == "Bottom" then
				local nextBottom = bottomEdge + delta.Y
				newH = math.clamp(nextBottom - topEdge, minH, maxHeight)
				if not LockedPosition then
					posOy = (topEdge + newH / 2) - screenSize.Y * initPos.Y.Scale
				end
			end

			local finalSize = UDim2.new(
				initSize.X.Scale,
				math.floor(newW - (initSize.X.Scale * Parent.AbsoluteSize.X) + 0.5),
				initSize.Y.Scale,
				math.floor(newH - (initSize.Y.Scale * Parent.AbsoluteSize.Y) + 0.5)
			)
			local finalPos = if typeof(LockedPosition) == "UDim2"
				then LockedPosition
				elseif not LockedPosition then UDim2.new(
					initPos.X.Scale,
					math.floor(posOx + 0.5),
					initPos.Y.Scale,
					math.floor(posOy + 0.5)
				)
				else initPos
			return finalSize, finalPos
		end
	end

	local function makeHandler(rx: string?, ry: string?)
		return function(info, input: InputObject)
			InputUtils.LastResize = os.clock()
			local delta = (input.Position - info.StartPosition) / GetDPIScale()
			local newSize, newPos = Calculate(info.FramePosition, info.FrameSize, delta, rx, ry)
			if MainFrame.Size ~= newSize then
				MainFrame.Size = newSize
			end
			if MainFrame.Position ~= newPos then
				MainFrame.Position = newPos
			end
		end
	end

	local handles = {
		{
			UDim2.new(0, HandleSize, 1, -CornerHandleSize * 2),
			Vector2.new(0, 0.5),
			UDim2.fromScale(0, 0.5),
			9e6,
			"Left",
			nil,
		},
		{
			UDim2.new(0, HandleSize, 1, -CornerHandleSize * 2),
			Vector2.new(1, 0.5),
			UDim2.fromScale(1, 0.5),
			9e6,
			"Right",
			nil,
		},
		{
			UDim2.new(1, -CornerHandleSize * 2, 0, HandleSize),
			Vector2.new(0.5, 0),
			UDim2.fromScale(0.5, 0),
			9e6,
			nil,
			"Top",
		},
		{
			UDim2.new(1, -CornerHandleSize * 2, 0, HandleSize),
			Vector2.new(0.5, 1),
			UDim2.fromScale(0.5, 1),
			9e6,
			nil,
			"Bottom",
		},
		{
			UDim2.fromOffset(CornerHandleSize, CornerHandleSize),
			Vector2.new(0, 0),
			UDim2.fromScale(0, 0),
			9e6 + 1,
			"Left",
			"Top",
		},
		{
			UDim2.fromOffset(CornerHandleSize, CornerHandleSize),
			Vector2.new(1, 0),
			UDim2.fromScale(1, 0),
			9e6 + 1,
			"Right",
			"Top",
		},
		{
			UDim2.fromOffset(CornerHandleSize, CornerHandleSize),
			Vector2.new(0, 1),
			UDim2.fromScale(0, 1),
			9e6 + 1,
			"Left",
			"Bottom",
		},
		{
			UDim2.fromOffset(CornerHandleSize, CornerHandleSize),
			Vector2.new(1, 1),
			UDim2.fromScale(1, 1),
			9e6 + 1,
			"Right",
			"Bottom",
		},
	}

	local createdHandles: { [string]: GuiObject } = {}
	for _, h in ipairs(handles) do
		local frame = Interface.New("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Active = true,
			Size = h[1],
			AnchorPoint = h[2],
			Position = h[3],
			BackgroundTransparency = 1,
			ZIndex = h[4],
			Parent = MainFrame,
		})
		DragController.Setup(MainFrame, frame, makeHandler(h[5], h[6]), { GetDPIScale = GetDPIScale })
		local key = (h[5] or "") .. (h[6] or "")
		createdHandles[key] = frame
	end
	return createdHandles
end

return {
	InputUtils = InputUtils,
	CreateDragController = CreateDragController,
	AttachResize = AttachResize,
}
