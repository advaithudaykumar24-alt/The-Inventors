--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Models = require(ReplicatedStorage.Shared.Models)
local Simulation = require(ReplicatedStorage.Shared.Simulation)
local CarryService = require(script.CarryService)
local EventService = require(script.EventService)
local FighterPictures = require(script.FighterPictures)
local HouseService = require(script.HouseService)
local IslandService = require(script.IslandService)
local MapBuilder = require(script.MapBuilder)
local PlayerData = require(script.PlayerData)
local QuickActions = require(script.QuickActions)
local Requests = require(script.Requests)
local SquadService = require(script.SquadService)
local Town = require(script.Town)

Models.prepare() -- everything below is built with them
local map = MapBuilder.build(Fighters.RookieNinja)
FighterPictures.start()
PlayerData.start()
HouseService.start(map.Plots)
local townSpawn = Town.start(map)
IslandService.start(townSpawn) -- also spawns everyone, so town has to be there
CarryService.start(map)
QuickActions.start(map)
SquadService.start()
Requests.start()
EventService.start()
Simulation.Start()

print(`[{Config.GameName}] Server started`)
