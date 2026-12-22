--!strict
-- Reads and writes player saves. Only PlayerData should use this.
--
-- Each save carries a lock naming the visit that is using it. Without one, a player
-- hopping between servers could have new progress overwritten by an older copy.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

export type Data = { [string]: any }
export type LoadResult = "ok" | "locked" | "error"
export type SaveResult = "ok" | "lost" | "error"

type Record = {
	Data: Data,
	Lock: { Id: string, Time: number }?,
}

local SaveStore = {}

-- A lock this old was left by a server that crashed, so it can be taken over.
-- Must be well above PlayerData's autosave time, because autosaving renews the lock.
SaveStore.LockExpiry = 180

-- Studio playtests use their own saves, so testing can't change real progress.
local STORE_NAME = if RunService:IsStudio() then "PlayerData_Studio_v1" else "PlayerData_v1"

local store: DataStore? = nil

-- Fails if the place is unpublished or Studio can't use API services, so call inside pcall.
local function getStore(): DataStore
	local opened = store or DataStoreService:GetDataStore(STORE_NAME)
	store = opened
	return opened
end

local function keyFor(userId: number): string
	return `Player_{userId}`
end

-- Loads a save and locks it to this visit.
function SaveStore.load(userId: number, visitId: string): (LoadResult, Data?)
	local result: LoadResult = "error"
	local data: Data? = nil

	local success, problem = pcall(function()
		getStore():UpdateAsync(keyFor(userId), function(old: any)
			local record: Record = old or { Data = {} }
			local lock = record.Lock
			if lock and lock.Id ~= visitId and os.time() - lock.Time < SaveStore.LockExpiry then
				result = "locked"
				return nil -- change nothing
			end

			result = "ok"
			data = record.Data
			return { Data = record.Data, Lock = { Id = visitId, Time = os.time() } }, { userId }
		end)
	end)

	if not success then
		warn(`Could not load the save for {userId}: {problem}`)
		return "error", nil
	end
	return result, data
end

-- Saves and renews the lock, or removes the lock when release is true.
-- "lost" means another visit has the save now, and nothing was written.
function SaveStore.save(userId: number, visitId: string, data: Data, release: boolean): SaveResult
	local result: SaveResult = "error"

	local success, problem = pcall(function()
		getStore():UpdateAsync(keyFor(userId), function(old: any)
			local record: Record? = old
			local lock = record and record.Lock
			if not lock or lock.Id ~= visitId then
				result = "lost"
				return nil
			end

			result = "ok"
			local newLock = if release then nil else { Id = visitId, Time = os.time() }
			return { Data = data, Lock = newLock }, { userId }
		end)
	end)

	if not success then
		warn(`Could not save {userId}: {problem}`)
		return "error"
	end
	return result
end

return SaveStore
