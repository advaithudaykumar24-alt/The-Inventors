--!strict
-- Yen counter, current goal and pop-up messages. Display only.
-- Everything stays clear of the chat, mobile thumbstick and jump button.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local Hud = {}

local function createLabel(parent: Instance, name: string, size: UDim2, position: UDim2, anchor: Vector2): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.AnchorPoint = anchor
	label.BackgroundColor3 = Color3.fromRGB(25, 25, 40)
	label.BackgroundTransparency = 0.2
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = label

	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.Parent = label

	label.Parent = parent
	return label
end

function Hud.start(notify: RemoteEvent)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false

	-- On the right, because Roblox's chat covers the top left. This is below the
	-- leaderboard and above the phone jump button.
	local yen = createLabel(gui, "Yen", UDim2.fromOffset(110, 40), UDim2.new(1, -12, 0.45, -4), Vector2.new(1, 1))
	yen.TextColor3 = Color3.fromRGB(255, 220, 90)

	local top = Vector2.new(0.5, 0)
	local goal = createLabel(gui, "Goal", UDim2.new(0.45, 0, 0, 40), UDim2.new(0.5, 0, 0, 8), top)
	local message = createLabel(gui, "Message", UDim2.new(0.6, 0, 0, 44), UDim2.new(0.5, 0, 0, 58), top)
	message.Visible = false

	local yenScale = Instance.new("UIScale")
	yenScale.Parent = yen

	gui.Parent = player:WaitForChild("PlayerGui")

	local function updateYen()
		-- Empty until the save has loaded.
		yen.Text = `¥{player:GetAttribute("Yen") or "..."}`
	end
	local function updateGoal()
		if player:GetAttribute("Carrying") then
			local endsAt = player:GetAttribute("RunEndsAt")
			if type(endsAt) == "number" then
				local left = math.max(math.ceil(endsAt - Workspace:GetServerTimeNow()), 0)
				goal.Text = `Get to the SAFE ZONE!  {left}s`
				goal.TextColor3 = if left <= 10 then Color3.fromRGB(255, 120, 100) else Color3.new(1, 1, 1)
				return
			end
			goal.Text = "Carry it to the green SAFE ZONE!"
		elseif player:GetAttribute("CanPlace") then
			goal.Text = "Open your House to place a fighter!"
		else
			goal.Text = "Pick up the fighter"
		end
		goal.TextColor3 = Color3.new(1, 1, 1)
	end
	player:GetAttributeChangedSignal("Yen"):Connect(updateYen)
	player:GetAttributeChangedSignal("Carrying"):Connect(updateGoal)
	player:GetAttributeChangedSignal("CanPlace"):Connect(updateGoal)
	player:GetAttributeChangedSignal("RunEndsAt"):Connect(updateGoal)
	task.spawn(function()
		while true do
			task.wait(0.2)
			if player:GetAttribute("RunEndsAt") then
				updateGoal()
			end
		end
	end)
	updateYen()
	updateGoal()

	local latest = 0
	notify.OnClientEvent:Connect(function(kind: string, text: string)
		latest += 1
		local mine = latest
		local success = kind == "Success"

		message.Text = text
		message.BackgroundColor3 = if success then Color3.fromRGB(30, 130, 70) else Color3.fromRGB(165, 45, 45)
		message.Visible = true

		if success then
			yenScale.Scale = 1.3
			TweenService:Create(yenScale, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end

		task.delay(2.5, function()
			if latest == mine then
				message.Visible = false
			end
		end)
	end)
end

return Hud
