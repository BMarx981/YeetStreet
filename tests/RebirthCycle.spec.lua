--!strict
-- A full rebirth cycle on the pure modules: one save from new through five
-- rebirths, buying with Economy and loading back with Economy.reconcile
-- between steps, the way Garage and PlayerData use them.
local Check = require("./Check")
local Economy = require("../src/shared/Economy")
local Rebirth = require("../src/shared/Rebirth")

local T: Rebirth.Tuning = {
	Needs = { "Axolotl", "Phoenix", "Comet", "Eclipse" },
	PayPerRebirth = 1,
}

local function car(id: string, price: number, rebirths: number?, forSale: boolean?): Economy.Car
	return {
		Id = id,
		Name = id,
		Price = price,
		Caps = { Speed = 40, Jets = 40, Toughness = 40, Grip = 40, Brakes = 40 },
		Bonus = 0,
		Seed = 1,
		Archetype = "hatch",
		Tier = "Street",
		ForSale = forSale,
		Rebirths = rebirths,
	}
end

local muscle = car("Muscle", 75000)
muscle.Bodies = { { Seed = 7, Archetype = "muscle" }, { Seed = 8, Archetype = "muscle" } }
muscle.BodyPrice = 10000

local LADDER: { Economy.Car } = {
	car("Junker", 0),
	car("Hatchback", 15000),
	muscle,
	car("Speed", 100000),
	car("Axolotl", 125000),
	car("Phoenix", 250000, 1),
	car("Comet", 500000, 2),
	car("Eclipse", 1000000, 3),
	car("Squad", 0, nil, false),
	car("TRex", 0, nil, false),
}

local COSTS: Economy.CostTuning = { CostBase = 300, CostGrowth = 1.16, CostRound = 10 }

local function must<S>(value: S?, reason: string?): S
	if value == nil then
		error(`expected success, got {tostring(reason)}`, 2)
	end
	return value
end

-- A save written and read back, as PlayerData does between sessions.
local function reload(state: Economy.State): Economy.State
	return Economy.reconcile(state, LADDER)
end

local function list(ids: { string }): string
	return table.concat(ids, ",")
end

Check.test("a new save goes through five rebirths, each needing the next car", function()
	local state = Economy.newState(LADDER)
	table.insert(state.Cars, "TRex")
	local rebirths = 0
	for round = 1, 5 do
		local needed = Rebirth.neededCar(rebirths, T)
		Check.eq(needed, T.Needs[math.min(round, #T.Needs)], `round {round} needs`)

		-- Play a while: earn cash, upgrade, and own the car before the needed one.
		state.Cash += 2000000
		state = must(Economy.upgrade(state, "Speed", LADDER, COSTS))
		state = must(Economy.upgrade(state, "Jets", LADDER, COSTS))
		local _, early = Rebirth.rebirth(state, rebirths, LADDER, T)
		Check.eq(early, "NeedsCar", `round {round} without {needed}`)

		-- The rebirth car past this rebirth's unlock stays locked.
		local nextLocked = LADDER[6 + rebirths]
		if nextLocked and nextLocked.Rebirths and nextLocked.Rebirths > rebirths then
			local _, locked = Economy.buyCar(state, nextLocked.Id, LADDER, rebirths)
			Check.eq(locked, "Locked", `round {round} {nextLocked.Id}`)
		end

		state = must(Economy.buyCar(state, needed, LADDER, rebirths))
		state = must(Economy.equip(state, "TRex"))
		state = reload(state)
		Check.eq(Rebirth.canRebirth(state, rebirths, T), true, `round {round} can rebirth`)

		state = must(Rebirth.rebirth(state, rebirths, LADDER, T))
		rebirths += 1
		state = reload(state)

		Check.eq(state.Cash, 0, `round {round} cash`)
		Check.eq(state.Levels.Speed + state.Levels.Jets, 0, `round {round} levels`)
		Check.eq(list(state.Cars), "Junker,TRex", `round {round} cars`)
		Check.eq(state.Equipped, "Junker", `round {round} equipped`)
		Check.eq(Rebirth.payMultiplier(rebirths, T), rebirths + 1, `round {round} pay`)
		Check.eq(Rebirth.canRebirth(state, rebirths, T), false, `round {round} can't rebirth again`)
	end
	Check.eq(rebirths, 5, "rebirths")
	Check.eq(Rebirth.neededCar(rebirths, T), "Eclipse", "rebirth 6 needs")
end)

Check.test("the car a rebirth needed can't be used for the next one", function()
	local state = Economy.newState(LADDER)
	state.Cash = 125000
	state = must(Economy.buyCar(state, "Axolotl", LADDER, 0))
	state = reload(must(Rebirth.rebirth(state, 0, LADDER, T)))
	state.Cash = 125000
	state = must(Economy.buyCar(state, "Axolotl", LADDER, 1))
	local _, reason = Rebirth.rebirth(state, 1, LADDER, T)
	Check.eq(reason, "NeedsCar", "Axolotl again for rebirth 2")
end)

Check.test("kept items survive a rebirth and a reload, and a rebought car wears its body", function()
	local state = Economy.newState(LADDER)
	state.Cash = 210000
	state.Limiteds = { "FrogCar", "NeonGlow" }
	state.LimitedsWorn = { "NeonGlow" }
	table.insert(state.Cars, "Squad")
	state = Economy.addBones(state, 40)
	state = must(Economy.buyCar(state, "Muscle", LADDER, 0))
	state = must(Economy.buyBody(state, "Muscle", 7, LADDER))
	state = must(Economy.wearBody(state, "Muscle", 7, LADDER))
	state = must(Economy.buyCar(state, "Axolotl", LADDER, 0))
	state = reload(state)

	state = reload(must(Rebirth.rebirth(state, 0, LADDER, T)))
	Check.eq(list(state.Cars), "Junker,Squad", "cars")
	Check.eq(state.Bones, 0, "bones")
	Check.eq(list(state.Limiteds), "FrogCar,NeonGlow", "limiteds")
	Check.eq(list(state.LimitedsWorn), "NeonGlow", "limiteds worn")
	Check.eq(list(state.Bodies.Muscle :: any), "7", "Muscle bodies")

	state.Cash = 75000
	state = reload(must(Economy.buyCar(state, "Muscle", LADDER, 1)))
	Check.eq(Economy.wornSeed(state, muscle, nil), 7, "Muscle wears body 7 again")
end)

Check.finish("RebirthCycle")
