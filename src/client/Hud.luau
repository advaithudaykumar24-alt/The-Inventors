--!strict
-- Yen counter, current goal and pop-up messages. Display only.
-- Everything stays clear of the chat, mobile thumbstick and jump button.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))

local Colors = UiStyle.Colors
local player = Players.LocalPlayer

local Hud = {}

local function createLabel(parent: Instance, name: string, size: UDim2, position: UDim2, anchor: Vector2, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.AnchorPoint = anchor
	label.TextScaled = true
	UiStyle.box(label, color)
	UiStyle.text(label)

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.Parent = label

	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 26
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
	local yen = createLabel(gui, "Yen", UDim2.fromOffset(110, 40), UDim2.new(1, -12, 0.45, -22), Vector2.new(1, 1), Colors.Dark)
	yen.TextColor3 = Colors.Yellow

	local top = Vector2.new(0.5, 0)
	local goal = createLabel(gui, "Goal", UDim2.new(0.45, 0, 0, 40), UDim2.new(0.5, 0, 0, 8), top, Colors.Purple)
	-- Messages go above the house panel, or it would hide what was bought or won.
	local messageGui = Instance.new("ScreenGui")
	messageGui.Name = "HudMessages"
	messageGui.ResetOnSpawn = false
	messageGui.DisplayOrder = 10
	local message = createLabel(messageGui, "Message", UDim2.new(0.6, 0, 0, 44), UDim2.new(0.5, 0, 0, 60), top, Colors.Green)
	message.Visible = false

	gui.Parent = player:WaitForChild("PlayerGui")
	messageGui.Parent = gui.Parent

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
				goal.TextColor3 = if left <= 10 then Colors.Yellow else Colors.White
				return
			end
			goal.Text = "Carry it to the green SAFE ZONE!"
		elseif player:GetAttribute("CanPlace") then
			goal.Text = "Open your House to place a fighter!"
		elseif player:GetAttribute("InTown") then
			goal.Text = "Use the big portal to go to your island!"
		else
			goal.Text = "Pick up the fighter"
		end
		goal.TextColor3 = Colors.White
	end
	player:GetAttributeChangedSignal("Yen"):Connect(updateYen)
	player:GetAttributeChangedSignal("Carrying"):Connect(updateGoal)
	player:GetAttributeChangedSignal("CanPlace"):Connect(updateGoal)
	player:GetAttributeChangedSignal("InTown"):Connect(updateGoal)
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
	local function showMessage(text: string, success: boolean, duration: number)
		latest += 1
		local mine = latest

		message.Text = text
		message.BackgroundColor3 = if success then Colors.Green else Colors.Red
		message.Visible = true
		UiStyle.pop(message)
		if success then
			UiStyle.pop(yen)
		end

		task.delay(duration, function()
			if latest == mine then
				message.Visible = false
			end
		end)
	end
	notify.OnClientEvent:Connect(function(kind: string, text: string)
		if kind ~= "Crate" then -- CrateOpening shows those
			showMessage(text, kind == "Success", 2.5)
		end
	end)

	-- Set once, when the save loads, if fighters earned Yen while the player was away.
	local function showOffline()
		local earned = player:GetAttribute("OfflineYen")
		if type(earned) == "number" then
			while TravelScreen.isUp() do -- the loading screen would cover it
				task.wait()
			end
			showMessage(`Welcome back! Your fighters earned ¥{earned} while you were away.`, true, 6)
		end
	end
	player:GetAttributeChangedSignal("OfflineYen"):Connect(showOffline)
	task.spawn(showOffline)
end

return Hud
