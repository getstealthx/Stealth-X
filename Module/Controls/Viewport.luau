local Runtime = require(script.Parent.Parent.Core.Runtime)
local Services = Runtime.Services
local Radius = Runtime.Radius
local watchVisibility = Runtime.watchVisibility
local Interface = require(script.Parent.Parent.Core.Interface)

return function(Section, context)
	local Language = context.Language
	local AttachElementHelpers = context.AttachElementHelpers
	local SemiBoldInter = context.SemiBoldInter
	local MediumInter = context.MediumInter

	function Section:AddViewport(Options: {
		Title: string?,
		Desc: string?,
		Height: number?,
		Model: Instance?,
		CameraOffset: Vector3?,
		AutoRotate: boolean?,
		FOV: number?,
	}?)
		Options = Options or {}
		local Card = Interface.New("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.955,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			UICorner = { CornerRadius = Radius.Control },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.91,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			UIPadding = {
				PaddingLeft = UDim.new(0, 9),
				PaddingRight = UDim.new(0, 9),
				PaddingTop = UDim.new(0, 9),
				PaddingBottom = UDim.new(0, 9),
			},
			UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 6) },
			Parent = self.Parent,
		})

		if (Options.Title and Options.Title ~= "") or (Options.Desc and Options.Desc ~= "") then
			local Header = Interface.New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				LayoutOrder = 1,
				UIListLayout = { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 2) },
				Parent = Card,
			})
			if Options.Title and Options.Title ~= "" then
				Language.New("TextLabel", {
					Text = Options.Title,
					TextSize = 14,
					FontFace = SemiBoldInter,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Parent = Header,
				})
			end
			if Options.Desc and Options.Desc ~= "" then
				Language.New("TextLabel", {
					Text = Options.Desc,
					TextSize = 12,
					FontFace = MediumInter,
					TextTransparency = 0.45,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Parent = Header,
				})
			end
		end

		local viewport = Interface.New("ViewportFrame", {
			BackgroundColor3 = Color3.fromRGB(8, 8, 8),
			BackgroundTransparency = 0.35,
			Size = UDim2.new(1, 0, 0, Options.Height or 150),
			Ambient = Color3.fromRGB(180, 180, 180),
			LightColor = Color3.fromRGB(255, 255, 255),
			LightDirection = Vector3.new(-1, -1, -1),
			LayoutOrder = 2,
			UICorner = { CornerRadius = UDim.new(0, 8) },
			UIStroke = {
				Color = Color3.new(1, 1, 1),
				Transparency = 0.9,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			},
			Parent = Card,
		})

		local World = Instance.new("WorldModel")
		World.Parent = viewport
		local camera = Instance.new("Camera")
		camera.FieldOfView = Options.FOV or 50
		camera.Parent = viewport
		viewport.CurrentCamera = camera

		local CurrentClone: Instance? = nil
		local AutoRotate = Options.AutoRotate ~= false
		local Angle = 0
		local pivot = CFrame.new()
		local cameraDistance = 6

		local function FitCamera(target: Instance)
			local ok, modelTransform, size = pcall(function()
				if target:IsA("Model") then
					return target:GetBoundingBox()
				elseif target:IsA("BasePart") then
					return target.CFrame, target.Size
				end
				return CFrame.new(), Vector3.new(4, 4, 4)
			end)
			if ok and modelTransform and size then
				pivot = CFrame.new(modelTransform.Position)
				local maxExtent = math.max(size.X, size.Y, size.Z, 1)
				cameraDistance = maxExtent * 1.65
			else
				pivot = CFrame.new()
				cameraDistance = 6
			end
			local offset = Options.CameraOffset or Vector3.new(0, cameraDistance * 0.25, cameraDistance)
			camera.CFrame = CFrame.lookAt(pivot.Position + offset, pivot.Position)
		end

		local viewportControl = { Instance = Card, Viewport = viewport, Camera = camera, WorldModel = World }

		local visible = false
		local rotationConnection: RBXScriptConnection? = nil
		local function SyncRotateLoop()
			local shouldRun = AutoRotate and CurrentClone ~= nil and visible
			if shouldRun and not rotationConnection then
				rotationConnection = Services.RunService.RenderStepped:Connect(function(dt)
					if not AutoRotate or not CurrentClone or not visible then
						if rotationConnection then
							rotationConnection:Disconnect()
							rotationConnection = nil
						end
						return
					end
					Angle += dt * 0.7
					local distance = if Options.CameraOffset
						then Options.CameraOffset.Magnitude
						else cameraDistance
					local height = if Options.CameraOffset
						then Options.CameraOffset.Y
						else cameraDistance * 0.25
					local cameraPosition = pivot.Position
						+ Vector3.new(math.sin(Angle) * distance, height, math.cos(Angle) * distance)
					camera.CFrame = CFrame.lookAt(cameraPosition, pivot.Position)
				end)
			elseif not shouldRun and rotationConnection then
				rotationConnection:Disconnect()
				rotationConnection = nil
			end
		end

		function viewportControl:Clear()
			if CurrentClone then
				CurrentClone:Destroy()
				CurrentClone = nil
			end
			SyncRotateLoop()
		end

		function viewportControl:SetModel(source: Instance?)
			self:Clear()
			if not source then
				return
			end
			local wasArchivable = source.Archivable
			source.Archivable = true
			local ok, clone = pcall(source.Clone, source)
			source.Archivable = wasArchivable
			if ok and clone then
				for _, descendant in ipairs(clone:GetDescendants()) do
					if descendant:IsA("Script") or descendant:IsA("LocalScript") then
						descendant:Destroy()
					end
				end
				clone.Parent = World
				CurrentClone = clone
				FitCamera(clone)
				SyncRotateLoop()
			end
		end

		function viewportControl:SetAutoRotate(state: boolean)
			AutoRotate = state
			SyncRotateLoop()
		end

		watchVisibility(viewport, function(state)
			visible = state
			SyncRotateLoop()
		end)

		AttachElementHelpers(viewportControl, Card, Options)
		if Options.Model then
			viewportControl:SetModel(Options.Model)
		end
		if Options.Title then
			self:_IndexSearch(Options.Title, Card)
		end
		return viewportControl
	end
end
