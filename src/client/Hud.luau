--!strict
-- Yen counter and pop-up messages. Display only. The goal at the top is gone until Crisp1237 has a
-- new design.
-- Everything stays clear of the chat, mobile thumbstick and jump button.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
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
	UiStyle.round(label)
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
	local yen = Dock.Yen

	local top = Vector2.new(0.5, 0)
	-- Messages go above the house panel, or it would hide what was bought or won.
	local messageGui = Instance.new("ScreenGui")
	messageGui.Name = "HudMessages"
	messageGui.ResetOnSpawn = false
	messageGui.DisplayOrder = 10
	local message = createLabel(messageGui, "Message", UDim2.new(0.6, 0, 0, 40), UDim2.new(0.5, 0, 0, 94), top, Colors.Green)
	message.Visible = false

	messageGui.Parent = player:WaitForChild("PlayerGui")

	local function updateYen()
		-- Empty until the save has loaded.
		yen.Text = `¥{player:GetAttribute("Yen") or "..."}`
	end
	local function showYen()
		yen.Visible = Menus.getOpen() == nil -- menus have their own
	end
	player:GetAttributeChangedSignal("Yen"):Connect(updateYen)
	Menus.onChanged(showYen)
	updateYen()
	showYen()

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
