local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local DefaultTweenInfo = Runtime.DefaultTweenInfo
local Assets = require(script.Parent.Parent.Core.Assets)
local Icons = Assets.Icons
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local AttachElementHelpers = context.AttachElementHelpers
	local CreateElementCard = context.CreateElementCard

	function Section:AddButton(
		TextOrOptions: string | {
			Title: string?,
			Text: string?,
			Desc: string?,
			Icon: (string | number)?,
			Callback: (() -> ())?,
		},
		Callback: (() -> ())?,
		TextSize: number?
	)
		local buttonTitle, buttonDescription, buttonIcon, onClick
		if type(TextOrOptions) == "table" then
			buttonTitle = TextOrOptions.Title or TextOrOptions.Text or "Button"
			buttonDescription = TextOrOptions.Desc
			buttonIcon = TextOrOptions.Icon
			onClick = TextOrOptions.Callback or Callback
		else
			buttonTitle = TextOrOptions
			onClick = Callback
		end

		local Button, TitleLabel = CreateElementCard(self.Parent, {
			Title = buttonTitle,
			Desc = buttonDescription,
			Icon = buttonIcon,
			Clickable = true,
			RightReserve = 24,
		})
		if TextSize and TitleLabel then
			TitleLabel.TextSize = TextSize
		end

		local ActionIcon = Interface.NewIcon("mouse-pointer-click", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(15, 15),
			IconTransparency = 0.45,
			Parent = Button,
		})

		Button.MouseEnter:Connect(function()
			Services.TweenService
				:Create(
					ActionIcon,
					DefaultTweenInfo,
					Icons.ResolveProperties(ActionIcon.ClassName, { IconTransparency = 0.1 })
				)
				:Play()
		end)
		Button.MouseLeave:Connect(function()
			Services.TweenService
				:Create(
					ActionIcon,
					DefaultTweenInfo,
					Icons.ResolveProperties(ActionIcon.ClassName, { IconTransparency = 0.45 })
				)
				:Play()
		end)
		local ButtonAPI: any = { Instance = Button, Frame = Button, Loading = false }
		local savedTitle = buttonTitle
		local rotationConnection: RBXScriptConnection? = nil
		function ButtonAPI:SetLoading(isLoading: boolean, loadingText: string?)
			ButtonAPI.Loading = isLoading == true
			if rotationConnection then
				rotationConnection:Disconnect()
				rotationConnection = nil
			end
			if ButtonAPI.Loading then
				if TitleLabel then
					TitleLabel.Text = loadingText or "Loading…"
				end
				ActionIcon = Interface.SetIcon(ActionIcon, "loader")
				ActionIcon.Rotation = 0
				rotationConnection = Services.RunService.RenderStepped:Connect(function(dt)
					if ActionIcon and ActionIcon.Parent then
						ActionIcon.Rotation = (ActionIcon.Rotation + dt * 360) % 360
					elseif rotationConnection then
						rotationConnection:Disconnect()
						rotationConnection = nil
					end
				end)
			else
				if TitleLabel then
					TitleLabel.Text = savedTitle
				end
				ActionIcon = Interface.SetIcon(ActionIcon, "mouse-pointer-click")
				ActionIcon.Rotation = 0
			end
			return self
		end
		function ButtonAPI:SetTitle(newTitle: string)
			savedTitle = tostring(newTitle or "")
			if not ButtonAPI.Loading and TitleLabel then
				TitleLabel.Text = savedTitle
			end
			return self
		end
		Button.AncestryChanged:Connect(function(_, parent)
			if not parent and rotationConnection then
				rotationConnection:Disconnect()
				rotationConnection = nil
			end
		end)
		AttachElementHelpers(ButtonAPI, Button, if type(TextOrOptions) == "table" then TextOrOptions else nil)
		Button.MouseButton1Click:Connect(function()
			if ButtonAPI.Locked or ButtonAPI.Loading then
				return
			end
			if onClick then
				onClick()
			end
		end)
		setmetatable(ButtonAPI, {
			__index = function(_, key)
				local val = (Button :: any)[key]
				if type(val) == "function" then
					return function(_, ...)
						return val(Button, ...)
					end
				end
				return val
			end,
			__newindex = function(t, key, value)
				if rawget(t, key) ~= nil or key == "Locked" then
					rawset(t, key, value)
				else
					(Button :: any)[key] = value
				end
			end,
		})
		self:_IndexSearch(buttonTitle, Button)
		return ButtonAPI
	end
	Section.CreateButton = Section.AddButton
end
