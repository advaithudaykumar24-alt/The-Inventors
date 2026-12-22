--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local CarryService = require(script.CarryService)
local MapBuilder = require(script.MapBuilder)
local PlayerData = require(script.PlayerData)

local fighter = Fighters.RookieNinja
local map = MapBuilder.build(fighter)
PlayerData.start()
CarryService.start(map, fighter)

print(`[{Config.GameName}] Server started`)
