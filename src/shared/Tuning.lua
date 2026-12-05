--!strict
-- Tuning (ModuleScript) -> ReplicatedStorage.Tuning
-- Every M0 feel number in one place. Distances are studs, times are seconds,
-- angles are degrees unless a name says otherwise.

local Tuning = {}

Tuning.World = {
	-- Roblox default is 196.2. Lower means more hang time per launch.
	Gravity = 130,
	-- The client resets its car below this height.
	FallResetY = -100,
}

-- Every car's stats at upgrade level 0; Tuning.Upgrades adds to them. The
-- server writes the result onto the car as attributes and the client reads
-- them from there, never from here.
-- Deliberately weak: the M0 car (TopSpeed 110, JetPower 150, JetFuel 3,
-- FuelRecharge 1.5, TurnRate 4, Grip 1.3, Toughness 100) is about level 15.
Tuning.StarterCar = {
	TopSpeed = 80, -- ground speed the wheels drive toward
	JetPower = 80, -- push along the nose, as acceleration
	JetFuel = 1.5, -- seconds of burn in a full tank
	FuelRecharge = 0.8, -- seconds of burn regained per second on the ground
	TurnRate = 2.5, -- air spin rate at full input, radians per second
	Grip = 1.0, -- wheel friction
	RollUnlocked = true,
	Toughness = 60, -- damage a car takes in one run before it wrecks
	-- Slowing on top of the wheel brake (Tuning.Drive.BrakeTorque), studs per
	-- second squared. 0 leaves the wheel brake alone.
	BrakePower = 0,
}

-- Economy: a run's server score pays out as cash.
Tuning.Cash = {
	PerPoint = 1,
	-- For development: in Studio only, each player's cash is topped up to this
	-- when they join. 0 turns it off. Studio saves to the same store as the game.
	-- Skipped while a :fresh start is on, so it plays like a new player.
	StudioCash = 1_000_000,
}

-- Invite rewards (see Invites). A friend counts once they have never played,
-- join from the player's invite, and do their first launch.
Tuning.Invites = {
	PerFriend = 5000,
	WelcomeCash = 1500,
	Milestones = {
		{ Friends = 1, Kind = "Cash", Amount = 5000, Label = "$5,000 bonus" },
		{ Friends = 3, Kind = "Cash", Amount = 15000, Label = "$15,000 bonus" },
		{ Friends = 5, Kind = "Cash", Amount = 40000, Label = "$40,000 bonus" },
		{ Friends = 10, Kind = "Car", CarId = "Squad", Label = "the Squad Hover car" },
	},
	-- Each Roblox friend in the same server adds this to run payouts, up to
	-- SquadBoostMaxFriends friends.
	SquadBoostPerFriend = 0.1,
	SquadBoostMaxFriends = 3,
	-- Seconds between checks for credits a MessagingService message missed.
	CheckInterval = 300,
}

-- The daily reward calendar (see DailyReward). One claim per UTC day; a missed
-- day starts over at day 1. The last day also gives the next of WeekPrizes.
Tuning.Daily = {
	Days = {
		{ Cash = 1000 },
		{ Cash = 2000 },
		{ DoubleLaunches = 10 },
		{ Cash = 4000 },
		{ Cash = 6000 },
		{ DoubleLaunches = 20 },
		{ Cash = 15000 },
	},
	WeekPrizes = { "DailyBody", "DailyFlame", "DailyTrail" },
	DoubleMultiplier = 2,
	BodySeed = 1001, -- the any-car body (Tuning.AnyBodies) the DailyBody prize gives
	FlameLook = "Rainbow", -- the prize flame (Tuning.Flames.Looks) the DailyFlame prize gives
	TrailLook = "Rainbow", -- the prize trail (Tuning.Trails.Prizes) the DailyTrail prize gives
}

-- Prize jet flames (Flames, JetFlames.paint), given and never sold, switched
-- on and off in the garage. Colors run from the nozzle out.
Tuning.Flames = {
	Looks = {
		Rainbow = {
			Name = "Rainbow",
			Colors = {
				{ 255, 60, 60 },
				{ 255, 160, 40 },
				{ 255, 235, 60 },
				{ 80, 220, 90 },
				{ 70, 160, 255 },
				{ 190, 100, 255 },
			},
		},
	},
}

-- Analytics (see AnalyticsEvents and the server's Analytics). Logged only in
-- the live game: never in Studio, and never in a game listed in DevGameIds.
Tuning.Analytics = {
	DevGameIds = {},
	-- In Studio, print what would be logged instead, to check the hooks in Play.
	PrintInStudio = false,
	-- Each server sends at most BaseRate + PerPlayerRate * players events a
	-- minute and drops the rest. Roblox allows 120 + 20 per player.
	BaseRate = 100,
	PerPlayerRate = 15,
	Currencies = { Cash = "Cash", Bones = "Bones" },
	-- Why cash or bones were gained (the reason given to Garage.pay), with the
	-- transaction type the economy dashboard groups it under. The reason is
	-- the event's item SKU.
	Sources = {
		Run = "Gameplay", -- a run's payout, wrecks included (ScoreService)
		RaptorShake = "Gameplay",
		RaptorSurvive = "Gameplay",
		NearMiss = "Gameplay", -- a Downtown walker diving clear
		Bounty = "Gameplay", -- shooting down a car with a PlaneCar
		Crush = "Gameplay", -- a car crushed in the Scrapyard's crusher
		HammerHit = "Gameplay", -- a car hit by a Hammer Alley hammer
		ObbyStage = "Gameplay",
		ObbyPrize = "Gameplay",
		InviteWelcome = "Onboarding",
		InviteFriends = "Invite",
		BoneRain = "Gameplay",
		LagoonBone = "Gameplay", -- a bone found in Dino Valley's lagoon (Parks.DinoBones)
		BoneTrade = "Shop", -- cash bought with bones at the Bone Trader
		Daily = "TimedReward", -- a daily reward claim's cash (DailyRewards)
	},
	-- What cash or bones were spent on, with its transaction type. The item
	-- SKU is the kind and its id, such as Upgrade_Jets or Car_Hatchback.
	Sinks = {
		Upgrade = "Shop",
		Car = "Shop",
		Body = "Shop",
		BoneShop = "Shop",
		Rebirth = "Gameplay", -- the cash a rebirth wipes; the SKU is Rebirth_ and the rebirth's number
	},
	-- Reasons left out of the economy events on purpose.
	Unlogged = { "Admin" },
	-- Reasons that can pay many times a minute, added up and logged as one
	-- event every BatchGap seconds, and when the player leaves.
	Batched = { "BoneRain", "LagoonBone", "NearMiss", "HammerHit" },
	BatchGap = 15,
	-- The onboarding funnel's steps, in order. Each counts once per session,
	-- and Roblox keeps only a player's first. A step is logged only once every
	-- step before it has been, so each must be one every player passes on the
	-- way to the next: an optional one would hide all the steps after it.
	Onboarding = {
		"Joined", -- their data loaded
		"CarSpawned",
		"FirstDrive", -- moving at DriveSpeed on the ground
		"FirstLaunch", -- a run starts
		"FirstPaidRun",
		"OpenedGarage", -- the garage panel opened, anywhere; their client says so (GarageOpenedEvent)
		"FirstUpgrade",
		"FifthRun",
		"FirstNewCar", -- bought or won
	},
	FifthRun = 5, -- runs in a session for the FifthRun step
	DriveSpeed = 15, -- studs per second
	WatchGap = 1, -- seconds between checks for CarSpawned, FirstDrive, and park visits
	-- Park visits for the ParkTime event (ParkVisits, AnalyticsWatch): one
	-- ends Grace seconds after the car was last on the ground in the park, or
	-- when it is on the ground in another; ones under MinSeconds go unlogged.
	ParkVisits = { MinSeconds = 20, Grace = 10 },
	-- Custom event names.
	Events = {
		Run = "Run", -- each run that ends: park, score range, ending
		FirstUpgrade = "FirstUpgrade", -- a player's first ever upgrade: minutes into the session, first session or not
		FirstNewCar = "FirstNewCar",
		FirstTeleport = "FirstTeleport", -- a player's first teleport this session: minutes into the session, first session or not
		Teleport = "Teleport", -- each teleport: where to (Garage, Obby, or a park), where from (a park, Obby, or Roads)
		ParkTime = "ParkTime", -- a park visit ending, valued in minutes so the sum is time per park: park, Moved or Quit
		FlaggedRun = "FlaggedRun", -- a run that failed RunCheck: reason, park, car
		Rebirth = "Rebirth", -- each rebirth: its number, minutes into the session, first session or not
		TutorialSkip = "TutorialSkip", -- a new player skipped the tutorial: the step they were on
	},
	ObbyFunnel = "Obby", -- one funnel session per obby visit, one step per pad
	-- One funnel session per new player's tutorial (TutorialService), never
	-- for a replay from the CONTROLS panel. The steps match Tutorial's, then
	-- Done once it is finished. Finish is left out: only a player who already
	-- owns an upgrade sees it, in place of the garage steps.
	TutorialFunnel = "Tutorial",
	TutorialSteps = { "Drive", "Ramp", "Jets", "Tilt", "Land", "Earn", "Open", "Upgrade", "Upgraded", "Done" },
	ScoreBuckets = { 250, 1000, 2500, 5000, 10000, 25000 },
	MinuteBuckets = { 2, 5, 10, 20, 40, 80 },
}

-- The car obby, world 1 (see Obby). Stage cash pays on every visit, so it is
-- kept small; the world prize pays once ever.
Tuning.Obby = {
	Stages = 20,
	StageCash = 100,
	StageCashStep = 25,
	WorldPrize = 50000,
	PrizeCar = "Axolotl", -- given on any paid finish, to those who don't own it
	-- Every stage must be clearable at this Jets level (a maxed Hatchback).
	DesignJets = 20,
	-- A hull up to this high over a checkpoint pad touches it.
	CheckpointReach = 12,
	-- A car this far below the lowest pad has fallen, and respawns.
	FallDepth = 60,
	-- Every road, ramp, corner and pad has an invisible strip this wide along
	-- each side that holds up wheels but not hulls (ObbyBuilder). A car's
	-- wheels reach 3.05 to 4.15 out from its middle (Chassis TrackHalf and
	-- WheelWidth) and its hull 3, so with 3.05 its outside wheels stay up until
	-- its middle crosses the edge. Then it tips off, rather than hanging on its
	-- hull with the wheels off.
	ShoulderWidth = 3.05,
	SelectGap = 1, -- the server ignores checkpoint picks closer together than this
	-- Stage cash floats up as a green balloon of text beside the pad just
	-- reached (CashBalloon): Side studs out from the pad's right edge, Ahead
	-- past its far end and Height over its top, rising Rise over Time
	-- seconds, the last FadeTime of it fading. Width and TextHeight are in
	-- studs; a world prize balloon is PrizeScale times bigger.
	Balloon = {
		Side = 6,
		Ahead = 30,
		Height = 6,
		Rise = 16,
		Time = 2.2,
		FadeTime = 0.6,
		Width = 16,
		TextHeight = 5,
		PrizeScale = 1.8,
	},
	-- A stage's road color, by stage number, round and round (ObbyBuilder,
	-- ObbyMovers).
	StageColors = {
		Color3.fromRGB(80, 160, 255),
		Color3.fromRGB(255, 120, 60),
		Color3.fromRGB(170, 90, 230),
		Color3.fromRGB(255, 80, 140),
		Color3.fromRGB(60, 200, 210),
	},
	-- World 1's course (ObbyCourse), high over the hub and heading north.
	-- Stages 1 to 7 are driving and small hops, clearable by a car with no
	-- upgrades and no jets, but only with steering and speed control. Stages
	-- 8 to 10 add boosters, whose gaps are sized so a car at the booster's
	-- speed lands 10 to 20 studs onto the far side. Cars land about 10 short
	-- of a gravity 130 throw from the edge, so measure in Play. Stages 11 to
	-- 14 add moving platforms (ObbyMover), each held in line long enough to
	-- cross at 80, with a 1 stud gap at each end so it can move. A rising
	-- platform with Move under sqrt(6 * |Travel| / 130) stops faster than
	-- gravity and throws the car off its top. Stages 15 to 17 need jets (at
	-- full power, Jets 20 pushes 180 against gravity's 130, for 3.5 s): First
	-- Flight's gap is too long without them, Climb lands higher than the
	-- booster throws, and Long Haul is long. At Jets 20 each takes under a
	-- third of a tank with the nose held 15 to 35 degrees up from the lip.
	-- Stages 18 to 20 add rings to fly through. A booster sets the car's
	-- speed, so a ring on the booster's own path needs no jets: from a 24
	-- long, 8 high booster ramp at 130, the car's middle is 11 over the lip
	-- 40 on (measured in Play), its wheels 4 below that and its hull top 2.5
	-- above when nosed up off the ramp. A car is 8.3 across its wheels. A
	-- booster throws straight, so a hole off to the side needs a long enough
	-- flight to slide over on jets.
	World1 = {
		X = 0,
		Y = 1000,
		Z = 700,
		Heading = 0,
		Thickness = 2,
		PadLength = 24,
		-- A ring's wall reaches this far past its hole all round, so going
		-- round it costs far more fuel and steering than going through.
		RingBorder = 50,
		Stages = {
			{
				Name = "Warm Up",
				Width = 28,
				Segments = {
					{ Kind = "Road", Length = 120 },
					{ Kind = "Ramp", Length = 30, Rise = 5 },
					{ Kind = "Gap", Length = 14, Rise = -5 },
					{ Kind = "Road", Length = 60 },
					{ Kind = "Ramp", Length = 30, Rise = 5 },
					{ Kind = "Gap", Length = 16, Rise = -5, Offset = 10 },
					{ Kind = "Road", Length = 70, Width = 20 },
				},
			},
			{
				Name = "Zigzag",
				Width = 20,
				Segments = {
					{ Kind = "Road", Length = 60 },
					{ Kind = "Turn", Angle = 90 },
					{ Kind = "Road", Length = 40 },
					{ Kind = "Turn", Angle = -90 },
					{ Kind = "Road", Length = 40 },
					{ Kind = "Turn", Angle = -90 },
					{ Kind = "Road", Length = 40 },
					{ Kind = "Turn", Angle = 90 },
					{ Kind = "Road", Length = 40, Width = 14 },
					{ Kind = "Turn", Angle = 90, Width = 14 },
					{ Kind = "Road", Length = 30, Width = 14 },
					{ Kind = "Turn", Angle = -90, Width = 14 },
					{ Kind = "Road", Length = 50 },
				},
			},
			{
				Name = "Hop Hop Hop",
				Width = 22,
				Segments = {
					{ Kind = "Road", Length = 100 },
					{ Kind = "Ramp", Length = 24, Rise = 5 },
					{ Kind = "Gap", Length = 18, Rise = -5 },
					{ Kind = "Road", Length = 24, Width = 18 },
					{ Kind = "Ramp", Length = 24, Rise = 5 },
					{ Kind = "Gap", Length = 20, Rise = -5 },
					{ Kind = "Road", Length = 24, Width = 16 },
					{ Kind = "Ramp", Length = 24, Rise = 5 },
					{ Kind = "Gap", Length = 22, Rise = -5 },
					{ Kind = "Road", Length = 60 },
				},
			},
			{
				Name = "Stairway",
				Width = 18,
				Segments = {
					{ Kind = "Road", Length = 60 },
					{ Kind = "Ramp", Length = 50, Rise = 14 },
					{ Kind = "Road", Length = 24 },
					{ Kind = "Ramp", Length = 50, Rise = 14, Width = 14 },
					{ Kind = "Road", Length = 24, Width = 14 },
					{ Kind = "Ramp", Length = 50, Rise = 14 },
					{ Kind = "Road", Length = 30 },
					{ Kind = "Ramp", Length = 100, Rise = -42 },
					{ Kind = "Road", Length = 50 },
					{ Kind = "Turn", Angle = 90, Width = 24 },
					{ Kind = "Road", Length = 50 },
				},
			},
			{
				Name = "Tightrope",
				Width = 22,
				Segments = {
					{ Kind = "Road", Length = 40 },
					{ Kind = "Road", Length = 100, Width = 10 },
					{ Kind = "Turn", Angle = -45, Width = 10 },
					{ Kind = "Road", Length = 80, Width = 10 },
					{ Kind = "Turn", Angle = 45, Width = 10 },
					{ Kind = "Road", Length = 80, Width = 8 },
					{ Kind = "Road", Length = 40 },
				},
			},
			{
				Name = "Island Hop",
				Width = 18,
				Segments = {
					{ Kind = "Road", Length = 80 },
					{ Kind = "Ramp", Length = 24, Rise = 5 },
					{ Kind = "Gap", Length = 12, Rise = -5, Offset = 18 },
					{ Kind = "Road", Length = 40 },
					{ Kind = "Ramp", Length = 24, Rise = 5 },
					{ Kind = "Gap", Length = 12, Rise = -5, Offset = -18 },
					{ Kind = "Road", Length = 40 },
					{ Kind = "Ramp", Length = 24, Rise = 5 },
					{ Kind = "Gap", Length = 14, Rise = -5, Offset = 18 },
					{ Kind = "Road", Length = 60 },
				},
			},
			{
				Name = "Big Air",
				Width = 22,
				Segments = {
					{ Kind = "Road", Length = 160 },
					{ Kind = "Ramp", Length = 40, Rise = 10 },
					{ Kind = "Gap", Length = 34, Rise = -10 },
					{ Kind = "Road", Length = 30, Width = 16 },
					{ Kind = "Turn", Angle = -90, Width = 16 },
					{ Kind = "Road", Length = 40, Width = 16 },
				},
			},
			{
				Name = "Kick Start",
				Width = 18,
				Segments = {
					{ Kind = "Road", Length = 80 },
					{ Kind = "Road", Length = 24, Boost = 150 },
					{ Kind = "Gap", Length = 92, Rise = -30 },
					{ Kind = "Road", Length = 60, Width = 14 },
					{ Kind = "Road", Length = 50, Width = 10 },
				},
			},
			{
				Name = "Slingshot",
				Width = 16,
				Segments = {
					{ Kind = "Road", Length = 70 },
					{ Kind = "Ramp", Length = 24, Rise = 10, Boost = 150 },
					{ Kind = "Gap", Length = 40, Rise = 8 },
					{ Kind = "Road", Length = 120, Width = 14 },
					{ Kind = "Turn", Angle = 90, Width = 22 },
					{ Kind = "Road", Length = 50, Width = 12 },
				},
			},
			{
				Name = "Booster Chain",
				Width = 16,
				Segments = {
					{ Kind = "Road", Length = 60 },
					{ Kind = "Road", Length = 16, Boost = 130 },
					{ Kind = "Gap", Length = 32, Rise = -15, Offset = 10 },
					{ Kind = "Road", Length = 120 },
					{ Kind = "Road", Length = 16, Boost = 140 },
					{ Kind = "Gap", Length = 37, Rise = -15, Offset = -10 },
					{ Kind = "Road", Length = 120 },
					{ Kind = "Road", Length = 16, Boost = 150 },
					{ Kind = "Gap", Length = 42, Rise = -15, Offset = 10 },
					{ Kind = "Road", Length = 120 },
				},
			},
			{
				Name = "Sliders",
				Width = 18,
				Segments = {
					{ Kind = "Road", Length = 60 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 40, Axis = "Side", Travel = 26, Move = 1.2, Hold = 2 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Road", Length = 40 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 40, Axis = "Side", Travel = -26, Move = 1.2, Hold = 2, Phase = 0.5 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Road", Length = 40 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 40, Axis = "Side", Travel = 26, Move = 1, Hold = 1.6, Phase = 0.25 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Road", Length = 60 },
				},
			},
			{
				Name = "Pistons",
				Width = 18,
				Segments = {
					{ Kind = "Road", Length = 60 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 30, Axis = "Up", Travel = -24, Move = 1.1, Hold = 2.5 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 30, Axis = "Up", Travel = -24, Move = 1.1, Hold = 2.5, Phase = 0.92 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 30, Axis = "Up", Travel = -24, Move = 1.1, Hold = 2.5, Phase = 0.84 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 30, Axis = "Up", Travel = -24, Move = 1.1, Hold = 2.5, Phase = 0.76 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Road", Length = 60 },
				},
			},
			{
				Name = "Shuffle",
				Width = 16,
				Segments = {
					{ Kind = "Road", Length = 50 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 36, Axis = "Side", Travel = 22, Move = 1, Hold = 1.5 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Road", Length = 24 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 30, Axis = "Up", Travel = -20, Move = 1, Hold = 1.5, Phase = 0.3 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Road", Length = 24 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 36, Axis = "Side", Travel = -22, Move = 1, Hold = 1.5, Phase = 0.6 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Road", Length = 50 },
				},
			},
			{
				Name = "Moving Target",
				Width = 18,
				Segments = {
					{ Kind = "Road", Length = 60 },
					{ Kind = "Road", Length = 16, Boost = 130 },
					{ Kind = "Gap", Length = 32, Rise = -15 },
					{ Kind = "Mover", Length = 70, Width = 20, Axis = "Side", Travel = 30, Move = 1.5, Hold = 2.5 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Road", Length = 60 },
				},
			},
			{
				Name = "First Flight",
				Width = 20,
				Segments = {
					{ Kind = "Road", Length = 80 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 160 },
					{ Kind = "Road", Length = 200 },
					{ Kind = "Turn", Angle = 90 },
					{ Kind = "Road", Length = 40, Width = 14 },
				},
			},
			{
				Name = "Climb",
				Width = 18,
				Segments = {
					-- Each landing's front is a lip, 4 long, sloping 1 stud down
					-- toward the jump, so a car arriving a little low rides up
					-- onto it instead of hitting the edge.
					{ Kind = "Road", Length = 60 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 140, Rise = -1 },
					{ Kind = "Ramp", Length = 4, Rise = 1 },
					{ Kind = "Road", Length = 236 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 160, Rise = 9 },
					{ Kind = "Ramp", Length = 4, Rise = 1 },
					{ Kind = "Road", Length = 236 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 160, Rise = 14 },
					{ Kind = "Ramp", Length = 4, Rise = 1 },
					{ Kind = "Road", Length = 236 },
				},
			},
			{
				Name = "Long Haul",
				Width = 18,
				Segments = {
					{ Kind = "Road", Length = 80 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 150 },
					{ Kind = "Gap", Length = 440, Rise = -20, Offset = 40 },
					{ Kind = "Road", Length = 160, Width = 16 },
					{ Kind = "Road", Length = 40, Width = 12 },
				},
			},
			{
				Name = "Hoops",
				Width = 20,
				Segments = {
					{ Kind = "Road", Length = 50 },
					{ Kind = "Turn", Angle = 90 },
					{ Kind = "Road", Length = 80 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 40 },
					{ Kind = "Ring", Length = 4, Width = 36, Height = 24, Lift = -2 },
					{ Kind = "Gap", Length = 40, Rise = -10 },
					{ Kind = "Road", Length = 100 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 60 },
					{ Kind = "Ring", Length = 4, Width = 36, Height = 24, Lift = 2 },
					{ Kind = "Gap", Length = 60, Rise = -20 },
					{ Kind = "Road", Length = 100 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 70 },
					{ Kind = "Ring", Length = 4, Width = 36, Height = 24, Lift = -1, Offset = 14 },
					{ Kind = "Gap", Length = 60, Rise = -5, Offset = 14 },
					{ Kind = "Road", Length = 80 },
				},
			},
			{
				Name = "Needle",
				Width = 16,
				Segments = {
					{ Kind = "Road", Length = 80 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 40 },
					{ Kind = "Ring", Length = 4, Width = 22, Height = 16, Lift = 2 },
					{ Kind = "Gap", Length = 40, Rise = -10 },
					{ Kind = "Road", Length = 100 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 100 },
					{ Kind = "Ring", Length = 4, Width = 30, Height = 24, Lift = -12, Offset = -10 },
					{ Kind = "Gap", Length = 60, Rise = -45, Offset = -10 },
					{ Kind = "Road", Length = 100, Width = 30 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 50 },
					{ Kind = "Ring", Length = 4, Width = 30, Height = 24, Lift = -2 },
					{ Kind = "Gap", Length = 50 },
					{ Kind = "Ring", Length = 4, Width = 30, Height = 24, Lift = -17, Offset = 6 },
					{ Kind = "Gap", Length = 50, Rise = -40, Offset = 6 },
					{ Kind = "Road", Length = 120, Width = 30 },
					{ Kind = "Road", Length = 40, Width = 12 },
				},
			},
			{
				Name = "Final Exam",
				Width = 18,
				Segments = {
					{ Kind = "Road", Length = 80 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 40 },
					{ Kind = "Ring", Length = 4, Width = 28, Height = 20, Lift = 0 },
					{ Kind = "Gap", Length = 40, Rise = -10 },
					{ Kind = "Road", Length = 120 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Mover", Length = 50, Axis = "Side", Travel = 24, Move = 1.2, Hold = 2 },
					{ Kind = "Gap", Length = 1 },
					{ Kind = "Road", Length = 80 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 130 },
					{ Kind = "Gap", Length = 80 },
					{ Kind = "Ring", Length = 4, Width = 30, Height = 24, Lift = -6 },
					{ Kind = "Gap", Length = 80, Rise = -45 },
					{ Kind = "Road", Length = 100, Width = 30 },
					{ Kind = "Ramp", Length = 24, Rise = 8, Boost = 150 },
					{ Kind = "Gap", Length = 160 },
					{ Kind = "Ring", Length = 4, Width = 30, Height = 24, Lift = -32, Offset = 10 },
					{ Kind = "Gap", Length = 40, Rise = -50, Offset = 10 },
					{ Kind = "Road", Length = 160, Width = 30 },
					{ Kind = "Road", Length = 40, Width = 12 },
				},
			},
		},
	},
}

-- Upgrade levels start at 0, which is Tuning.StarterCar. Each level adds Steps
-- to the real stats its upgrade drives: Speed drives TopSpeed; Jets drives
-- JetPower, JetFuel, FuelRecharge, and TurnRate; Toughness and Grip drive
-- their own; Brakes drives BrakePower. Friction is capped at 2 (rear wheels
-- get Grip times Chassis.RearGripFactor), so Grip steps stay small.
-- Prices: level 1 is 300, level 10 about 1,140, level 20 about 5,030, level
-- 30 about 22,200. All four stats to 10 cost about 25,600.
Tuning.Upgrades = {
	CostBase = 300, -- price of level 1
	CostGrowth = 1.16, -- each level costs this times the last
	CostRound = 10, -- prices round to the nearest multiple of this
	Steps = {
		TopSpeed = 2,
		JetPower = 5,
		JetFuel = 0.1,
		FuelRecharge = 0.05,
		TurnRate = 0.1,
		Toughness = 4,
		Grip = 0.02,
		BrakePower = 5,
	},
}

Tuning.Garage = {
	RequestGap = 0.25, -- the server ignores purchases closer together than this
	Reach = 85, -- studs from a Garage-tagged model's pivot within which the panel opens
	GroundCheck = 8, -- E only opens the panel with ground this close under the seat; in the air it rolls the car
	-- The dashed ring painted at Reach (GarageRing).
	Ring = {
		Dashes = 36,
		DashShare = 0.6, -- of the spacing between dashes
		Width = 1.5,
		Thickness = 0.1,
		Lift = 0.1, -- studs above the ground
		Probe = 6, -- studs above the ground each dash looks down from
		Transparency = 0.45,
		LitTransparency = 0,
		CheckEvery = 0.2, -- seconds between checks of whether the player is inside
	},
	-- While an upgrade level is affordable, the GARAGE buttons, or in the panel
	-- the cheapest level's price, bounce this often (GarageMenu).
	PulseEvery = 1.2,
}

-- The teleport menu (TeleportService). A car sent to a garage arrives this
-- far in front of the garage model's pivot, facing it, inside Garage.Reach.
Tuning.Teleport = {
	RequestGap = 1, -- the server ignores teleports closer together than this
	GarageDistance = 14,
}

-- Saving player data (PlayerData, SaveRecord).
Tuning.Save = {
	AutosaveInterval = 60,
	-- A lock with no write for this long belongs to a server that is gone.
	-- Several autosaves, so a slow DataStore never makes a live lock look stale.
	LockTimeout = 300,
	-- Joining while another server still holds the lock (the player just left
	-- it) retries this many times, this far apart, then takes the lock anyway.
	LoadAttempts = 5,
	LoadRetryGap = 6,
	-- A failed leave save (the last write a player gets) is tried this many
	-- times, this far apart. All of them fit in a shutdown's 30 seconds.
	LeaveSaveAttempts = 3,
	LeaveSaveRetryGap = 3,
	-- Robux receipt ids each player's data remembers (Purchases), so a
	-- receipt Roblox sends again never grants twice.
	KeepReceipts = 50,
	-- Player data and invite credits (SaveRecord.storeNames). Studio kept the
	-- stores everyone shared before Nov 21, 2026; live games started over.
	Store = "PlayerData2",
	StudioStore = "PlayerData1",
	CreditStore = "InviteCredits2",
	StudioCreditStore = "InviteCredits1",
}

-- The global leaderboards (Leaderboard). Each board has an all-time list and
-- a weekly one, each an ordered store named Store_<Id>_All or _W<week>.
-- Bump the prefixes to start every board over.
Tuning.Leaderboards = {
	Boards = {
		{ Id = "Best", Title = "BEST RUN", Kind = "Points" },
		{ Id = "Airtime", Title = "LONGEST AIRTIME", Kind = "Seconds" },
		{ Id = "Rebirths", Title = "MOST REBIRTHS", Kind = "Count" },
		{ Id = "Mega", Title = "MEGA BOOSTERS", Kind = "Points" }, -- best run during Mega Boosters
	},
	Top = 10,
	SecondsScale = 10, -- airtime is stored in tenths of a second
	Store = "Boards2",
	StudioStore = "StudioBoards1",
	-- Seconds between sends of each player's new bests. Every list a player
	-- beats is one store write, which shares the server's write budget with
	-- saves (60 + 10 per player a minute).
	SendEvery = 60,
	-- Seconds between reads of every list's top entries. Each refresh reads
	-- 2 lists per board, from a read budget of 5 + 2 per player a minute.
	RefreshEvery = 60,
}

-- Launcher record signs (LaunchRecords): each park's biggest jump keeps its
-- longest distance this week and all time. Path is the launcher's model
-- under workspace; every launch pad inside it counts as that launcher.
Tuning.LaunchRecords = {
	Launchers = {
		{ Id = "MainRamp", Name = "MAIN RAMP", Path = "TestPark.Ramp" },
		{ Id = "SkyRamp", Name = "SKY RAMP", Path = "Parks.LongJump.SkyRamp" },
		{ Id = "MegaRamp", Name = "MEGA RAMP", Path = "Parks.Skate.MegaRamp" },
		{ Id = "VolcanoVent", Name = "VOLCANO VENT", Path = "Parks.Dino.Volcano" },
		{ Id = "MiddleRamp", Name = "MIDDLE RAMP", Path = "Parks.Corkscrew.MiddleRamp" },
		{ Id = "Overpass", Name = "HIGHWAY OVERPASS", Path = "Parks.City.HighwayOverpass" },
		{ Id = "ScrapMountain", Name = "SCRAP MOUNTAIN", Path = "Parks.Scrapyard.ScrapMountain" },
	},
	Store = "LaunchRecords2",
	StudioStore = "StudioLaunchRecords1",
	-- Seconds between reads of every record (2 per launcher), from a read
	-- budget of 60 + 10 per player a minute.
	RefreshEvery = 60,
}

-- The leaderboards at spawn (the Leaderboards script places them,
-- LeaderboardSigns draws them): one board per Tuning.Leaderboards board, in
-- order from the viewer's left, in a row beside the garage (the Car
-- Dealership), between its north wall and the spawn and clear of the
-- runways, turned a little toward the spawn.
Tuning.LeaderboardSigns = {
	CenterX = -130, -- the middle of the row, on the ground
	CenterZ = 650,
	FaceX = -60, -- the point on the ground the row faces
	FaceZ = 900,
	Width = 40,
	Height = 28,
	Thickness = 2,
	Gap = 4, -- studs between boards
	BottomHeight = 6, -- ground to the board's bottom edge
	PostWidth = 2,
	PixelsPerStud = 16,
}

-- The launcher record signs (RecordService places them, LaunchRecordSigns
-- draws them): one per Tuning.LaunchRecords launcher, standing on the ground
-- beside its first pad (the one runs reach first), turned to face cars
-- coming in. A launcher's Offsets entry moves its sign when that spot is
-- awkward.
Tuning.LaunchRecordSigns = {
	Width = 36,
	Height = 17,
	Thickness = 2,
	BottomHeight = 6, -- ground to the board's bottom edge
	PostWidth = 2,
	PixelsPerStud = 16,
	Side = 1, -- 1 on the driver's right, -1 on their left
	Gap = 12, -- studs from the pads' outer edge to the board's near edge
	TurnIn = 20, -- degrees the face turns from straight back toward the lane
	RayAbove = 40, -- the ground is found by a ray from this far over the first pad's top
	RayDown = 600,
	FindWait = 60, -- seconds to wait for a launcher's park to be built
	-- By launcher Id, all optional: Back (true when cars drive in against the
	-- launch way, so the sign faces them and Side, Ahead, and the first pad
	-- follow their way in), Side, Ahead (studs along the way in), Out (studs
	-- farther from the pads), Turn (degrees, added to TurnIn).
	Offsets = {
		-- In the City's street, beside the lane and past the street lights.
		Overpass = { Out = 50 },
		-- Cars drive the causeway into the tube; the sign stands on the grass
		-- at the causeway's end, outside the boulders.
		VolcanoVent = { Back = true, Ahead = -466, Out = -195 },
	} :: { [string]: { Back: boolean?, Side: number?, Ahead: number?, Out: number?, Turn: number? } },
}

-- Bodies every car with a generated look can wear (not the Axolotl or the
-- dino cars), given as prizes and never sold (Economy.giveAnyBody). Seeds
-- start at 1001 so they never match a car's own seed or a body on its list.
-- Paint colors the whole body (CarDesign).
Tuning.AnyBodies = {
	{ Seed = 1001, Archetype = "muscle", Paint = { 212, 160, 30 } }, -- the daily reward's gold body
}

-- The car ladder, cheapest first. A new player owns the first car. Caps are the
-- highest level of each upgrade the car can use, and Bonus is free levels on
-- every stat on top of those. Each car costs less than the last levels of the
-- car before it, so players save for it while still upgrading. Seed,
-- Archetype, and Tier pick its looks from the car generator (CarKit, and
-- ServerStorage.Dev.CarGallery to browse seeds).
Tuning.Ladder = {
	{
		Id = "Junker",
		Name = "Junker",
		Price = 0,
		Bonus = 0,
		Caps = { Speed = 10, Jets = 10, Toughness = 10, Grip = 10, Brakes = 10 },
		Seed = 1,
		Archetype = "pickup",
		Tier = "Junker",
	},
	{
		Id = "Hatchback",
		Name = "Hatchback",
		Price = 15000,
		Bonus = 4,
		Caps = { Speed = 20, Jets = 20, Toughness = 20, Grip = 20, Brakes = 20 },
		Seed = 1,
		Archetype = "hatch",
		Tier = "Street",
	},
	{
		Id = "Muscle",
		Name = "Muscle Car",
		Price = 75000,
		Bonus = 8,
		Caps = { Speed = 30, Jets = 24, Toughness = 30, Grip = 24, Brakes = 24 },
		Seed = 1,
		Archetype = "muscle",
		Tier = "Sports",
		Bodies = {
			{ Seed = 7, Archetype = "muscle" },
			{ Seed = 8, Archetype = "muscle" },
			{ Seed = 2, Archetype = "wedge" },
			{ Seed = 3, Archetype = "wedge" },
			{ Seed = 4, Archetype = "hover" },
			{ Seed = 5, Archetype = "hover" },
			{ Seed = 9, Archetype = "buggy" },
			{ Seed = 10, Archetype = "buggy" },
			{ Seed = 13, Archetype = "jeep" },
			{ Seed = 15, Archetype = "jeep" },
			{ Seed = 19, Archetype = "hatch" },
			{ Seed = 20, Archetype = "hatch" },
			{ Seed = 11, Archetype = "pickup" },
			{ Seed = 17, Archetype = "pickup" },
			{ Seed = 14, Archetype = "bus" },
		},
		BodyPrice = 10000,
	},
	{
		Id = "Speed",
		Name = "Speed Car",
		Price = 100000,
		Bonus = 12,
		Caps = { Speed = 40, Jets = 30, Toughness = 36, Grip = 30, Brakes = 30 },
		Seed = 1,
		Archetype = "wedge",
		Tier = "Supercar",
	},
	-- Flies better than the Speed Car but tops out lower. Also won by clearing
	-- the obby (Tuning.Obby.PrizeCar). Look replaces the generated body; the
	-- Seed, Archetype, and Tier still set how many parts count as breakable.
	{
		Id = "Axolotl",
		Name = "Axolotl Throttle",
		Price = 125000,
		Bonus = 12,
		Caps = { Speed = 36, Jets = 36, Toughness = 30, Grip = 30, Brakes = 30 },
		Seed = 1,
		Archetype = "hatch",
		Tier = "Supercar",
		Look = "Axolotl",
	},
	-- The rebirth cars: each can be bought once the player has Rebirths, and
	-- the next rebirth needs it (Tuning.Rebirth.Needs). Upgrade costs climb
	-- steeply past level 40, so most of their power is free levels. Numbers
	-- are starting guesses, to tune by playtesting.
	{
		Id = "Phoenix",
		Name = "Phoenix",
		Price = 250000,
		Bonus = 24,
		Caps = { Speed = 44, Jets = 44, Toughness = 44, Grip = 44, Brakes = 44 },
		Seed = 1,
		Archetype = "wedge",
		Tier = "Rebirth",
		Rebirths = 1,
	},
	{
		Id = "Comet",
		Name = "Comet",
		Price = 500000,
		Bonus = 28,
		Caps = { Speed = 48, Jets = 48, Toughness = 48, Grip = 48, Brakes = 48 },
		Seed = 1,
		Archetype = "hover",
		Tier = "Rebirth",
		Rebirths = 2,
	},
	{
		Id = "Eclipse",
		Name = "Eclipse",
		Price = 1000000,
		Bonus = 32,
		Caps = { Speed = 52, Jets = 52, Toughness = 52, Grip = 52, Brakes = 52 },
		Seed = 1,
		Archetype = "muscle",
		Tier = "Rebirth",
		Rebirths = 3,
	},
	-- Won by bringing in Tuning.Invites' last milestone of friends.
	{
		Id = "Squad",
		Name = "Squad Hover",
		Price = 0,
		Bonus = 10,
		Caps = { Speed = 34, Jets = 28, Toughness = 32, Grip = 28, Brakes = 28 },
		Seed = 1,
		Archetype = "hover",
		Tier = "Squad",
		ForSale = false,
	},
	-- Dino cars: only obtainable from the Dino Mystery Box at the Bone Trader.
	-- Look replaces the generated body (DinoCars); the Seed, Archetype, and Tier
	-- still set how many parts count as breakable.
	{
		Id = "Velociraptor",
		Name = "Velociraptor",
		Price = 0,
		Bonus = 8,
		Caps = { Speed = 34, Jets = 26, Toughness = 26, Grip = 30, Brakes = 30 },
		Seed = 11,
		Archetype = "buggy",
		Tier = "Dino",
		ForSale = false,
		Look = "Velociraptor",
	},
	{
		Id = "Triceratops",
		Name = "Triceratops",
		Price = 0,
		Bonus = 10,
		Caps = { Speed = 30, Jets = 24, Toughness = 44, Grip = 30, Brakes = 30 },
		Seed = 12,
		Archetype = "triceratops",
		Tier = "Dino",
		ForSale = false,
		Look = "Triceratops",
	},
	{
		Id = "Brachiosaurus",
		Name = "Brachiosaurus",
		Price = 0,
		Bonus = 12,
		Caps = { Speed = 28, Jets = 32, Toughness = 48, Grip = 28, Brakes = 28 },
		Seed = 13,
		Archetype = "brachiosaurus",
		Tier = "Dino",
		ForSale = false,
		Look = "Brachiosaurus",
	},
	{
		Id = "Spinosaurus",
		Name = "Spinosaurus",
		Price = 0,
		Bonus = 14,
		Caps = { Speed = 44, Jets = 36, Toughness = 40, Grip = 36, Brakes = 36 },
		Seed = 14,
		Archetype = "spinosaurus",
		Tier = "Dino",
		ForSale = false,
		Look = "Spinosaurus",
	},
	{
		Id = "TRex",
		Name = "T-Rex",
		Price = 0,
		Bonus = 16,
		Caps = { Speed = 50, Jets = 40, Toughness = 50, Grip = 40, Brakes = 40 },
		Seed = 7,
		Archetype = "trex",
		Tier = "Dino",
		ForSale = false,
		Look = "TRex",
	},
}

-- Rebirth (see Rebirth). Each rebirth needs the next car in Needs, and every
-- rebirth after the last needs the last one. Each rebirth adds PayPerRebirth
-- to the run pay multiplier, with no cap.
Tuning.Rebirth = {
	Needs = { "Axolotl", "Phoenix", "Comet", "Eclipse" },
	PayPerRebirth = 1,
}

-- What every screen sees when a player is reborn (RebirthFx): a banner, and
-- a burst with a sound on their new car.
Tuning.RebirthFx = {
	BannerTime = 4, -- seconds the banner stays
	CarWait = 3, -- seconds the server waits for the reborn player's new car
	BurstCount = 120, -- sparks
	BurstSpeed = { 20, 45 }, -- studs per second, slowest and fastest
	BurstLifetime = 1.5,
	BurstSize = 1.2,
	-- The menu swoosh, low and loud, until the game has a sound of its own.
	Sound = { Id = "rbxassetid://12222200", Pitch = 0.6, Volume = 1 },
	SoundReach = 150, -- studs it can be heard from
}

-- The rebirth chip on the right of the screen (RebirthChip): progress toward
-- the next rebirth, then a REBIRTH button once the needed car is owned.
Tuning.RebirthChip = {
	ShowAt = 0.5, -- progress (Rebirth.progress) at which the chip appears
	Height = 0.27, -- where its middle sits, as a share of the screen's height
	Width = 220, -- pixels
	ProblemTime = 3, -- seconds a refused rebirth's reason shows on the chip
	PulseEvery = 5, -- seconds between bounces of the ready REBIRTH button
	-- On the phone layout (Layout): how far below the top of the screen it
	-- starts, under the speed readout, and how much smaller it is drawn.
	CompactTop = 70,
	CompactScale = 0.8,
}

-- The phone layout (Layout.compact): touch screens, and screens shorter than
-- CompactHeight pixels. Phones are touch screens anyway; this is for short
-- computer windows, and the computer layout still fits at about 490.
Tuning.Layout = {
	CompactHeight = 450,
	-- The drive pad (TouchControls) scales with the screen height
	-- (Layout.padScale): full size at PadHeight, never bigger than PadMaxScale,
	-- and its smallest button never under MinButton points, unless the right
	-- stack needs smaller to fit under RESET (the 338 tall Android phones in a
	-- PlaneCar or HeliCar).
	PadHeight = 500,
	PadMaxScale = 1,
	MinButton = 44,
	-- Clean flight mode on phones (Layout.stepFlying): seconds in the air
	-- before it starts, and on the ground before it ends.
	CleanFlight = { On = 0.4, Off = 0.6 },
}

-- The phone's thumbstick (TouchStick). Feel only.
Tuning.Touch = {
	StickRadius = 60, -- points the thumb moves from the middle for a full push
	StickDeadzone = 0.15, -- share of StickRadius that reads nothing
	-- Seconds in the air before the roll buttons show, and on the ground
	-- before they hide (Layout.stepFlying).
	RollButtons = { On = 0, Off = 0.3 },
}

-- The nameplate over other players' cars (CarNameplate).
Tuning.Nameplate = {
	Lift = 6, -- studs above the hull's middle
	MaxDistance = 200, -- studs; farther cars show none
	Width = 220, -- pixels
	NameSize = 22,
	RebirthSize = 16,
}

-- Car trails (Trails, CarTrail). The server sets each car's Trail attribute
-- to a look id: the rebirth trail, one look per rebirth in Rebirth's order,
-- cycling, or a prize trail, whichever the player picked in the garage. A
-- trail shows once the car has been in the air LiftDelay seconds, and fades
-- over Lifetime after landing. A look has one Color, or Colors that run
-- along the trail from the car back.
Tuning.Trails = {
	Rebirth = { "Rebirth1", "Rebirth2", "Rebirth3" },
	Looks = {
		-- The Rebirth palette's glows (CarKit).
		Rebirth1 = { Color = { 0, 230, 255 } },
		Rebirth2 = { Color = { 255, 40, 200 } },
		Rebirth3 = { Color = { 255, 200, 40 } },
		-- The rainbow jet flame's colors.
		Rainbow = { Name = "Rainbow", Colors = Tuning.Flames.Looks.Rainbow.Colors },
		-- The Galaxy Trail limited: deep space colors with twinkling stars
		-- (Sparkle, the stars' color).
		Galaxy = {
			Name = "Galaxy",
			Colors = { { 120, 60, 255 }, { 60, 40, 200 }, { 200, 60, 220 }, { 30, 20, 90 } },
			Sparkle = { 255, 245, 220 },
		},
	},
	-- Looks that are given as prizes, never earned by rebirthing (TrailService).
	Prizes = { Rainbow = true, Galaxy = true },
	Width = 3, -- studs across, at the back of the hull
	Lifetime = 1.5, -- seconds each bit of trail lasts
	LiftDelay = 0.3,
	AirCheck = 8, -- studs of nothing under the hull that count as in the air
	CheckEvery = 0.1, -- seconds between air checks
}

-- Limited edition items in the store's Limiteds tab (Economy.Limited). Admins
-- can give any of them. Players buy one with Robux only while its Sale window
-- is open; without a Sale it is admin only.
Tuning.Limiteds = {
	{
		Id = "FrogCar",
		Name = "Frog Car",
		Description = "A special car that jumps instead of using jets.",
	},
	{
		Id = "NeonGlow",
		Name = "Neon Underglow",
		Description = "Glowing neon lights beneath your car.",
		Look = "Underglow",
		Sale = { Starts = "2026-11-18", Ends = "2026-11-22" },
	},
	{
		Id = "GoldRims",
		Name = "Gold Rims",
		Description = "Premium gold-plated wheels.",
		Look = "GoldRims",
	},
	{
		Id = "GalaxyTrail",
		Name = "Galaxy Trail",
		Description = "A starry galaxy trail follows your car through the air.",
		Trail = "Galaxy",
	},
	{
		Id = "Crown",
		Name = "Royal Crown",
		Description = "A golden crown floats above your car.",
		Look = "Crown",
	},
}

-- How the worn limited looks are drawn on every client (LimitedLooks).
-- Studs are in the car's space, where the hull's middle is 0.
Tuning.LimitedLooks = {
	Underglow = {
		CycleTime = 6, -- seconds to fade through every color once
		Inset = 0.5, -- studs the glowing strip stays in from the hull's edges
		Brightness = 4,
		Range = 12, -- studs the light reaches below the car
	},
	GoldRims = {
		Color = { 255, 196, 48 },
		Reflectance = 0.25,
		Spokes = 5,
		RingPieces = 12, -- blocks that make the round rim
		Size = 0.8, -- the rim's radius as a share of the wheel's
	},
	Crown = {
		Color = { 255, 196, 48 },
		Gem = { 220, 30, 60 },
		Cushion = { 150, 20, 40 },
		Radius = 1.4, -- studs from the middle to the band
		Gap = 1.5, -- studs between the top of the car and the crown
		Bob = 0.3, -- studs it floats up and down
		BobTime = 2, -- seconds per float up and down
		SpinTime = 5, -- seconds per turn
	},
}

-- Items sold by the Bone Trader NPC during bone rain, priced in bones, one
-- for each falling bone picked up. Each item exchanges bones for cash;
-- Stock of -1 means unlimited.
Tuning.BoneShop = {
	{
		Id = "BoneCashSmall",
		Name = "Pocket Change",
		BonePrice = 5,
		CashReward = 5000,
		Description = "Swap 5 bones for $5,000 cash.",
		Stock = -1,
	},
	{
		Id = "BoneCashMedium",
		Name = "Bone Bundle",
		BonePrice = 15,
		CashReward = 20000,
		Description = "Swap 15 bones for $20,000 cash.",
		Stock = -1,
	},
	{
		Id = "BoneCashLarge",
		Name = "Bone Fortune",
		BonePrice = 30,
		CashReward = 50000,
		Description = "Swap 30 bones for $50,000 cash.",
		Stock = -1,
	},
	{
		Id = "DinoMysteryBox",
		Name = "Dino Mystery Box",
		BonePrice = 10,
		Mystery = true,
		Description = "A mysterious dino egg. It hatches into a dino car you don't own yet, maybe even the mighty T-Rex!",
		Stock = -1,
	},
}

-- The Dino Mystery Box's wheel. Weight is how likely each car is among the ones
-- the player doesn't own yet (higher = more common), from the Velociraptor up
-- to the T-Rex, the rare jackpot.
Tuning.DinoMystery = {
	SpinTime = 5.5, -- seconds the wheel turns
	SpinTurns = 4, -- full loops of the cars before it lands
	Rewards = {
		{ Weight = 8, CarId = "Velociraptor", Blurb = "Quick and nimble!" },
		{ Weight = 6, CarId = "Triceratops", Blurb = "Built like a tank!" },
		{ Weight = 4, CarId = "Brachiosaurus", Blurb = "The biggest of them all!" },
		{ Weight = 2, CarId = "Spinosaurus", Blurb = "Fierce and fast!" },
		{ Weight = 1, CarId = "TRex", Blurb = "The king of the dinosaurs is yours!" },
	},
}

Tuning.Chassis = {
	HullSize = Vector3.new(6, 1.6, 11),
	HullDensity = 1,
	HullFriction = 0.3, -- low, so a car on its roof slides instead of sticking
	WheelRadius = 1.4,
	WheelWidth = 1.1,
	WheelDensity = 0.8,
	HubSize = 0.8,
	HubDensity = 2,
	TrackHalf = 3.6, -- wheel center distance from the middle, sideways
	WheelbaseHalf = 3.8, -- wheel center distance from the middle, lengthways
	MountY = -0.2, -- suspension mount height on the hull
	-- Suspension travel along the mount, relative to the mount point.
	SlideLow = -1,
	SlideHigh = 0.3,
	SpringTop = 2.5, -- spring anchor height above the mount
	-- Stiffness is derived from car mass and gravity so the car rests this far
	-- above full droop. Damping is this fraction of critical damping.
	SuspensionSag = 0.7,
	DampingRatio = 0.35,
	SeatOffset = Vector3.new(0, 0.9, 0.8),
	RearGripFactor = 1.2, -- rear wheel friction as a multiple of Grip; 1 for even grip
}

-- How generated cars (CarDesign) sit on the chassis, in studs from the hull's
-- center. A stat's look steps up at each StatSteps level.
Tuning.CarLooks = {
	BodyBottom = -0.6,
	TrackHalf = Tuning.Chassis.TrackHalf,
	WheelbaseHalf = Tuning.Chassis.WheelbaseHalf,
	WheelRadius = Tuning.Chassis.WheelRadius,
	WheelY = Tuning.Chassis.MountY + Tuning.Chassis.SlideLow + Tuning.Chassis.SuspensionSag,
	WheelWidth = Tuning.Chassis.WheelWidth,
	StatSteps = { 5, 12, 20, 30 },
}

Tuning.Drive = {
	DriveTorque = 2000,
	BrakeTorque = 5000,
	CoastTorque = 150,
	ReverseFraction = 0.4, -- reverse top speed as a fraction of TopSpeed
	BrakeSpeed = 2, -- below this speed, brake turns into reverse
	MaxSteerAngle = 32,
	HighSpeedSteerFactor = 0.35, -- fraction of full lock left at top speed
	-- Steering is capped so a turn uses at most this fraction of the front
	-- tires' grip (Grip times gravity, as sideways acceleration).
	SteerGrip = 0.9,
	-- Flips wheel spin direction if the car drives backward on gas.
	SpinSign = -1,
}

Tuning.Air = {
	AngularAccel = 18, -- radians per second squared toward the target spin
	IdleDamping = 0.6, -- how fast spin bleeds off with no input
	TorquePerMass = 400, -- AirSpin max torque is this times car mass
	PitchScale = 1,
	YawScale = 1,
	RollScale = 1.2,
	InvertPitch = false,
}

Tuning.Jets = {
	RelightFuel = 0.25, -- fuel needed to start a new burn
}

-- A PlaneCar flying with its wings out (Glide). At Lift 0.02 a flat fall
-- slows to about 100 studs/s. At Camber 0.016 the wings hold it up at about
-- 110 studs/s, where it takes off, and above that it climbs.
Tuning.Glide = {
	Lift = 0.02,
	Side = 0.015,
	Drag = 0.05,
	MaxAccel = 300, -- about one and a half gravities
	Camber = 0.016,
	MaxCamber = 255, -- about 1.3 gravities, a gentle climb at full speed
	EngineTopSpeed = 250, -- the engine (jets with the wings out) fades out here
}

-- A PlaneCar's air control with its wings out (PlaneFlight): up and down
-- hold the nose this far from level, steering banks this far, and no input
-- flies level.
Tuning.PlaneFlight = {
	MaxPitch = math.rad(30),
	MaxBank = math.rad(35),
	Gain = 3, -- spin per radian off the held angle, per second
	YawShare = 0.5, -- of the car's turn rate, swinging the nose at full steer
}

-- A HeliCar with its rotor out (HeliFlight), and its air control (PlaneFlight):
-- it stays level, with a small lean into turns.
Tuning.HeliFlight = {
	UpSpeed = 40,
	DownSpeed = 25, -- under Toughness.HitThreshold, so a landing never hurts
	HoldGain = 2,
	SettleSpeed = 3, -- it starts holding its height once climbing slower than this
	ClimbGain = 4,
	MaxVertical = 120,
	Accel = 60,
	Brake = 80,
	Coast = 25,
	SideGrip = 200,
	ReverseFraction = Tuning.Drive.ReverseFraction,
	BrakeSpeed = Tuning.Drive.BrakeSpeed,
	MaxPitch = 0,
	MaxBank = math.rad(8),
	Gain = 3,
	YawShare = 0.4,
}

-- A PlaneCar's guns (Guns, ShotPath). Each hit takes ShotDamage of the car's
-- full toughness off the side it hit, run or not (ScoreService).
Tuning.Guns = {
	Rate = 5, -- shots a second, the two guns taking turns
	Slack = 0.75, -- the server takes a shot this much of a shot's time early
	Range = 400, -- studs
	HitRadius = 4, -- a shot passing this close to a car hits it
	ShotDamage = 0.1, -- ten hits wreck a car
	WreckBonus = 300, -- cash to the shooter whose shot wrecks a car, paid at once
	BountyGap = 20, -- seconds before wrecking the same player pays again
	TracerTime = 0.08, -- seconds a shot's streak shows
	HitSparks = 15,
}

-- The admin-only Frog Car. Built by CarBuilder with these stats, and the jet
-- button (Left Shift) triggers a jump instead of jets. Given via :frog command.
Tuning.FrogCar = {
	TopSpeed = 90,
	JetPower = 0, -- no jets; the jet button triggers a jump instead
	JetFuel = 1,
	FuelRecharge = 1,
	TurnRate = 3,
	Grip = 1.5,
	RollUnlocked = true,
	Toughness = 200,
	JumpPower = 100, -- upward velocity impulse in studs/second
	JumpCooldown = 1.0, -- seconds between jumps
}

-- What burning jets look like on each thruster (CarVisuals). Each list runs
-- by Jets look step (CarLooks.StatSteps), from none reached to all four.
Tuning.JetFlames = {
	FlameLength = { 3, 4.5, 6, 8, 11 }, -- studs the flame reaches behind the thruster
	FlameWidth = { 1, 1.15, 1.3, 1.5, 1.8 }, -- at the nozzle, times the thruster's width
	FlameRate = { 80, 100, 130, 160, 200 }, -- particles per second
	FlameLife = 0.2, -- seconds; the flame stays on the thruster as the car moves
	SmokeRate = { 4, 8, 14, 22, 32 }, -- smoke is left behind in the air as a trail
	SmokeSize = { 1.5, 2, 2.6, 3.4, 4.4 },
	SmokeLife = 1.6,
	SmokeColor = Color3.fromRGB(70, 70, 75),
	GlowRange = { 0, 4, 6, 8, 11 }, -- light around the thruster, 0 for none
	GlowBrightness = 2,
}

Tuning.Contact = {
	ProbeMargin = 0.6, -- extra ray length past the wheel radius
	AirDelay = 0.1,
	LandWheels = 2,
	-- A hit with glass (parts tagged Glass) this close round the hull is the
	-- glass's, and does no damage (CarSensor, ScoreService).
	GlassReach = 10,
}

-- Launch pads (CarController). A pad pushes only a car whose velocity points
-- at least this much along the pad (the cosine of the angle between them:
-- 0.65 is within about 50 degrees).
Tuning.Launch = {
	MinHeading = 0.65,
	AnyWayLeast = 2, -- studs a second across the ground before an any-way pad knows which way to throw
	AnyWayReach = 10, -- an any-way pad this far under the hull arms a run (CarSensor)
}

Tuning.Run = {
	ArmTime = 1, -- seconds after leaving a launch pad that lift off still starts a run
	StopSpeed = 4, -- a run off its wheels and slower than this for StopTime ends
	StopTime = 1,
	CleanUpY = 0.7, -- up vector Y at touchdown needed for a clean landing
	-- A flying car that moves farther than this in one step was moved, not
	-- flown, and its run ends there as a reset. Well above what jets and a
	-- network hitch can cover.
	TeleportDistance = 250,
}

-- Whether a run the server saw could have been flown (RunCheck). Picked from
-- real flights in Studio (FlightProbe, 2026-11-03): the hardest full burns
-- took about 63% of FuelMargin and FuelSlack, the worst drift 83% of its
-- limit (1400 studs/s with 67 ms between updates), and no hit gained energy
-- unless the game threw the car. Loosen these if a real run gets flagged.
Tuning.RunCheck = {
	Gravity = Tuning.World.Gravity,
	Window = 0.5, -- seconds the Fuel and Boost checks measure at a time
	-- An update whose velocity changed this much more than gravity and full
	-- jets explain is a hit.
	HitChange = 20,
	FuelMargin = 1.3, -- times the car's JetFuel
	FuelSlack = 1, -- seconds of jets on top
	MinJetPower = 50, -- a car with weaker jets (the Frog Car has none) is measured as if it had this
	BoostSlack = 2000, -- energy per unit mass a hit may add
	DriftWindow = 1, -- seconds
	DriftBase = 40, -- studs
	-- Studs of drift allowed per stud a second of top speed, per second of the
	-- longest gap between updates.
	DriftGapScale = 2,
	-- A rail carries a car at least GrindSpeed (Tuning.Grind.RideMinSpeed;
	-- keep them equal), so a stay on one rail may last its studs along at
	-- that speed, times GrindMargin, plus GrindSlack seconds.
	GrindSpeed = 40,
	GrindMargin = 1.25,
	GrindSlack = 0.5,
	-- Seconds after a launch pad, swing seat or rail last moved the car that
	-- its motion is the game's, not the driver's (ScoreService).
	ThrowGrace = 0.5,
}

-- Starting values, tuned by playtesting. A plain jump off the test ramp scores
-- about 440; two different tricks and a clean landing about 2100.
Tuning.Score = {
	AirtimePerSecond = 50,
	DistancePerStud = 0.25,
	HeightPerStud = 1,
	FlipPoints = 250,
	SpinPoints = 200, -- spins are the easiest trick to land
	RollPoints = 250,
	RepeatFalloff = 0.5, -- each repeat of a trick pays this times the last
	RepeatFloor = 0.1, -- repeats never drop below this fraction of full points
	ComboStep = 0.5, -- combo gained per different trick after the first
	ComboMax = 4,
	CleanMultiplier = 1.5,
	SmashPoints = 100, -- per part knocked off the car
	GrindPerSecond = 120, -- per second on a rail
	GapPoints = 500, -- per gap cleared, such as across the skate park's bowl
	SwingPoints = 300, -- coming down on a swing seat
	-- A run landing with a part tagged Helipad this far under the hull's
	-- middle counts the Helipad target (ScoreService).
	HelipadReach = 8,
	-- Smashing through a target during a run, by the target's kind (its Target
	-- attribute, PropService).
	TargetPoints = {
		Billboard = 500,
		["Water tower"] = 300,
		Helipad = 500, -- a run landing clean on a Downtown roof's helipad (ScoreService)
		Pool = 300, -- a run coming down in a Downtown roof's pool (ScoreService)
		["Mossy boulder"] = 200, -- crashing into one in Dino Valley's lagoon (Parks.Dino)
		Lagoon = 300, -- a run coming down in Dino Valley's lagoon (ScoreService)
		["Palm tree"] = 200,
		Lava = 300, -- coming down in lava (ScoreService)
		["T-Rex"] = 400, -- caught by the T-Rex in the air (ScoreService)
		["Wrecking ball"] = 300, -- smacked by one of Downtown's (ScoreService)
		Kaiju = 500, -- caught by Downtown's kaiju in the air (ScoreService)
		Spinosaurus = 300, -- caught by Dino Valley's Spinosaurus in the air (ScoreService)
		Dino = 200, -- crashing into a Dino Valley dino NPC (Parks.DinoHits)
		Zapped = 300, -- blasted by the kaiju's laser (ScoreService)
		-- Flung over the gravitron's rim, by how fast it spun (ScoreService)
		Gravitron = 200,
		["Gravitron Fast"] = 400,
		["Gravitron Ludicrous"] = 800,
		TNT = 100, -- thrown by a Scrapyard TNT barrel (ScoreService)
		["Hammer Alley"] = 200, -- off its kicker, having run the lane from the start (ScoreService)
		["Junk pile"] = 150, -- smashing into the pile past Hammer Alley's kicker (PropService)
		["Junk stack"] = 100, -- flying into a stack of crushed cars on the Scrapyard floor (PropService)
		-- Coming down in the Scrapyard's shredder, by how far the run flew
		-- (ScoreService, Shredder.target)
		Shredder = 200,
		["Long shred"] = 400,
		["Mega shred"] = 800,
	},
}

-- Surprise bonuses on a run's cash, never its score (Bonus). Lucky tiers are
-- rolled in this order; together they make about 1 run in 12 lucky.
Tuning.Bonus = {
	Cap = 10, -- lucky, golden booster, and clean streak multiplied, at most
	StreakStep = 0.1, -- +10% pay per clean landing in a row
	StreakMax = 5, -- so the streak pays at most +50%
	Lucky = {
		{ Name = "JACKPOT", Multiplier = 10, Chance = 1 / 200 },
		{ Name = "LUCKY", Multiplier = 3, Chance = 1 / 40 },
		{ Name = "LUCKY", Multiplier = 2, Chance = 1 / 12 - 1 / 40 - 1 / 200 },
	},
}

-- The golden booster (Golden, GoldenService, GoldenLook): one record launcher
-- at a time turns gold, and the first launch off it pays more.
Tuning.Golden = {
	FirstAfter = 60, -- seconds after the server starts
	Every = 180, -- seconds from one golden booster's start to the next
	Duration = 60, -- seconds it stays gold if nobody claims it
	Multiplier = 3,
	Icon = "⭐", -- on the timer chip (GoldenLook)
	-- LaunchRecords launcher ids. Not the Volcano Vent, whose launch is the
	-- eruption's timing, not the player's.
	Launchers = { "MainRamp", "SkyRamp", "MegaRamp", "MiddleRamp", "Overpass", "ScrapMountain" },
	Color = Color3.fromRGB(255, 196, 0),
	PillarHeight = 400, -- studs of light above the launcher, to find it from afar
	PillarWidth = 8,
	SparklePads = 6, -- pads that sparkle, at most
	TakenTime = 4, -- seconds "X grabbed the golden booster!" stays up
}

-- Coins on each launcher's flight path and a gem above it (Coins,
-- CoinService, CoinLook). Each player has their own: coins come back when
-- that player's run ends, a gem GemRespawn seconds after they take it.
Tuning.Coins = {
	-- LaunchRecords launcher ids. Not the Volcano Vent, whose throw is the
	-- eruption's, not a flight path players line up.
	Launchers = { "MainRamp", "SkyRamp", "MegaRamp", "MiddleRamp", "Overpass", "ScrapMountain" },
	HullLift = 3, -- studs the hull's middle rides above a pad's top
	FirstAt = 0.35, -- seconds past the lip of the first coin
	Gap = 0.25, -- seconds of flight between coins
	Max = 16, -- coins per launcher, at most
	GroundClear = 15, -- a coin this close above anything ends its launcher's line
	Radius = 10, -- studs from the hull's middle that grab a coin or gem
	CoinCash = 25, -- each, times the rebirth pay multiplier
	GemCash = 1500,
	GemAbove = 70, -- studs above the top of the flight path
	GemRespawn = 300, -- seconds
	CoinSize = 6,
	GemSize = 6,
	Spin = 3, -- radians per second
	CoinColor = Color3.fromRGB(255, 205, 50),
	GemColor = Color3.fromRGB(60, 230, 255),
	-- The obby pad chime, a little higher for each coin in a run.
	CoinSound = { Id = "rbxassetid://112485797063762", Pitch = 1, Volume = 0.5 },
	PitchStep = 0.04,
	PitchMax = 1.8,
	-- The car flashes CoinColor for a moment on each coin grabbed.
	FlashTransparency = 0.35, -- the flash's strongest, 1 is none
	FlashTime = 0.35, -- seconds to fade out
	-- The shop's cash register ding, until gems have a sound of their own.
	GemSound = { Id = "rbxassetid://18264787819", Pitch = 1.3, Volume = 0.8 },
}

-- The run card's "So close!" line (SoClose, CloseCall).
Tuning.SoClose = {
	BestWithin = 0.15, -- a run this close under the player's Best, out of 1
	RecordWithin = 0.15, -- a flight this close under a launcher record, out of 1
}

-- The NEW BEST banner when a run beats the player's Best (NewBest, NewBestFx).
Tuning.NewBest = {
	ShoutFrom = 2500, -- a new best this high also shows as a line for everyone else
	BannerTime = 3, -- seconds the banner stays before it fades
	LineTime = 4, -- seconds the line for everyone else stays
	ConfettiCount = 70,
	ConfettiFall = { 1.6, 2.8 }, -- seconds a piece takes to fall, quickest and slowest
	ConfettiSize = { 8, 16 }, -- pixels, smallest and biggest
	-- The obby's finish fanfare, until NEW BEST has a sound of its own.
	Sound = { Id = "rbxassetid://1839881844", Pitch = 1.1, Volume = 0.7 },
}

-- Grinding rails (Grind, GrindRide). A rail is a part tagged GrindRail.
Tuning.Grind = {
	GrindHeight = 1.6, -- the hull's center above the rail's, sitting on it
	CaptureRadius = 6, -- the hull this close to the grind line gets on
	HoldTolerance = 2, -- the server counts a hull this close as grinding
	MinAlign = 0.8, -- moving within about 37 degrees of the rail
	MinSpeed = 20, -- along the rail, to get on
	RideMinSpeed = 40, -- a car rides the rail at its speed getting on, held to these
	RideMaxSpeed = 160,
	Cooldown = 2, -- seconds before a rail can catch a car that just left it
	EndPop = 15, -- straight up off the end of a rail
	Hop = 40, -- straight up when jets hop the car off
	SlipSpeed = 35, -- sideways, falling off toward the marker's side, clear of the rail
	-- The balance bar runs from -1 to 1.
	ZoneHalf = 0.2,
	ZoneSpeed = 0.5,
	RetargetMin = 0.5, -- seconds between the zone picking a new spot
	RetargetMax = 1.5,
	Tip = 1.5, -- the marker tips away from the middle
	Wobble = 2, -- gust strength getting on
	WobbleGrowth = 0.15, -- gusts grow by this fraction per second on the rail
	GustTime = 0.25,
	SteerForce = 8,
	Damping = 3,
	Grace = 0.5, -- seconds outside the zone before slipping off
	StartGrace = 1.5, -- seconds after getting on before the zone moves, gusts blow, or the car can slip off
}

-- Giant swings (Swing, SwingRide, SwingService). A car on a seat sticks to
-- it, even upside down, and drives around on it; gas pumps it the way the
-- nose points, driving off an edge or jets get off it.
Tuning.Swing = {
	Gravity = Tuning.World.Gravity,
	Length = 70, -- pivot to the seat's top face; over the top takes about 191 studs/s at the bottom
	BaseAngle = 35, -- how high every swing keeps swinging by itself
	BaseDrive = 0.5,
	PumpAccel = 0.35, -- pumping in time goes over the top in about 10 seconds
	Damping = 0.02, -- slowly settles a swing back to BaseAngle once pumping stops
	MaxSpeed = 230, -- studs per second at the seat
	SeatWidth = 40,
	SeatDepth = 40,
	SeatThickness = 2,
	HoldHeight = 6, -- a hull this close above the seat's top face gets on
	CaptureUp = 0.5, -- and its up vector at least this much along the seat's
	-- Slow, so gas held through half a swing (about 2.3 s) takes the car
	-- most of the way across the seat instead of off it.
	DriveSpeed = 16,
	DriveAccel = 40,
	SteerRate = 2.5, -- radians per second of turn at DriveSpeed
	Hop = 40, -- off the seat's face when jets launch the car
	Cooldown = 1, -- seconds before a seat can catch the car that just left it
	SendRate = 15, -- times per second the rider's client and the server send the swing
	RiderTimeout = 0.5, -- seconds without word from the rider before the server lets go
	HoldSlack = 15, -- studs of leeway when the server checks a hull is on its seat
	Follow = 3, -- how fast a client pulls a swing it doesn't ride toward the server's
}

Tuning.Hud = {
	TrickPopupTime = 1.2, -- seconds a trick name stays on screen
	TrickPopScale = 1.8, -- a trick popup pops in this big and shrinks back
	TrickPopTime = 0.25, -- seconds to shrink back
	TrickFlyTime = 0.3, -- seconds to fly into the live score
	TrickFlyScale = 0.4, -- its size when it gets there
	-- The live score's text size and color at no combo tier, then at each of
	-- Juice.ScoreTiers (x2, x3, x4). At the last it also glows and wobbles.
	LiveSizes = { 34, 40, 46, 54 },
	LiveColors = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 196, 0),
		Color3.fromRGB(255, 120, 40),
		Color3.fromRGB(255, 80, 200),
	},
	LiveGrowTime = 0.2, -- seconds to grow to a new tier
	LiveGlowPulse = 0.35, -- seconds per glow pulse at the max combo
	LiveWobbleAngle = 3, -- degrees either way at the max combo
	LiveWobbleRate = 6, -- wobbles per second
	-- The grade stamped on screen when a run touches down (Juice.grade).
	Stamps = {
		Sloppy = { Text = "SLOPPY", Size = 40, Color = Color3.fromRGB(190, 165, 140) },
		Clean = { Text = "CLEAN", Size = 48, Color = Color3.fromRGB(120, 230, 120) },
		Perfect = { Text = "PERFECT!", Size = 64, Color = Color3.fromRGB(255, 196, 0) },
	},
	StampY = 0.62, -- out of the screen's height, over the car and clear of the run card
	CompactStampY = 0.8, -- on the phone layout: low, between the thumbs, clear of the short card
	StampFrom = 2.5, -- a stamp starts this big and slams down
	StampSlam = 0.12, -- seconds to slam down
	StampTilt = -8, -- degrees
	StampTime = 0.9, -- seconds it stays after the slam
	StampFade = 0.25,
	-- A run's pay flies from the run card into the cash counter as coins
	-- (Juice.flyCoins), and the counter ticks up as each lands.
	CoinSize = 26,
	CoinScatter = 50, -- pixels either way from the card's middle that coins start
	CoinStagger = 0.07, -- seconds between coins leaving
	CoinFlyTime = 0.45,
	CoinDingGap = 0.05, -- the cash ding plays at most this often
	-- A run paying Juice.RainFrom or more also rains coins down the screen.
	RainCoins = 30,
	RainCoinSize = 34,
	RainTime = 1.4, -- seconds a coin takes to fall, give or take a fifth
	RainSpread = 0.8, -- seconds over which the coins start falling
	TimerTapShow = 3, -- seconds a tapped timer chip shows its full line (TimerChip)
	-- Streaks racing out to the screen's edges at speed (SpeedLines, Juice.speedLines).
	SpeedLineCount = 28,
	SpeedLineInner = 0.55, -- they start this far out, as a share of half the screen's diagonal
	SpeedLineLength = 140, -- pixels, give or take 40%
	SpeedLineWidth = 2,
	SpeedLineSpeed = 2500, -- pixels per second outward, faster as they grow stronger
	SpeedLineOpacity = 0.5, -- at full strength, 1 is solid white
	SpeedLineFade = 8, -- how fast they follow the car's speed, higher is snappier
	ResultTime = 4, -- seconds the run card stays up after a run ends
	AgainWidth = 180, -- the AGAIN button at the bottom of the run card
	AgainHeight = 44,
	-- The short run card on the phone layout (Layout): its width, and how far
	-- below the top of the screen it starts, clear of the speed readout.
	CompactCardWidth = 260,
	CompactCardTop = 70,
	-- On the phone layout, the tutorial and upgrade prompts sit top middle,
	-- under the live score, this far down and this share of the screen wide.
	CompactPromptTop = 128,
	CompactPromptWidth = 0.45, -- clear of ROLL > on the Galaxy A06
	-- And the grind bar's top, under the live score, its marker above it.
	CompactGrindTop = 136,
	LuckyTime = 6, -- seconds a lucky run's card stays up
	JackpotFrom = 10, -- a lucky tier this big also shows across the screen
	StreakLostFrom = 2, -- the card says a clean streak this long was lost
	-- The server's card replaces the client's. If the server's comes first, a
	-- client card this many seconds later is dropped instead of covering it.
	OfficialHold = 1,
	ImpactTime = 3, -- seconds the hardest recent hit stays on screen
	CashEarnedTime = 3, -- seconds the "+N" under the cash stays on screen
	-- How the run card names a target, if not "<kind> smash".
	TargetLabels = {
		Lava = "Lava splash",
		["T-Rex"] = "T-Rex snack",
		["Wrecking ball"] = "Wrecking ball",
		Kaiju = "Kaiju snack",
		Spinosaurus = "Spino snack",
		Zapped = "Zapped",
		TNT = "TNT blast",
		["Hammer Alley"] = "Hammer Alley",
		["Junk pile"] = "Junk pile",
		["Junk stack"] = "Junk stack",
		Shredder = "Shredded",
		["Long shred"] = "Long shred",
		["Mega shred"] = "Mega shred",
		Helipad = "Helipad landing",
		Pool = "Pool splash",
		Lagoon = "Lagoon splash",
	},
}

-- Each park's turning name sign (ParkBuilder, ParkSigns). Outside Tuning.Map
-- so changing it doesn't mark frozen parks as out of date.
Tuning.ParkSign = {
	SpinSpeed = 15, -- degrees per second
	Width = 60,
	Height = 16,
	Thickness = 2,
	CenterHeight = 30, -- center of the board above the ground, clear of cars
	PostWidth = 3,
	PixelsPerStud = 16,
}

-- Sounds the menus play, only for the player using them (UiStyle).
Tuning.MenuSounds = {
	Open = { Id = "rbxassetid://12222200", Pitch = 1.1, Volume = 0.5 }, -- swoosh
	Close = { Id = "rbxassetid://12222200", Pitch = 0.8, Volume = 0.4 },
	Click = { Id = "rbxassetid://9119717523", Pitch = 1.2, Volume = 0.5 },
	Buy = { Id = "rbxassetid://18264787819", Pitch = 1, Volume = 0.6 }, -- cash register ding
	Denied = { Id = "rbxassetid://87519554692663", Pitch = 1, Volume = 0.5 }, -- can't press or afford
}

-- Sounds a car makes, played on each client. Engine and Jet loop; Pitch and
-- Volume here are the starting point that speed, gas, and distance adjust.
-- A wreck plays one of Wreck at random. Hit is the driver's own hard hits.
Tuning.CarSounds = {
	Engine = { Id = "rbxassetid://5830439961", Pitch = 1, Volume = 0.5 }, -- car engine loop, 11.6 s
	-- Rocket thruster loop. The file has about 25 ms of silence at its start
	-- and 30 ms at its end, a gap each time round, so it loops from LoopStart
	-- to LoopEnd seconds. Its seam still clicks, so two copies crossfade and
	-- each is silent for SeamQuiet seconds of the file either side of it.
	Jet = {
		Id = "rbxassetid://558246436",
		Pitch = 1.5,
		Volume = 0.5,
		LoopStart = 0.05,
		LoopEnd = 2.02,
		SeamQuiet = 0.15,
	},
	Wreck = {
		{ Id = "rbxassetid://125317016080932", Pitch = 1, Volume = 0.8 }, -- heavy vehicle impact
		{ Id = "rbxassetid://73575488399847", Pitch = 1, Volume = 0.8 }, -- van smash
	},
	-- Metal impacts and rattles. The file is silent for its first 0.23 s, so
	-- it plays from Start.
	Hit = { Id = "rbxassetid://9116684884", Pitch = 1, Volume = 0.5, Start = 0.2 },
}

-- How the engine loop follows the car (EngineSound). Pitches multiply
-- CarSounds.Engine.Pitch and volumes multiply CarSounds.Engine.Volume.
Tuning.EngineSound = {
	IdlePitch = 0.8,
	TopPitch = 1.8, -- at the car's top speed
	GasPitch = 0.15, -- extra rev at full gas
	IdleVolume = 0.6,
	TopVolume = 1,
	OthersPitch = 0.9, -- other players' cars sound a little lower
	OthersVolume = 0.3, -- and much quieter
	PitchRate = 3, -- pitch change per second as the engine glides to its target
	VolumeRate = 2, -- volume change per second
	JetFadeRate = 6, -- the jet loop's volume change per second as the jets light or go out
	-- Other players' cars are silent from Reach studs out and fade in to full
	-- at OthersFullDistance (Linear roll off). Only the MaxOthers closest play.
	Reach = 150,
	OthersFullDistance = 10,
	MaxOthers = 4,
	-- Your own car stays full volume this far from the camera, fading out by OwnReach.
	OwnFullDistance = 100,
	OwnReach = 400,
	-- Another car is on the ground when a ray this long from the hull's
	-- center, along the car's down, hits something.
	GroundProbe = 5,
	-- The engine sound setting in the CONTROLS panel; the first is the default.
	-- It scales every car's engine and jet loops, replays too.
	Settings = {
		{ Name = "On", Volume = 1 },
		{ Name = "Low", Volume = 0.35 },
		{ Name = "Off", Volume = 0 },
	},
}

-- The driver's thud on hard hits and the wreck crunch (CrashSound).
Tuning.CrashSound = {
	HitFrom = 45, -- body hits this hard thud (landings on the wheels never do)
	HitFull = 130, -- and this hard at full volume
	HitMinVolume = 0.4, -- the softest thud, a fraction of CarSounds.Hit.Volume
	HitGap = 0.6, -- seconds after a thud before the next, so one crash thuds once
	-- Seconds after the driver's client sets the car's speed itself (a launch
	-- pad, a push, a frog jump) or lets go of it on a rail or swing, when a
	-- jolt is that and not a hit.
	PushGrace = 0.3,
	-- Everyone hears a wreck at full volume this close, fading out by WreckReach.
	WreckFullDistance = 30,
	WreckReach = 300,
}

-- Sounds the obby plays, only for the player who reached the pad.
Tuning.ObbySounds = {
	Pad = { Id = "rbxassetid://112485797063762", Pitch = 1, Volume = 0.6 }, -- level up chime
	Finish = { Id = "rbxassetid://1839881844", Pitch = 1, Volume = 0.7 }, -- Spinning Around (b), APM
}

Tuning.Righting = {
	StartUpY = 0.5, -- lying with no wheels down and tipped past this starts righting
	EndUpY = 0.95, -- righting stops here, or when LandWheels wheels touch
	LandWheels = 2,
	GroundProbe = 3.5, -- ground within this far below the hull counts as lying
	Rate = 4, -- radians per second
	SlowAngle = math.rad(30), -- eases off inside this angle of upright
	TubeExit = 2, -- seconds after leaving a tube's pull that a tipped car in the air rights itself
	-- Needs to beat the car's weight lifting it off its side (about gravity
	-- times half the hull width per unit mass), so well above air control.
	TorquePerMass = 1200,
}

-- Hits are measured as a sudden change in the car's velocity, in studs per
-- second (Impact). Measured in playtests: wheel landings 31 to 79, roof 64,
-- nose 74, a hard side hit 93, gentle bumps under 20. Only body hits during a
-- run do damage (Toughness).
Tuning.Toughness = {
	ShowImpact = 20, -- hits at least this hard show on the HUD and in Output
	HitThreshold = 30, -- body hits up to this do nothing
	DamagePerSpeed = 1, -- toughness lost per stud per second over HitThreshold
	BreakDamage = 20, -- every this much damage to one slot breaks a part there
	WreckSmashes = 8, -- a wreck knocks off every part but pays Smash points for at most this many
	BreakPop = 20, -- broken parts fly off the car this fast, studs per second
	PartLifetime = 5, -- seconds a broken part lies around before it is removed
	WreckSparks = 120, -- sparks in the burst when a car wrecks
	WreckBeat = 1, -- seconds a wreck stays on screen before the fresh car appears
	-- Lava burns all of a car's toughness in this many seconds, breaking
	-- parts as it goes, then the car wrecks. Run or not.
	LavaBurnTime = 3,
	LavaFireSize = 10, -- the fire on a burning car (CarVisuals)
	-- A car still counts as burning this long after it last touched lava,
	-- so a bounce does not put its fire out, and it can pass the boulders
	-- at the lake's edge on its way out. It only takes damage on the lava.
	LavaFireHold = 0.5,
	-- Smashing through a boulder faster than its BreakSpeed costs this much
	-- toughness per stud per second over it, run or not.
	BoulderDamagePerSpeed = 1,
}

-- Knockable props, like the distance boards. They never touch cars.
Tuning.Props = {
	HitRadius = 4, -- a car's hull center passing this close to a prop knocks it
	CarSpeedShare = 0.5, -- a knocked prop flies off at this fraction of the car's velocity
	Pop = 25, -- plus this much straight up, studs per second
	Spin = 6, -- tumble rate tipping it away from the car, radians per second
	ResetTime = 2.5, -- seconds until a knocked prop is back in place
	-- Props in a Model with Shatter set all fly when one is hit, each also
	-- thrown this fast out from the hit, studs per second.
	ShatterBurst = 40,
	-- A Shatter model with a BurstSound attribute plays that sound from here
	-- where it was hit, heard within Near studs and fading out by Far
	-- (PropSounds). All Pro Sound Effects.
	BurstSounds = {
		Junk = { Id = "rbxassetid://9118064969", Pitch = 0.8, Volume = 1 }, -- rattling, banging metal cart
	},
	BurstNear = 40,
	BurstFar = 300,
	-- A car faster than a boulder's BreakSpeed is let through boulders
	-- within LookAhead seconds of its speed plus Margin studs, until Hold
	-- seconds after it was last (CarController).
	Boulders = { LookAhead = 0.25, Margin = 20, Hold = 1 },
}

Tuning.Reset = {
	-- Where a reset or wreck puts the car: RespawnCFrame on the last launch
	-- pad it touched, in lanes this far apart so cars do not land on each other.
	RespawnLanes = 4,
	RespawnLaneSpacing = 12,
	RequestGap = 1, -- the server ignores reset requests closer together than this
	RetryTime = 2, -- the client asks again if no new car arrived after this
	-- While a respawn swaps cars, the client holds the camera and HUD this long
	-- waiting for the new one before giving up on driving.
	RespawnWait = 1,
	StuckUpY = 0.3, -- up vector Y below this counts as on its roof or side
	StuckSpeed = 4,
	StuckTime = 2.5,
	-- Before its first launch pad a car respawns where it was built, so lava
	-- within this far of that spot does not burn it, or a wreck would only
	-- bring it back into the lava.
	LavaSpawnClear = 40,
}

Tuning.Input = {
	StickDeadzone = 0.15,
	TriggerDeadzone = 0.05,
}

-- The show around moments that already happen (Juice). Feel only.
Tuning.Juice = {
	GoldFrom = 300, -- a trick paying this many points pops gold
	RainbowFrom = 500, -- and this many, rainbow
	PerfectUpY = 0.95, -- a clean landing this upright is stamped PERFECT (clean is Run.CleanUpY)
	DingSemitones = 2, -- the combo ding rises this much per combo step, an octave by x4
	ScoreTiers = { 2, 3, 4 }, -- the live score grows and changes color at these combos
	LinesFrom = 0.6, -- speed lines fade in from this much of Camera.FovFullSpeed
	JetLines = 0.5, -- and show at least this strong while the jets burn
	ShakeFrom = 0.9, -- and the camera shakes a little from this much
	CashPerCoin = 250, -- coins flying into the cash counter, one per this much paid
	MaxCoins = 12,
	RainFrom = 5000, -- a run paying this much rains cash
	RollRate = 12, -- the live score rolls this fast toward the real one, higher is snappier
	RollSnap = 1, -- and jumps the last this many points
	-- Hit-stop on a PERFECT landing, camera only (ChaseCamera).
	StopHold = 0.08, -- seconds the camera holds still while the car moves on
	StopCatch = 0.1, -- seconds it takes to catch back up
	PunchFov = 8, -- degrees the zoom punches in after the hold
	PunchTime = 0.25, -- seconds in and back out
}

-- Sounds for the show (Juice), played on the driver's client only. The ding
-- reuses the obby pad chime; Ding's Pitch is at no combo, and each combo step
-- raises it (Juice.DingSemitones). An empty Id stays silent.
Tuning.JuiceSounds = {
	Ding = { Id = "rbxassetid://112485797063762", Pitch = 1, Volume = 0.4 },
	Thump = { Id = "", Pitch = 1, Volume = 0.8 }, -- bass thump under a landing stamp
	Cash = { Id = "rbxassetid://18264787819", Pitch = 1.2, Volume = 0.35 }, -- menu Buy ding, per coin landing
	Wind = { Id = "", Pitch = 1, Volume = 0.6 }, -- loop, swells with the speed lines; Volume at full
}

Tuning.Camera = {
	Distance = 22,
	Height = 6,
	FocusHeight = 2,
	TurnSharpness = 6, -- higher follows the car's heading faster
	FollowVelocityAbove = 20, -- in the air, look along travel above this speed
	MaxPitch = 0.6, -- limits how far above or below the car the camera swings
	Fov = 70,
	FovBoost = 20,
	FovFullSpeed = 300, -- speed where the FOV boost is fully applied
	-- A slight shake near FovFullSpeed (Juice.topShake).
	TopShake = 0.12, -- studs either way at full strength
	TopShakeRate = 14, -- how quickly it wobbles
}

-- Watching the last run again (ReplayTape, ReplayRecorder).
Tuning.Replay = {
	LeadIn = 1.5, -- seconds of the clip before liftoff
	Tail = 2, -- seconds of the clip after the run ends
	MaxLength = 60, -- longest clip in seconds, keeping the end; also how much the tape keeps
	MinAirtime = 2, -- seconds from liftoff a run lasts to get a clip
	Keep = 5, -- how many of the latest clips the player can pick from
	-- Where the camera starts (ReplayPlayer), then the player circles it
	-- round the ghost car (ReplayCamera, ReplayOrbit).
	CameraDistance = 42, -- studs from the ghost car
	CameraPitch = 17, -- degrees above level
	CameraAngle = 35, -- degrees round from side on toward behind the way the run went
	MinPitch = 5, -- degrees; lower would put the camera under the ground
	MaxPitch = 80,
	MinDistance = 12,
	MaxDistance = 200,
	MouseTurn = 0.008, -- radians per pixel dragged
	TouchTurn = 0.01, -- radians per pixel dragged
	StickTurn = 3, -- radians per second with the right stick all the way over
	WheelZoom = 0.85, -- distance times this per wheel notch toward the screen
	StreamSpacing = 256, -- studs between the places along a replay's path asked to stream in
	StreamRefresh = 1, -- seconds between asking again for the map round the ghost car
	StreamAhead = 1, -- replay seconds ahead of the ghost car also asked for
	-- Studs a creature is drawn from where the replay has it past which it
	-- jumps there instead of gliding, as a replay starts or scrubs (KaijuLook,
	-- TRexLook, RaptorLook, PteroLook).
	Jump = 50,
	EndHold = 1, -- seconds the last frame holds before the replay closes
	Speeds = { 1, 0.5, 0.25 }, -- what the speed button steps through (ReplayControls)
	-- The ghost's engine, jets, and wreck crunch play at this pitch (ReplaySounds),
	-- times the replay's speed.
	SoundPitch = 0.8,
	-- Parts breaking off the ghost car (ReplayDebris). They are thrown like
	-- real ones (Tuning.Toughness BreakPop) and gone after PartLifetime.
	DebrisStep = 1 / 30, -- seconds between the points of a broken part's path
	DebrisSpin = 8, -- radians per second a broken part tumbles
	DebrisBounce = 0.35, -- share of its speed into a surface a part bounces back with
	DebrisFriction = 0.15, -- share of its speed along a surface a part loses each bounce
	DebrisRest = 4, -- studs per second below which a bouncing part stops
	-- The ghost's wheels come off when its last part does, as in a wreck, and
	-- roll where they land.
	RollFriction = 0.01, -- share of its speed a rolling wheel loses each DebrisStep
	RollUpright = 0.25, -- share of the way a landed wheel turns up onto its tread each DebrisStep
	RollGround = 0.7, -- how level a surface must be to roll on (1 is flat)
}

Tuning.TestPark = {
	-- Ground rectangle, tiled because a part is at most 2048 studs on a side.
	-- Jets can carry a run well past 4000 studs from the lip.
	GroundBackZ = 900, -- edge behind the spawn
	GroundFrontZ = -7100, -- far edge past the ramp
	GroundHalfWidth = 3000,
	GroundTile = 2048,
	-- Curved wall around the ground's edge: flat, vertical at the edge, then on
	-- to WallEndAngle degrees so the top leans back over the ground. Past 90 a
	-- car leaving the lip heads back inside instead of straight up.
	WallRadius = 60,
	WallEndAngle = 120,
	WallSteps = 13,
	WallThickness = 2,
	WallCornerRadius = 200, -- corner sweep radius, to where the curve starts
	WallCornerSlices = 12,
	-- A tinted glass pane standing on the wall's top edge, Height above the
	-- ground, so cars can't fly off the map. The Scrapyard's wall has one too.
	Glass = {
		Height = 1000,
		Thickness = 2,
		Color = Color3.fromRGB(120, 190, 235),
		Transparency = 0.6,
		-- Each client hides the panes (EdgeGlassLook) and shows a NearSize
		-- disc of glass on the closest pane once the player is within
		-- NearDistance of it, fading in to Transparency as they get closer.
		NearDistance = 20,
		NearSize = 30,
		-- A car hitting the glass sets off a red forcefield burst that spreads
		-- from the point of impact (ForcefieldHit, ForcefieldBurst). Strength
		-- is the hit's sudden change in speed (Tuning.Toughness); MinStrength
		-- matches ShowImpact, the softest hit CarSensor reports as glassHit.
		Burst = {
			MinStrength = 20,
			FullStrength = 150,
			MinRadius = 10,
			MaxRadius = 40,
			MinOpacity = 0.3, -- how solid the burst starts, 0 to 1
			MaxOpacity = 0.9,
			Time = 1.75, -- seconds for the first ring to spread out and fade away
			-- Rings ripple out one after another, RingGap seconds apart, each
			-- a little smaller and fainter than the one before.
			Rings = 3,
			RingGap = 0.2,
			RingWidth = 2, -- studs across each ring as it starts; it thins as it spreads
			RingGlow = 2, -- how brightly the rings glow (their SurfaceGui's Brightness)
			CoreTime = 0.4, -- seconds the bright flash at the point of impact lasts
			Color = Color3.fromRGB(255, 40, 40),
			Cooldown = 0.3, -- seconds before the same car sets off another
			Reach = 20, -- studs from the car to the glass it hit
		},
	},
	RunwayWidth = 60,
	SpawnZ = 700,
	SpawnHeight = 2.6,
	SpawnLanes = 5,
	SpawnLaneSpacing = 12,
	-- Resets and wrecks put the car here, at the back end of the runway, just
	-- ahead of the spawn lanes so a respawn never lands on a parked car.
	RespawnZ = 680,
	RampStartZ = 200,
	RampWidth = 40,
	RampThickness = 2,
	RampPlanks = 12,
	RampPlankLength = 10,
	RampStartAngle = 3,
	RampEndAngle = 35,
	PadPlanks = 4, -- the last planks of the ramp push the car to LaunchSpeed
	LaunchSpeed = 300,
	BoardSpacing = 100,
	BoardCount = 50,
	BoardX = 70,
	BoardWidth = 40,
	BoardHeight = 20,
}

-- The map seen from above (MapLayout). The hub is the saved test park's back
-- end around the spawn and runway; the long jump's landing field runs on down
-- the middle and stays clear. Parks sit to either side. ParkService warns at
-- startup if areas come closer than Gap or leave Bounds, which is the test
-- park ground inside its edge wall.
Tuning.Map = {
	FloorTop = 0.1, -- park floors sit just above the grass, so the two never flicker
	Gap = 100,
	Bounds = { MinX = -2900, MaxX = 2900, MinZ = -7000, MaxZ = 800 },
	Areas = {
		{
			Id = "Hub",
			Name = "Hub",
			Kind = "Hub",
			X = 0,
			Z = 400,
			Width = 800,
			Depth = 800,
			ArriveX = 0,
			ArriveZ = 680, -- the hub launcher's respawn point, clear of the spawn lanes
			Heading = 0,
		},
		{
			Id = "LongJump",
			Name = "Long Jump",
			Kind = "Open",
			X = 0,
			Z = -3000,
			Width = 1000,
			Depth = 5800,
			ArriveX = 0,
			ArriveZ = -200,
			Heading = 0,
		},
		{
			Id = "Skate",
			Name = "Skate Park",
			Kind = "Park",
			X = 1800,
			Z = -100,
			Width = 2000,
			Depth = 1800,
			ArriveX = 1500,
			ArriveZ = 700,
			Heading = 0,
		},
		{
			Id = "Corkscrew",
			Name = "Corkscrew",
			Kind = "Park",
			X = -1700,
			Z = -1300,
			Width = 2000,
			Depth = 4000,
			ArriveX = -820,
			ArriveZ = 650,
			Heading = 0,
		},
		{
			Id = "City",
			Name = "Downtown",
			Kind = "Park",
			X = 1750,
			Z = -3000,
			Width = 2100,
			Depth = 3600,
			ArriveX = 1750,
			ArriveZ = -1300,
			Heading = 0,
		},
		{
			Id = "Dino",
			Name = "Dino Valley",
			Kind = "Park",
			X = -1750,
			Z = -4650,
			Width = 2300,
			Depth = 2500,
			ArriveX = -2800,
			ArriveZ = -3490, -- behind the brontosaurus's tail, facing up it
			Heading = -42,
			-- The lagoon, behind the volcano out to the map's south edge
			-- (Tuning.Dino.Lagoon).
			Annex = { X = -1750, Z = -6450, Width = 2300, Depth = 1100 },
		},
		{
			Id = "Silo",
			Name = "Missile Silo",
			Kind = "Park",
			X = 1750,
			Z = -5400,
			Width = 1200,
			Depth = 900,
			ArriveX = 1840, -- straight on to the bridge
			ArriveZ = -4960,
			Heading = 0,
		},
		{
			Id = "Plant",
			Name = "Nuclear Plant",
			Kind = "Park",
			X = 1750,
			Z = -6450,
			Width = 1900,
			Depth = 900,
			ArriveX = 1430, -- facing the gap between the two towers
			ArriveZ = -6030,
			Heading = 0,
		},
		{
			Id = "Scrapyard",
			Name = "Scrapyard",
			Kind = "Park",
			X = 3600, -- past the east edge wall, on its own lot (Lots)
			Z = -100,
			Width = 1200,
			Depth = 1400,
			ArriveX = 3160, -- just in through the gate, facing into the yard
			ArriveZ = -100,
			Heading = -90,
		},
	},
	-- Ground built outside Bounds, each park's own floor. A park may sit on
	-- one of these instead of inside Bounds.
	Lots = {
		{ MinX = 3000, MaxX = 4200, MinZ = -800, MaxZ = 600 }, -- the Scrapyard
	},
}

-- The Scrapyard (ServerScriptService.Parks.Scrapyard): a junkyard on its own
-- lot past the east edge wall, walled all round like the map, with a gate
-- through both walls facing the Skate Park.
Tuning.Scrapyard = {
	EdgeX = Tuning.TestPark.GroundHalfWidth, -- the map's east edge, where the edge wall stands
	GateZ = -100, -- the gate's middle, across from the Skate Park
	GateWidth = 140,
	-- The yard's wall: the same curve as the edge wall, in rusty metal.
	Wall = {
		Radius = 60,
		EndAngle = 120,
		Steps = 13,
		Thickness = 2,
		CornerRadius = 120,
		CornerSlices = 10,
	},
	WallColor = Color3.fromRGB(122, 74, 46),
	FloorColor = Color3.fromRGB(104, 92, 76),
	-- A post each side of the gate, across both walls, closing off the space
	-- between their backs, and a beam across the top.
	PostWidth = 16,
	PostHeight = 110,
	BeamHeight = 10,
	PostColor = Color3.fromRGB(70, 60, 54),
	-- The car crusher (Parks.ScrapyardCrusher, Crusher, CrusherLook), big
	-- enough for a crowd. Fill seconds after a car stops on its bed, every car
	-- on it is held while the head slams down and crushes it, slower for
	-- tougher cars, then it wrecks and comes back RespawnBack in front of the
	-- bed, facing it.
	Crusher = {
		X = 100, -- the bed's middle, from the yard's middle
		Z = -420,
		Turn = -90, -- degrees; the way cars drive in, as an area's Heading
		BedWidth = 60, -- about 4 cars across
		BedLength = 80, -- and 4 deep
		BedHeight = 0.6, -- the bed's top above the floor
		CatchHeight = 10,
		CatchSpeed = 25, -- a hull slower than this on the bed is caught
		TopHeight = 40,
		ContactHeight = 9,
		FlatHeight = 1.5,
		Close = 0.6,
		Hold = 0.8,
		Open = 3,
		CrushBase = 1.5, -- seconds, plus CrushPerToughness for each point of the car's Toughness
		CrushPerToughness = 0.02,
		CrushMax = 8,
		TonsPerSecond = 20,
		PayPerTon = 3, -- cash for a crush (ScrapPay), at most once every PayGap seconds
		PayGap = 60,
		MinSquash = 0.15,
		Fill = 3,
		HeadThickness = 8,
		ColumnWidth = 8,
		FrameHeight = 60, -- the top beam's underside above the bed
		BeamDepth = 10,
		PistonWidth = 8,
		RespawnBack = 90,
		-- Where the driver's camera watches from while their car is crushed
		-- (CrusherCamera): Side out from the bed's middle, between the
		-- columns, Up above it, and Along toward the open end, looking at
		-- Focus above its middle.
		Watch = { Side = 90, Up = 30, Along = 12, Focus = 3, Sharpness = 4 },
		SteelColor = Color3.fromRGB(64, 66, 72),
		HeadColor = Color3.fromRGB(214, 160, 30),
	},
	-- Hammer Alley (HammerAlley, Hammers, Parks.ScrapyardAlley,
	-- HammerAlleyLook): a walled lane of giant hammers from X, Z (from the
	-- yard's middle) heading Turn (as an area's Heading), ending in a kicker.
	-- Each hammer hit costs HitDamage toughness, so tougher cars get further;
	-- wrecks and resets in the lane come back to its start.
	Alley = {
		X = 350,
		Z = 500,
		Turn = 0,
		Length = 560,
		Width = 40,
		WallHeight = 10,
		WallThickness = 3,
		Reach = 3, -- a hull's middle this much past a hammer's head is hit
		Cooldown = 0.8, -- seconds after a knock before the driver's game lets another push
		HitDamage = 25,
		HitPay = 20, -- cash for a hammer hit, at most once every HitPayGap seconds
		HitPayGap = 5,
		StartZone = 60, -- a car this far into the lane has started it, for the kicker run's Hammer Alley target
		Swing = {
			Height = 56,
			Length = 50,
			Amplitude = 65,
			Period = 2.4,
			HeadSize = 12,
			HeadLength = 18,
			SideKick = 90,
			Lift = 40,
		},
		Slam = {
			Height = 12,
			Length = 36,
			PivotOut = 4,
			Period = 2.8,
			Slam = 0.2,
			Hold = 0.4,
			Rise = 0.9,
			HeadSize = 14,
			HeadLength = 16,
			Up = 30,
			Back = 70,
		},
		-- At is studs from the lane's start; Side is which wall a slam hammer
		-- stands by (-1 left, 1 right) or which way a swing starts.
		Hammers = {
			{ Kind = "Swing", At = 50, Side = 1, Phase = 0 },
			{ Kind = "Slam", At = 90, Side = -1, Phase = 0.62 },
			{ Kind = "Swing", At = 130, Side = -1, Phase = 0.24 },
			{ Kind = "Slam", At = 170, Side = 1, Phase = 0.86 },
			{ Kind = "Slam", At = 210, Side = -1, Phase = 0.48 },
			{ Kind = "Swing", At = 250, Side = 1, Phase = 0.1 },
			{ Kind = "Slam", At = 290, Side = 1, Phase = 0.72 },
			{ Kind = "Swing", At = 330, Side = -1, Phase = 0.34 },
			{ Kind = "Slam", At = 370, Side = -1, Phase = 0.96 },
			{ Kind = "Slam", At = 410, Side = 1, Phase = 0.58 },
			{ Kind = "Swing", At = 450, Side = 1, Phase = 0.2 },
			{ Kind = "Slam", At = 490, Side = -1, Phase = 0.82 },
			{ Kind = "Swing", At = 530, Side = -1, Phase = 0.44 },
		},
		-- The kicker at the lane's end: every plank a booster.
		Kicker = { Radius = 80, Angle = 35, Steps = 8, LaunchSpeed = 180, PayScale = 1 },
		RespawnBack = 30, -- wrecks and resets come back this far before the start
		-- The junk pile the kicker throws cars into (Junk.mound), its middle At
		-- studs from the lane's start. Its pieces are knocked flying (PropService)
		-- a Sector at a time, paying a Junk pile target on the run for each.
		Pile = {
			At = 850, -- where a car off the kicker comes down, with no jets
			RadiusAcross = 38,
			RadiusAlong = 60,
			Height = 20,
			Pieces = 120,
			Sectors = 1, -- the whole pile bursts at once, one target a landing
			Kinds = { "Car", "Car", "Tire", "Drum", "Panel" },
			Seed = 5,
			ResetTime = 6,
		},
		Server = { Lag = 0.5, Slack = 4, HitGrace = 0.4, Kick = 20, Cooldown = 1 },
		SteelColor = Color3.fromRGB(64, 66, 72),
		WallColor = Color3.fromRGB(150, 120, 90),
		HeadColor = Color3.fromRGB(200, 40, 30),
		SignColor = Color3.fromRGB(255, 196, 0),
	},
	-- The TNT barrel field (Tnt, Parks.ScrapyardTnt, TntBoom), its middle at
	-- X, Z from the yard's middle. A car touching a barrel blows it up: every
	-- car within BlastRadius is thrown (ScoreService, like the kaiju's laser,
	-- arming a run with a TNT target) and loses BlastDamage toughness, barrels
	-- within ChainRadius go off ChainDelay later, and each comes back after
	-- Respawn seconds.
	Tnt = {
		X = -150,
		Z = 350,
		Width = 360,
		Depth = 240,
		Spacing = 45,
		Jitter = 12,
		Seed = 7,
		Radius = 3,
		Height = 7,
		Trigger = 5, -- the hull's middle this far past a barrel's side sets it off
		BlastRadius = 30,
		Up = 160,
		Out = 70,
		MinShare = 0.5,
		ChainRadius = 42,
		ChainDelay = 0.3,
		Respawn = 10,
		BlastDamage = 10,
		-- A blast starts a scoring run at most once every RunGap seconds, paying
		-- PayScale of its cash; between, it only throws the car.
		RunGap = 15,
		PayScale = 0.5,
		Grace = 0.5, -- no hit is measured this long after a throw, while it reaches the driver
		BarrelColor = Color3.fromRGB(200, 30, 25),
		BandColor = Color3.fromRGB(255, 196, 0),
		-- Each blast's little mushroom cloud, like the silo missile's
		-- (Silo.Blast, MushroomCloud) at about a quarter the size and quicker.
		Cloud = {
			Radius = 30,
			Rise = 1.2,
			Stem = { Puffs = 5, Height = 40, Radius = 5 },
			Cap = { Puffs = 9, Height = 45, Reach = 18, Radius = 9, Crown = 4, CrownReach = 9, CrownRise = 8 },
			Base = { Puffs = 6, Reach = 14, Radius = 6 },
			Fire = Color3.fromRGB(255, 160, 40),
			Smoke = Color3.fromRGB(72, 62, 56),
			Cool = 1.5,
			Hold = 2.5,
			Fade = 2,
			FlashTime = 0.3,
			Ring = 0.6,
			RingReach = 2,
			ShakeReach = 200,
			ShakeMax = 1,
			ShakeTime = 0.6,
		},
	},
	-- Loose junk (Junk, Pieces.JunkPieces): each kind's size, and the faded
	-- paints a crushed car, panel, or drum is given.
	Junk = {
		Car = Vector3.new(7, 2.5, 12), -- a crushed car, flat
		Panel = Vector3.new(6, 0.6, 8),
		Tire = Vector3.new(1.6, 4, 4), -- a cylinder, its axis along X
		Drum = Vector3.new(5, 3.4, 3.4), -- a cylinder, stood on end
		Paints = {
			Color3.fromRGB(140, 60, 50),
			Color3.fromRGB(70, 90, 120),
			Color3.fromRGB(120, 115, 60),
			Color3.fromRGB(90, 110, 85),
			Color3.fromRGB(150, 150, 145),
			Color3.fromRGB(110, 70, 45),
		},
		TireColor = Color3.fromRGB(28, 28, 30),
	},
	-- Stacks of crushed cars on the open floor (Parks.ScrapyardStacks,
	-- Junk.stack). Up to Count spots, Gap apart, inside Area and clear of
	-- KeepOut, both in studs from the yard's middle (Scatter). Each stack
	-- bursts all at once when a car hits it, with a crash (PropService), and
	-- is a Junk stack target smashed in the air on a run.
	Stacks = {
		Count = 24,
		Gap = 70,
		Seed = 13,
		Area = { MinX = -480, MaxX = 480, MinZ = -580, MaxZ = 580 }, -- inside the junk along the walls (Dressing)
		KeepOut = {
			{ AX = -600, AZ = 0, BX = -380, BZ = 0, Radius = 90 }, -- the gate and the teleport stop
			{ AX = -200, AZ = -560, BX = -200, BZ = 60, Radius = 130 }, -- Scrap Mountain and its signs
			{ AX = 110, AZ = -16, BX = 110, BZ = 180, Radius = 50 }, -- the magnet crane's pad and tower
			{ AX = -330, AZ = 350, BX = 30, BZ = 350, Radius = 150 }, -- the TNT field
			{ AX = -60, AZ = -420, BX = 150, BZ = -420, Radius = 90 }, -- the crusher and the way in
			{ AX = 350, AZ = 560, BX = 350, BZ = -420, Radius = 70 }, -- Hammer Alley and its junk pile
			{ AX = -240, AZ = 545, BX = 280, BZ = 545, Radius = 70 }, -- the shredder and its lane
		},
		MinCars = 5,
		MaxCars = 10,
		CarHeight = 2.5, -- Junk.Car's height
		Wobble = 1,
		Turn = 15,
		ResetTime = 8,
	},
	-- Scrap Mountain (Parks.ScrapyardMountain): a ramp up a hill of junk, its
	-- foot at X, Z from the yard's middle, climbing Rise over Run toward Turn
	-- (as an area's Heading; 180 is toward the TNT field), with boosters on
	-- the way up and a kicker at the top. Each side of the ramp slopes down
	-- FlankWidth to the ground, with Decor pieces of junk lying on it, and the
	-- front slopes down FrontRun from the top.
	Mountain = {
		X = -200,
		Z = -480,
		Turn = 180,
		Run = 380,
		Rise = 95,
		Width = 36,
		WallRadius = 10,
		WallSteps = 8,
		Thickness = 2,
		FlankWidth = 70,
		FrontRun = 120, -- the front slopes down this far from the top, under the kicker
		BoostEvery = 70,
		BoostLength = 10,
		BoostSpeed = 150,
		Kicker = { Radius = 70, Angle = 24, Steps = 8, LaunchSpeed = 210, PayScale = 0.8 },
		RespawnBack = 30,
		Decor = 40,
		FrontDecor = 30, -- junk on the front slope, from FrontClear down it, clear of the kicker
		FrontClear = 35,
		Seed = 11,
		RampColor = Color3.fromRGB(105, 80, 60),
		FlankColor = Color3.fromRGB(96, 78, 62),
		-- The SCRAP MOUNTAIN sign over the foot of the ramp, its underside
		-- this high.
		SignHeight = 30,
		SignColor = Color3.fromRGB(255, 196, 0),
		SteelColor = Color3.fromRGB(64, 66, 72),
	},
	-- Junk along the walls (Dressing, Parks.ScrapyardDressing), in studs from
	-- the yard's middle: a band just inside the wall's foot (which is 60 in
	-- from the edge), along each side's straight run. Tires, Drums and Heap
	-- burst when a car hits them (PropService), back after ResetTime, and
	-- pay nothing; containers are solid. A floodlight every LightEvery, and
	-- the office shack by the gate with the SCRAPYARD sign on its roof.
	Dressing = {
		HalfX = 522,
		HalfZ = 622,
		SpanX = 420, -- past this the corners curve
		SpanZ = 520,
		Every = 45,
		Jitter = 8,
		LightEvery = 300,
		LightClear = 20,
		Seed = 17,
		KeepOut = {
			{ AX = -600, AZ = 0, BX = -380, BZ = 0, Radius = 100 }, -- the gate and the teleport stop
			{ AX = -522, AZ = -170, BX = -522, BZ = -170, Radius = 30 }, -- the shack
			{ AX = 350, AZ = 640, BX = 350, BZ = 480, Radius = 60 }, -- the way into Hammer Alley
			{ AX = -200, AZ = -640, BX = -200, BZ = -480, Radius = 110 }, -- the foot of Scrap Mountain
		},
		Kinds = {
			{ Kind = "Tires", Weight = 3 },
			{ Kind = "Drums", Weight = 3 },
			{ Kind = "Heap", Weight = 2 },
			{ Kind = "Container", Weight = 1 },
			{ Kind = "Containers", Weight = 0.5 }, -- two, one on the other
		},
		ResetTime = 6,
		-- A small heap of junk (Junk.mound).
		Heap = {
			RadiusAcross = 14,
			RadiusAlong = 8,
			Height = 6,
			Pieces = 12,
			Sectors = 1,
			Kinds = { "Car", "Panel", "Tire", "Drum" },
		},
		Container = Vector3.new(20, 8.5, 8.5), -- long along the wall
		ContainerColors = {
			Color3.fromRGB(150, 60, 40),
			Color3.fromRGB(50, 90, 130),
			Color3.fromRGB(70, 110, 70),
			Color3.fromRGB(200, 120, 40),
		},
		Light = {
			Height = 45,
			Range = 90,
			Angle = 70,
			Brightness = 3,
			Color = Color3.fromRGB(255, 236, 200),
		},
		Shack = {
			X = -522,
			Z = -170,
			Size = Vector3.new(26, 12, 16), -- along the wall, up, and out
			Color = Color3.fromRGB(110, 120, 128),
			SignColor = Color3.fromRGB(255, 196, 0),
		},
		SteelColor = Color3.fromRGB(64, 66, 72),
	},
	-- The magnet crane (MagnetCrane, Parks.ScrapyardCrane, CraneLook): its
	-- tower at X, Z from the yard's middle, the magnet Radius out along the
	-- boom. A car stopped on the pad (slower than CatchSpeed) under the
	-- waiting magnet starts a cycle: it is clamped, lifted, swung out over the
	-- TNT field, and dropped, which starts a run like the pterodactyl's drop,
	-- its height counted from the floor and its cash scaled by PayScale.
	-- A held car's middle hangs HoldBelow under the magnet's underside.
	Crane = {
		X = 110,
		Z = 180,
		TowerHeight = 300, -- to the boom's underside
		TowerWidth = 14,
		BoomDepth = 8,
		BackLength = 60, -- the counter-jib behind the tower, with its weight
		-- Radius and DropAngle put the drop right over a TNT barrel (Tnt's
		-- 15th spot), so a dropped car lands on it and is blown up again.
		Radius = 195.65,
		PadAngle = 180, -- the pad, toward the yard's middle
		DropAngle = 308.37, -- swung round past the west, over the TNT field
		IdleHeight = 40,
		GrabHeight = 8,
		LiftHeight = 240,
		HoldBelow = 5,
		Lower = 1.5,
		Lift = 4,
		Swing = 4,
		Hold = 1,
		Return = 4,
		Settle = 3,
		PadRadius = 15,
		CatchHeight = 10,
		CatchSpeed = 25,
		PayScale = 0.6,
		MagnetSize = 18, -- across
		MagnetThickness = 4,
		SignHeight = 22,
		CraneColor = Color3.fromRGB(230, 176, 30),
		SteelColor = Color3.fromRGB(64, 66, 72),
		MagnetColor = Color3.fromRGB(45, 45, 50),
		LitColor = Color3.fromRGB(90, 200, 255), -- the magnet's rim while it holds a car
		PadColor = Color3.fromRGB(255, 196, 0),
	},
	-- The shredder (Shredder, Parks.ScrapyardShredder, ShredderLook): a steel
	-- hopper of toothed rollers, its opening's middle at X, Z from the yard's
	-- middle, Length long along the kicker's line. A lane of boosters
	-- heading Turn (as an area's Heading; 90 is toward -X) ends in a kicker
	-- Distance before the opening's middle, its speed worked out to land cars
	-- there (Shredder.launchSpeed). A car coming down inside is held, chewed
	-- like the T-Rex chews (ScoreService), and wrecks; a run that brought it
	-- ends as a landing paying a Tiers target by how far it flew.
	Shredder = {
		X = -200,
		Z = 545,
		Turn = 90,
		Length = 110,
		Width = 80,
		RimHeight = 14,
		WallThickness = 4,
		CatchAbove = 4,
		ChewBase = 1.5,
		ChewPerToughness = 0.015,
		ChewMax = 5,
		Settle = 0.4,
		RestHeight = 12, -- a held car's middle at the rollers' tops
		SinkDepth = 7,
		Shake = 0.5,
		ShakeRate = 7,
		-- Chewed bits fly up out of the top (ShredderLook, and the car's own
		-- broken parts in CarVisuals), BitsPerSecond while a car is chewed.
		SprayUp = 70,
		SprayUpJitter = 35,
		SpraySide = 22,
		BitsPerSecond = 14,
		BitSize = { Min = 0.6, Max = 1.8 },
		BitLife = 3,
		Tiers = {
			{ Min = 0, Target = "Shredder" },
			{ Min = 350, Target = "Long shred" },
			{ Min = 550, Target = "Mega shred" }, -- Scrap Mountain is 645 from the top of its kicker
		},
		Rollers = 9, -- across the opening, neighbors turning toward each other
		RollerRadius = 5,
		RollerSpin = 2.5, -- turns a second
		Teeth = 6, -- round each roller, in TeethRows rows along it
		TeethRows = 7,
		-- The lane: LaneLength of floor before the kicker, boosters every
		-- BoostEvery, and wrecks and resets come back RespawnBack behind it.
		Distance = 220,
		LaneLength = 200,
		LaneWidth = 40,
		BoostEvery = 50,
		BoostLength = 10,
		BoostSpeed = 140,
		Kicker = { Radius = 60, Angle = 30, Steps = 8, PayScale = 1 },
		HullAbove = 2, -- a car's middle above the kicker's top as it leaves
		RespawnBack = 20,
		SignHeight = 24,
		-- Where the driver's camera watches from while their car is chewed
		-- (ShredderCamera): Back along the kicker's line from the opening's
		-- middle, and Up, looking at Focus above the floor in the middle.
		Watch = { Back = 100, Up = 60, Focus = 8, Sharpness = 4 },
		SteelColor = Color3.fromRGB(64, 66, 72),
		HopperColor = Color3.fromRGB(70, 110, 70),
		RimColor = Color3.fromRGB(255, 196, 0),
		RollerColor = Color3.fromRGB(45, 45, 50),
		TeethColor = Color3.fromRGB(150, 150, 155),
		SignColor = Color3.fromRGB(255, 196, 0),
	},
	-- The machines' sounds, all Pro Sound Effects. Each is heard at full
	-- volume within Near studs, fading out by Far (OneShot).
	Sounds = {
		Near = 40,
		Far = 300,
		-- The crusher: a hiss as the head starts down and again as it opens,
		-- a slam as it meets the cars, metal grinding while it crushes, and a
		-- beep each second of the countdown.
		CrusherHiss = { Id = "rbxassetid://9114887944", Pitch = 0.7, Volume = 0.8 },
		CrusherSlam = { Id = "rbxassetid://9116684884", Pitch = 0.6, Volume = 1, Start = 0.2 }, -- metal impacts
		CrusherGrind = { Id = "rbxassetid://9118064886", Pitch = 0.5, Volume = 0.7 }, -- rattling metal cart, looped
		CrusherBeep = { Id = "rbxassetid://9119717523", Pitch = 1.6, Volume = 0.6 },
		-- Hammer Alley: a whoosh as a swing passes the bottom or a slam hammer
		-- starts down, a thud as a slam hammer lands, and a clang on a car.
		Whoosh = { Id = "rbxassetid://9120711172", Pitch = 0.7, Volume = 0.6 },
		HammerSlam = { Id = "rbxassetid://9113480917", Pitch = 0.7, Volume = 0.8 },
		Clang = { Id = "rbxassetid://9119072660", Pitch = 0.8, Volume = 1 },
		HammerNear = 20, -- hammers are many, so each is quieter further off
		HammerFar = 120,
		TntBoom = { Id = "rbxassetid://9125484367", Pitch = 1, Volume = 1 },
		-- The magnet crane: a heavy clunk as the magnet clamps a car, and a
		-- clang as it lets go.
		MagnetClamp = { Id = "rbxassetid://9116684884", Pitch = 0.8, Volume = 1, Start = 0.2 }, -- metal impacts
		MagnetRelease = { Id = "rbxassetid://9119072660", Pitch = 0.6, Volume = 1 },
		-- The shredder: its rollers grinding all the time, louder and higher
		-- while it chews a car (ShredGrinding), and a crunch as it catches one.
		ShredIdle = { Id = "rbxassetid://9118064886", Pitch = 0.35, Volume = 0.25 }, -- rattling metal cart, looped
		ShredGrinding = { Id = "rbxassetid://9118064886", Pitch = 0.6, Volume = 0.9 },
		ShredCatch = { Id = "rbxassetid://9116684884", Pitch = 0.7, Volume = 1, Start = 0.2 }, -- metal impacts
	},
}

-- The nuclear plant (ServerScriptService.Parks.Plant): two cooling towers a car
-- drives up, over, and down inside. Places are from the park's middle.
Tuning.Plant = {
	Towers = { { X = -620, Z = 0 }, { X = -20, Z = 0 } },
	Tower = { -- the shape, in CoolingTower
		Height = 400,
		WaistHeight = 300,
		WaistRadius = 190,
		Curve = 430,
		CrestRadius = 45, -- half as wide as the rim; a tighter crest throws a car off
		InnerLean = 15,
		FootHeight = 40,
		FloorHeight = 80,
		Rows = { Foot = 12, Outer = 10, Crest = 20, Inner = 10, Floor = 12 },
		Slices = 96,
		Thickness = 4,
		Clean = Color3.fromRGB(196, 192, 182), -- at the top, fading to Stained at the bottom
		Stained = Color3.fromRGB(150, 146, 136),
		FloorColor = Color3.fromRGB(92, 92, 88),
		Wall = {
			Reach = 14, -- how far off the surface it still holds a car
			MinSpeed = 40, -- slower than this along the wall, the car peels off
			ExtraPull = 1, -- on top of the tubes' Pull, times world gravity, to hold it over the crest
			FloorLike = 0.9, -- a surface this flat (the pull's -Y) never peels a car off
		},
	},
	-- The hot water on each tower's floor (CoolingTower.eruption): calm, boils
	-- as a warning, then bursts and throws out every car in it, starting a run.
	Water = {
		Radius = 95,
		Reach = 8,
		Height = 3, -- the water's top above the floor
		Period = 10,
		Boil = 3,
		Burst = 1,
		-- Speed 410 peaks about 650 up at gravity 130, and clears the rim about
		-- AimTime in. Side has to land it past the foot.
		Throw = { Speed = 410, AimTime = 1.2, KickHeight = 410, Side = 70 },
		-- The server's check on a throw: rising faster than Rise, no more than
		-- Column above the floor, during a burst give or take Slack. HitGrace
		-- covers the kick too.
		Server = { Column = 90, Rise = 100, Slack = 0.5, HitGrace = 2 },
		Respawn = 30, -- past the foot, facing the tower
		Look = {
			Calm = Color3.fromRGB(70, 190, 200),
			Hot = Color3.fromRGB(235, 250, 240),
			Bubbles = { Calm = 6, Boil = 90 }, -- particles a second
			Steam = { Calm = 0, Boil = 40 },
			Spray = 120, -- drops thrown at the start of a burst
			Jet = { Radius = 45, Height = 520, Rise = 0.35, Fade = 1.4 },
			-- Boil loops all the time, from CalmVolume to Volume and from
			-- CalmPitch to Pitch as the water heats. Boom and Hiss play at a burst.
			Sound = {
				Hearing = 700,
				Boil = { Id = "rbxassetid://1075001850", CalmVolume = 0.15, Volume = 1, CalmPitch = 0.8, Pitch = 1.1 },
				Boom = { Id = "rbxassetid://9125484367", Pitch = 1.2, Volume = 1 },
				Hiss = { Id = "rbxassetid://9114887944", Pitch = 0.8, Volume = 1 },
			},
		},
	},
	-- Steam rising out of each tower all the time, like the volcano's smoke:
	-- Rate puffs a second from a square Width across, Below the rim, growing
	-- from MinSize to MaxSize, drifting Drift studs a second faster each second
	-- toward +X. Thickness is how see-through at their thickest, 0 solid to 1 gone.
	Steam = {
		Width = 150,
		Below = 20,
		Rate = 8,
		MinSize = 50,
		MaxSize = 170,
		MinRise = 30,
		MaxRise = 50,
		Drift = 3,
		Lifetime = 12,
		Thickness = 0.25,
	},
	-- The operations building beside the towers (Parks.PlantOps). Curve and Lip
	-- are the same as a Downtown building's, so it drives like one.
	Ops = {
		X = 520,
		Z = 0,
		Width = 260,
		Depth = 200,
		Height = 140,
		CurveRadius = 20,
		CurveSteps = 10,
		CornerSlices = 4,
		Lip = { Height = 3, Length = 6 },
		Wall = Color3.fromRGB(226, 231, 234),
		Fin = Color3.fromRGB(150, 160, 168),
		Glass = Color3.fromRGB(35, 80, 100),
		Glow = Color3.fromRGB(70, 225, 215),
		Beacon = Color3.fromRGB(255, 50, 40),
		SignColor = Color3.fromRGB(18, 28, 36),
		WindowHeight = 14,
		WindowGap = 8,
		WindowInset = 10, -- from each end of a side
		TopBand = 14, -- the plain strip at the top, with the glowing band in it
		BandHeight = 3,
		-- Everything on the walls is paint, this thin, so the walls stay flat.
		WindowDepth = 0.1,
		FinWidth = 1.2,
		FinDepth = 0.2,
		FinEvery = 20,
		Sign = {
			Text = "☢ OPERATIONS",
			Width = 170,
			Height = 24,
			Depth = 0.3,
			Y = 106,
			PixelsPerStud = 4, -- TextSize tops out at 100, so a bigger canvas leaves the text small
			Lights = 16,
			LightHeight = 2.5,
			Seed = 5,
			LightColors = {
				Color3.fromRGB(70, 230, 110),
				Color3.fromRGB(70, 230, 110),
				Color3.fromRGB(255, 190, 50),
				Color3.fromRGB(255, 60, 50),
			},
		},
		-- Low enough to drive over: steepest is pi * Height / (2 * Radius) radians.
		Dome = { X = -55, Z = 0, Radius = 65, Height = 18, Rows = 12, Slices = 32, Thickness = 2 },
		BreakReset = 8, -- seconds until a broken dish, antenna, or vent is back
		Dish = {
			X = 70,
			Z = -40,
			PostWidth = 4,
			PostHeight = 14,
			Diameter = 44,
			Thickness = 2,
			Tilt = 50, -- degrees up from flat
			Facing = -30,
			FeedLength = 16,
		},
		Mast = { X = 100, Z = 60, Width = 2, Height = 60, Bars = 3, BarLength = 18 },
		Vents = { X = 40, Z = 55, Count = 3, Every = 14, Width = 8, Height = 16 },
	},
}

-- The missile silo (ServerScriptService.Parks.Silo, shape in Silo): a hole in
-- the middle of its park, about as wide as the skate bowl's floor.
Tuning.Silo = {
	Radius = 250,
	LipRadius = 60, -- a tube's dive crest under about 50 throws a car off
	Depth = 600,
	Margin = 20, -- below the bottom, still not fallen off the map
	BaseRadius = 50, -- the curve from the bottom up to the straight wall
	BaseRows = 8,
	Wall = {
		Reach = 14, -- how far off the surface it still holds a car
		MinSpeed = 40, -- slower than this along the wall, the car peels off
		ExtraPull = 1, -- on top of the tubes' Pull, times world gravity, to hold it over the lip
	},
	Thickness = 4,
	Slices = 96,
	LipRows = 8,
	HazardSlices = 4, -- slices per stripe round the rim
	CollarWidth = 4, -- the hole cut in the floor, past the rim
	ColumnRadius = 50,
	Ramp = {
		InnerRadius = 49,
		OuterRadius = 130,
		Pitch = 80, -- about 8 degrees on the ramp's middle line
		StepsPerTurn = 72,
		Rows = 6, -- planks across the flat; one long strip per step twists into a bump
		Thickness = 2,
		EdgeWidth = 1.5,
		-- The outer edge rises like the brontosaurus's lip: 37 degrees. The
		-- flat part of the ramp is what's left of its width inside this.
		LipWidth = 12,
		LipHeight = 9,
		LipGrow = 65,
	},
	-- Each player presses all of these by driving over them, in any order,
	-- and then the launch button, which only works after them.
	Buttons = {
		Radius = 12,
		Reach = 14, -- from the car's middle to the button's
		Ramp = { 2.5, 5.25 }, -- turns down the ramp
		Wall = { -- Angle in degrees round from +X toward +Z
			{ Angle = 45, Y = -180 },
			{ Angle = 165, Y = -300 },
			{ Angle = 285, Y = -420 },
		},
		Launch = { X = 0, Z = 165, Radius = 18, Reach = 20 },
		LightRange = 30,
	},
	-- Flies per Missile: full steering is well under its own turn and speed.
	Missile = {
		Ignition = 1.5,
		Speed = 260,
		ExitHeight = 120, -- above the ground, where it starts to turn
		PitchRate = 12,
		MinPitch = -80,
		SteerYaw = 5,
		SteerPitch = 6,
		Wander = 3,
		WanderRate = 0.7,
		Length = 44,
		Radius = 5,
		RideHeight = 4, -- the car's middle, above the top of the missile
		SendRate = 10, -- steering updates a second from the rider
		-- The rider's view (MissileCamera): behind the nose, turned by the
		-- pointer's place on the screen.
		CameraDistance = 34,
		CameraHeight = 9,
		CameraSharpness = 5, -- higher follows the missile's turns faster
		CameraFov = 90,
		LookYaw = 150, -- degrees, at the edge of the screen
		LookPitch = 70,
		LookDeadzone = 0.1, -- share of the way out from the middle that looks straight ahead
		-- Standing either side of the launch button, from its middle.
		Rack = { { X = -38, Z = 0 }, { X = 38, Z = 0 } },
	},
	-- Booby traps down the ramp (SiloTraps). They knock a car about and never
	-- damage it. First, Every and Last are in turns down the ramp.
	Traps = {
		Margin = 3,
		HullHeight = 4,
		Reach = 14,
		Cooldown = 0.7, -- seconds before a car can be knocked again
		Poppers = {
			First = 0.6,
			Every = 0.62,
			Last = 7,
			Width = 26,
			Height = 12,
			Reach = 60,
			Period = 3.5,
			Chance = 0.55,
			Warn = 0.7, -- a red light before it shoots out
			Out = 0.12,
			Hold = 0.45,
			Back = 0.4,
			PushOut = 120,
			PushUp = 70,
		},
		Sweepers = {
			First = 1.5,
			Every = 1.2,
			Last = 6.9,
			Across = 18,
			Height = 10,
			Length = 14,
			Travel = 110,
			Move = 0.45,
			Hold = 1,
			PushAlong = 100,
			PushOut = 90,
			PushUp = 60,
		},
		PopSoundId = "rbxassetid://9113480917",
		PopVolume = 0.7,
		PopReach = 160,
		DrawWithin = 1000, -- studs from the silo; farther off they aren't moved
	},
	-- Where a missile hits: every car within Radius wrecks and comes back at
	-- its own R point. Each client draws the rest (SiloBlast, MissileCloud).
	Blast = {
		Radius = 100,
		Watch = 4, -- seconds the rider stays at the spot, watching, before they respawn
		-- The rider's view while they watch (MissileCamera): backed out of the
		-- cloud so all of it fits, and the pointer swings it round.
		WatchView = { Distance = 220, Elevation = 25, Focus = 120, Sharpness = 1.5 },
		Rise = 3,
		Stem = { Puffs = 10, Height = 180, Radius = 22 },
		Cap = { Puffs = 18, Height = 200, Reach = 90, Radius = 38, Crown = 8, CrownReach = 40, CrownRise = 35 },
		Base = { Puffs = 10, Reach = 60, Radius = 28 },
		Fire = Color3.fromRGB(255, 160, 40),
		Smoke = Color3.fromRGB(72, 62, 56),
		Cool = 3.5, -- seconds from fire to smoke
		Hold = 9, -- seconds it stands before it starts to fade
		Fade = 5,
		FlashTime = 0.5,
		Ring = 1.3, -- how fast the shock ring spreads, in seconds to Radius times RingReach
		RingReach = 2,
		ShakeReach = 900, -- studs away that the camera stops shaking
		ShakeMax = 3, -- studs, at the blast itself
		ShakeTime = 1.5,
		BoomId = "rbxassetid://341301373", -- doomsday missile blast, 8 s, holds about 6 s then fades
		BoomVolume = 1,
		BoomFullDistance = 300, -- studs it plays at full volume, past the rider's watch view
		BoomReach = 3000,
	},
	-- While anyone is armed: red lines up the walls flash, the lamps go red,
	-- and the klaxon sounds.
	Alarm = {
		LampBrightness = 2, -- the lamps' light while red
		EverySlices = 8, -- a line every this many wall slices
		LineWidth = 3,
		Flash = 0.5, -- seconds on, then off
		KlaxonId = "rbxassetid://9119662934", -- submarine ahooga
		KlaxonVolume = 1,
		KlaxonReach = 1000,
		KlaxonHeight = -300, -- in the shaft, heard out to about the rim's surroundings
	},
	Lamps = {
		Every = 120,
		PerRing = 12,
		PerColumnRing = 6,
		BottomHeight = 25, -- an extra ring over the bottom
		Size = 10,
		Range = 35,
		Brightness = 0.35,
		Color = Color3.fromRGB(150, 130, 95), -- old, yellowed bulbs
		DeadShare = 0.3, -- of the lamps, burned out for good
		Seed = 4,
	},
	-- Grimy walls: each slice somewhere between the two, in streaks.
	Grime = {
		Seed = 9,
		Dark = Color3.fromRGB(40, 38, 35),
		Rust = Color3.fromRGB(72, 54, 40),
		Ramp = Color3.fromRGB(70, 66, 60),
		Column = Color3.fromRGB(44, 42, 40),
		Edge = Color3.fromRGB(95, 80, 45), -- the ramp's edge, just enough to see
	},
}

-- The long jump (ServerScriptService.Parks.LongJump): bigger launchers beside
-- the hub launcher on its east side, all firing down the long jump field. X
-- is world X. Each kicker's lip sits at LipZ, the hub ramp's lip, so the
-- distance boards measure every launcher. Every plank of a kicker is a pad,
-- so a car too slow to climb it is still carried up and over. PayScale cuts
-- the cash per point so a straight jump pays a little more than the hub
-- launcher's 430, not two or three times as much (score and Best are not cut).
Tuning.LongJump = {
	LipZ = 88,
	RunwayZ = 730, -- where every runway starts, level with the hub spawn
	WallThickness = 2,
	Launchers = {
		-- With Radius 160 and Angle 40, a lip about 37 high, like the hub
		-- ramp. A straight jump scores about 770, so pays about 500.
		{
			Name = "BigKicker",
			X = 170,
			Width = 50,
			Radius = 160,
			Angle = 40,
			Steps = 14,
			LaunchSpeed = 380,
			PayScale = 0.65,
		},
		-- With Radius 260 and Angle 45, a lip about 76 high. A straight jump
		-- scores about 1030, so pays about 520.
		{
			Name = "SkyRamp",
			X = 320,
			Width = 70,
			Radius = 260,
			Angle = 45,
			Steps = 18,
			LaunchSpeed = 450,
			PayScale = 0.5,
		},
	},
}

-- The corkscrew park (ServerScriptService.Parks.Corkscrew). X and Z are
-- studs from the park's center. A straight ramp climbs Rise over Run toward
-- -Z from X, StartZ to a kicker at the top, and a corkscrew track loops
-- around it, entered from the ground on the right and leaving partway up the
-- left wall of its last loop, which throws the car out to the left. Both have
-- boosters all the way up.
Tuning.Corkscrew = {
	X = 700,
	StartZ = 1800, -- where the middle ramp leaves the ground
	Run = 1500,
	Rise = 260,
	Thickness = 2,
	PayScale = 0.5,
	Ramp = {
		Width = 30, -- the flat middle
		-- Each side curves up WallRadius to vertical, WallRadius beyond the
		-- flat middle, in WallSteps strips (7.5 degree folds at 12), so a car
		-- steering into it rides up and comes back down instead of over.
		-- 15 turns back about 60 studs/s sideways; the tops stay about 4
		-- studs inside cars riding the corkscrew's lips.
		WallRadius = 15,
		WallSteps = 12,
		-- Up the ramp from its foot, where the walls curl up from flat on
		-- the floor, so the mouth at the foot is about 77 wide.
		EntryLength = 100,
		EntryRows = 16,
		BoostEvery = 150, -- studs between booster strips
		BoostLength = 30,
		BoostSpeed = 200,
		-- On the end of the ramp, so it leaves about 10 + Angle degrees up.
		KickRadius = 120,
		KickAngle = 30,
		KickSteps = 10,
		LaunchSpeed = 380,
	},
	Track = {
		Radius = 50, -- from the middle ramp's line to the track
		Loops = 9,
		StepsPerLoop = 48,
		-- Along the ramp. Under the gap between loops (about 124), or the
		-- loops close into a tube.
		Width = 80,
		-- Each side curls LipHeight up toward the ramp over its outer
		-- LipWidth, so the track is a gutter that pushes a drifting car back
		-- to the flat middle.
		LipWidth = 15,
		LipHeight = 8,
		ExitAngle = 45, -- how far up the wall past the last loop it ends
		EndGap = 20, -- along the ramp, from the track's end to the kicker
		BoostEvery = 4, -- every this many planks is a booster
		BoostSpeed = 220, -- well over the 76 a car needs to stay on at the top
		ExitPlanks = 6, -- the last planks, which launch
		ExitSpeed = 320,
		-- From flat floor into the track's first plank, whose edge slopes
		-- with the ramp; the last rows are boosters.
		RunwayLength = 300,
		RunwayRows = 12,
		RunwayBoostRows = 2,
	},
	-- The gravitron (Parks.CorkscrewGravitron, Gravitron, GravitronRide): a
	-- huge bowl that spins, open at the top, its floor's middle over X, Z.
	-- Its high side faces -Z turned Heading degrees the way
	-- CFrame.Angles(0, Heading, 0) turns: -90 faces +X, toward the open
	-- field between it and the middle ramp. Heading must be a multiple of 90.
	Gravitron = {
		X = -450,
		Z = -810,
		Heading = -90,
		FloorRadius = 260,
		CurveRadius = 40,
		CurveSteps = 8,
		Lean = 15, -- degrees the wall leans out from the axis
		Height = 300, -- the rim, up the axis from the floor
		Tilt = 20,
		Thickness = 2,
		Clearance = 1, -- under the bowl's lowest point
		Slices = 144, -- round the bowl
		FloorStrip = 10, -- the floor is strips this wide
		-- A wall round under the bowl, Radius out from under the floor's
		-- middle, up to the floor's underside, so nobody drives under it.
		Skirt = { Radius = 190, Slices = 72 },
		Margin = 4, -- a car's middle this far under the surface is still in the bowl
		-- A car on the surface higher than this up the axis is armed like on
		-- a launch pad: leaving the surface starts a run, and leaving over
		-- the rim pays a Gravitron target by how fast it spins.
		ArmHeight = 120,
		RimReach = 60, -- out past the rim, a car over it has gone over the rim
		HitGrace = 0.3, -- seconds after leaving the bowl that hits still do no damage
		PayScale = 0.5,
		Spin = {
			Direction = 1, -- the way the tubes twist, counterclockwise from above
			-- Studs per second at the wall's foot, held Hold seconds each, in
			-- a cycle on the server's clock.
			Stops = {
				{ Speed = 90, Hold = 20 },
				{ Speed = 200, Hold = 12 },
				{ Speed = 360, Hold = 8 },
			},
			Ramp = 6, -- seconds easing from each stop to the next
			MinGrip = 0.3, -- times the tyres' grip at the fastest stop
			Carry = 1.5, -- per second: how quickly the surface brings a car to its speed
		},
		-- The target a run pays for leaving over the rim, by the spin's level
		-- (Gravitron.level) when it left: the first whose Level it reaches.
		Targets = {
			{ Level = 0.8, Target = "Gravitron Ludicrous" },
			{ Level = 0.3, Target = "Gravitron Fast" },
			{ Level = 0, Target = "Gravitron" },
		},
		-- Two tubes (Tunnel.gravitron) from mouths at either end, along the
		-- way the high side faces turned a quarter, that dive under the bowl
		-- and twist round each other up into its floor. The rest of the tube's
		-- shape is Tuning.City.Tunnels'.
		Tubes = {
			TwistRadius = 80,
			Pitch = 180, -- the strands are half this apart
			Loops = 1,
			TwistEase = 0.1,
			TopGap = 6,
			ExitAngle = 50,
			DiveSlope = 28,
			Level = 140, -- over FlareLength, so the tube starts past the mouth
			Dip = 20,
			DipLength = 150,
			Outside = 33,
			SliceAngle = 6,
			-- Each mouth is wide, with a curved wall each side of a funnel in
			-- front of it that lies flat on the ground at its open end,
			-- FunnelSpread wider each side, and curls up into the mouth.
			MouthFloor = 120,
			MouthCurve = 24,
			FlareLength = 120,
			FlareRows = 10,
			FunnelLength = 200,
			FunnelSpread = 100,
			FunnelRows = 16,
			-- A ring of launch pads at the start of each exit, so a car makes
			-- the climb up through the floor.
			BoostAt = 0.1, -- of the way along the exit
			BoostLength = 24,
			BoostSpeed = 220,
		},
	},
	-- The face (Parks.CorkscrewGlobe, Globe, GlobeRide): two huge closed
	-- balls for eyes, held up over the ground by the tube into them, which
	-- forks under them into a smile (Tunnel.face). Each eye is driven round
	-- inside with ordinary gravity, so a loop over the top takes jets: about
	-- sqrt(gravity times Radius), 140 studs per second, at the top. The face
	-- stands across the park, its middle over X, Z, with the mouth in front
	-- along the way Heading turns -X the way CFrame.Angles(0, Heading, 0)
	-- does: 90 puts the mouth to +Z, facing the park's arrival. Heading must
	-- be a multiple of 90.
	Globe = {
		X = -400,
		Z = 850,
		Heading = 90,
		Radius = 150, -- to the inside
		Thickness = 4,
		EyeGap = 100, -- between the eyes' outsides
		Slices = 96, -- round; a multiple of 4
		Bands = 48, -- bottom to top
		Overlap = 0.3, -- each plank this much wider and taller, so the seams stay closed
		EquatorBands = 2,
		MeridianSlices = 2,
		-- The stripes and the hatch are painted on the inside only: their
		-- planks are this much of the Thickness in their color, the rest the
		-- shell's.
		PaintDepth = 1,
		-- Degrees round the front of each eye, toward the mouth, that its
		-- pupil of dark glass reaches, with the orb glowing through it.
		Pupil = 25,
		-- The bottom bands all the way round are the hatch the tube comes up
		-- through: solid, but for a car coming up the tube, on its own
		-- driver's client, until HatchHold seconds after it leaves the tube.
		-- It must reach past where the tube's floor comes up through the
		-- bottom, the tube's Radius over sin(ExitAngle) out, plus a car, or
		-- cars hit the shell on the way in (the builder warns).
		HatchBands = 6,
		HatchHold = 1,
		-- The way out: a car stopped (under Speed) on the hatch, within Reach
		-- of its middle and Height up from the bottom, for Wait seconds drops
		-- through it into the tube, on its own driver's client, and rides the
		-- tube back down and out of the funnel. The hatch flashes FlashRate times a
		-- second while it waits, on that client only.
		Exit = { Speed = 3, Wait = 2, Reach = 20, Height = 10, FlashRate = 4 },
		Windows = { Count = 8, Slices = 3, Bands = 3, Above = 5 },
		Margin = 4, -- a car's middle this far past the inside is still in an eye
		HitGrace = 0.3, -- seconds after leaving an eye that hits still do no damage
		Orb = { Size = 45, LightRange = 60, LightBrightness = 5 },
		-- The smile's layout (Tunnel.face); the eyes' bottoms are where its
		-- branches are cut off. The rest of the tube's shape, its funnel,
		-- and the launch pads near the start of each climb are the
		-- gravitron's Tubes'. Through the fork each branch has a ring every
		-- SliceAngle degrees of its turn, short so each is cut back closely
		-- along the seam where it runs into the other, at TrimMargin inside
		-- the other's planks.
		-- Where the branches still overlap past the fork, a car is pushed
		-- sideways ForkPush (studs per second per second) into the branch it
		-- goes (Globe.forkSide, level within ForkLevel studs), so one driven
		-- straight does not run into the ridge between them.
		Smile = {
			TurnRadius = 120,
			ExitAngle = 50,
			Stem = 200,
			SliceAngle = 2,
			TrimMargin = 0.1,
			ForkPush = 150,
			ForkLevel = 1,
		},
	},
}

-- The dense city (ServerScriptService.Parks.City). X and Z are studs from the
-- park's center; the arrival point is at X 0, Z 1700, facing -Z, at the top
-- of the avenue down the middle. Cross streets split the rest into blocks of
-- buildings, with open plazas at both ends. The Highway Overpass climbs
-- straight down the avenue from just ahead of the arrival to a broken end,
-- a kicker that throws the car on down the avenue.
Tuning.City = {
	Avenue = {
		Width = 160,
		DashLength = 30,
		DashEvery = 80,
	},
	Streets = {
		Width = 100,
		Z = { 1000, 200, -600, -1400 }, -- each one's middle, running across the park
	},
	-- Along both edges of the avenue and every cross street, Every apart and
	-- Inset in from the edge, with an arm Reach out over the road. Knocked
	-- flying by a car (PropService), back up after ResetTime.
	StreetLights = {
		Every = 100,
		Inset = 4,
		Height = 22,
		Reach = 8,
		ResetTime = 3,
		CarSpeedShare = 1, -- a knocked light flies off at the car's speed
	},
	Buildings = {
		Seed = 7, -- the same seed builds the same skyline every time
		TopZ = 1500, -- the first block starts here; the arrival plaza is ahead of it
		Setback = 20, -- from the street to the first building, room for its curve
		Lot = 160, -- each building's footprint, square
		Alley = 50, -- between neighbors: both curves, with 10 flat between
		-- Around each building's foot, rising to straight up the wall.
		CurveRadius = 20,
		CurveSteps = 10,
		CornerSlices = 4,
		MinHeight = 40,
		MaxHeight = 260,
		EmptyChance = 0.15, -- some lots stay empty, as parking lots to land in
	},
	-- Twisting round tube tunnels in chains of two buildings, laid out by
	-- Tunnel.layout. Each building takes Columns by Rows lots; a chain's two
	-- stand side by side across the alley between them, against the Street
	-- at the Top or Bottom of their Block (Block 1 is the first past the
	-- arrival plaza), on Side 1 (+X) or -1 (the mirror image). A chain's tube
	-- comes in on the ground from the avenue, Offset in from that street,
	-- snakes and climbs through the first building (Climb), crosses the alley
	-- high enough to drive under, then sweeps and drops through the second
	-- (Drop) and out onto the street. Turns are degrees, positive left;
	-- Rise is studs, eased so the tube never folds. Inside a tube a driver's
	-- car is pulled toward the nearest wall instead of down (CarController),
	-- so it can drive round the walls and along the roof, and climb, at any
	-- speed. Dim lights hang along the roof.
	Tunnels = {
		Radius = 30, -- from the middle line to the planks
		Sides = 24, -- planks around the ring
		Pull = 1, -- toward the wall inside a tube, times world gravity
		-- Over FlareLength at each end on the ground the tube opens out into
		-- a mouth with a flat floor (and roof) MouthFloor wide and curves
		-- MouthCurve around up each side, like the corkscrew's middle ramp,
		-- so a car can get in off center or at an angle. Climb must start, and
		-- Drop end, with a level straight at least FlareLength long.
		MouthFloor = 68,
		MouthCurve = 18,
		FlareLength = 80,
		FlareRows = 8,
		AboveTunnel = 20, -- every tunnel building rises at least this far above its tube
		SliceAngle = 5, -- degrees of turn per slice of tube
		StepLength = 12, -- studs per ring of planks where a straight climbs
		LightEvery = 60, -- studs along the middle line
		LightBrightness = 0.6,
		LightRange = 30,
		Columns = 2,
		Rows = 2,
		Offset = 230,
		-- Right, left, right: a snake that ends back on its line, 32 up, so the
		-- tube's bottom crosses the alley about 30 above it.
		Climb = {
			{ Straight = 80 },
			{ Turn = -60, Radius = 70, Rise = 8 },
			{ Turn = 120, Radius = 70, Rise = 16 },
			{ Turn = -60, Radius = 70, Rise = 8 },
		},
		-- A long sweep round toward the street, back down to the ground.
		Drop = {
			{ Straight = 40 },
			{ Turn = -90, Radius = 150, Rise = -32 },
		},
		Places = {
			{ Side = 1, Block = 2, Street = "Top" },
			{ Side = -1, Block = 2, Street = "Bottom" },
			{ Side = 1, Block = 3, Street = "Bottom" },
			{ Side = -1, Block = 3, Street = "Top" },
			{ Side = 1, Block = 4, Street = "Top" },
			{ Side = -1, Block = 4, Street = "Bottom" },
		},
	},
	-- Spiral towers, laid out by Tunnel.spirals: a hollow building Columns
	-- by Rows lots from lot Column of its Block, on Side of the avenue,
	-- against the Street at the Top or Bottom of the block. A round tube (like
	-- the chains', with the same pull) comes in on the ground from that
	-- street, Radius out from the building's middle, runs Inset in, and
	-- climbs Loops round the middle, Pitch up each loop. The last half loop
	-- climbs gently on up through the roof, under a hut HutHeight tall over
	-- the roof's far half, and comes out level on the roof heading back toward
	-- the street. The tube ends in a mouth LevelRun on, and the rest of the
	-- roof is a runway to a kicker at its street edge that throws the car off.
	-- Outside is from the tube's middle line to its outside.
	Spirals = {
		Radius = 105,
		Pitch = 72,
		Loops = 2,
		Inset = 225,
		LevelRun = 80, -- just the mouth, so the rest of the roof is runway to settle and line up
		Outside = 33,
		RoofThickness = 2,
		Columns = 2,
		Rows = 2,
		SliceAngle = 7.5, -- degrees of turn per ring of planks, coarser than the chains' to save parts
		HutHeight = 72,
		Kick = {
			Radius = 60,
			Angle = 25,
			Steps = 8,
			Width = 120,
			LaunchSpeed = 220,
		},
		Places = {
			{ Side = 1, Block = 1, Column = 1, Street = "Bottom" },
			{ Side = -1, Block = 1, Column = 1, Street = "Bottom" },
			{ Side = 1, Block = 1, Column = 3, Street = "Bottom" },
			{ Side = -1, Block = 1, Column = 3, Street = "Bottom" },
		},
	},
	-- The train line (Railway, built by Parks.CityRailway): one loop,
	-- elevated High over the first of StreetZ, down a ramp along the strip
	-- outside the last lots at StripX either side, through an open cutting
	-- and under the ground Low along the second street, with turns Corner
	-- round. Heights are the deck's top, from the floor. The deck is
	-- DeckWidth flat with a curve EdgeRadius round up to straight on each
	-- side, like the corkscrew's middle ramp, so a drifting car rides up and
	-- back. Where a ramp passes the ground, the curves lie flat for
	-- CurlLength on the uphill side so a car can drive on from the side.
	Railway = {
		High = 40,
		Low = -34,
		Corner = 120,
		StreetZ = { 200, -600 },
		StripX = 980,
		DeckWidth = 30,
		EdgeRadius = 15,
		EdgeSteps = 10,
		Thickness = 2,
		StepLength = 12, -- studs per piece of deck where it climbs
		SliceAngle = 5, -- degrees of turn per piece of deck
		PillarEvery = 120,
		PillarSize = 8,
		FillBelow = 12, -- below this much clearance the deck sits on a solid fill, so no car gets under it
		RoofClear = 22, -- the cutting stays open until the deck is this far under the ground
		CurlLength = 40,
		CurlRows = 8,
		TurnWall = 30, -- on the elevated turns, a wall this high above each curve's top
		-- then curving on to TurnLipAngle degrees, leaning in over the track like the map's edge wall
		TurnLipRadius = 30,
		TurnLipAngle = 120,
		TurnLipSteps = 6,
		TurnWallRun = 60, -- along the straights either side, where it tapers down to the curve
		LightEvery = 60, -- along the subway's roof
		-- Each player's client moves the trains from the server's clock
		-- (TrainSet), so everyone sees them in the same place. They never
		-- touch anything; a train's nose that reaches a car pushes it, and
		-- a car beside or inside a train is passed by it (Railway.push).
		Trains = {
			Count = 2,
			Carriages = 4,
			Length = 40,
			Gap = 4,
			Width = 20,
			Height = 14,
			Speed = 60,
		},
		Push = {
			Margin = 6, -- from the carriage's sides to the car's middle, about half a car
			Depth = 6, -- a car's middle this far inside the train's nose still gets pushed out ahead
			Ahead = 1.25, -- times the train's speed
			Side = 8,
		},
		-- A push is never a hit (ScoreService). The car's motion reaches the
		-- server late, so a hit counts as a push when a train's nose was
		-- where it pushes the car any time in the last Lag seconds, Slack
		-- further out, and no hit is measured for HitGrace after.
		Server = {
			Lag = 0.5,
			Slack = 4,
			HitGrace = 0.3,
		},
	},
	Overpass = {
		StartZ = 1550, -- where it leaves the ground, 150 ahead of the arrival
		Run = 900,
		Rise = 110,
		Width = 50,
		Thickness = 2,
		BarrierHeight = 4, -- straight up, so a car hits it instead of riding over
		BarrierWidth = 3,
		PillarEvery = 150,
		PillarSize = 12,
		BoostEvery = 150,
		BoostLength = 30,
		BoostSpeed = 200,
		-- On the broken end, so it leaves about 7 + KickAngle degrees up.
		KickRadius = 120,
		KickAngle = 25,
		KickSteps = 8,
		LaunchSpeed = 320,
	},
	-- A YEET STREET billboard across the avenue in the overpass kicker's
	-- flight path, where a plain launch passes about 234 high. Its face is
	-- Columns by Rows tiles that all shatter when a car flies through it
	-- (PropService), paying Tuning.Score.TargetPoints.Billboard on the run.
	-- It stands on two posts just inside the avenue's edges, past the cross
	-- street and clear of the street lights.
	Billboard = {
		Z = 280,
		Bottom = 200, -- the face's lower edge above the floor
		Width = 140,
		Height = 56,
		Columns = 10,
		Rows = 4,
		Thickness = 2,
		PostSize = 6,
		Beam = 2, -- the frame along the top and bottom, which cars pass through
		ResetTime = 6, -- long enough to watch the pieces land
		CarSpeedShare = 0.6,
		-- TextScaled stops at 100 pixel text, so few enough pixels that the
		-- two lines fill the board.
		PixelsPerStud = 4,
	},
	-- Tower cranes on roofs by the streets, each with a wrecking ball
	-- swinging from its jib's tip across the street (WreckingBall). Each
	-- player's client moves the balls from the server's clock
	-- (WreckingBallSet). They never touch anything, but a ball that reaches a
	-- car smacks it across the street and up: that starts a run like a launch
	-- pad, and pays Tuning.Score.TargetPoints["Wrecking ball"] on the run
	-- (ScoreService). A crane stands on the building nearest each Spot
	-- (WreckingBall.Spot), no more than MaxShift along from it, with its
	-- ball Phase (a share of a whole swing) along its swing at time 0.
	Cranes = {
		MastHeight = 60, -- above the roof
		MastSize = 6,
		MastBack = 25, -- in from the roof's street edge
		JibSize = 4,
		CounterJib = 40,
		CounterweightSize = 10,
		MaxShift = 220,
		Margin = 6, -- from the ball to the street's edge at the end of its swing
		Gap = 1.5, -- under the ball at the bottom of its swing
		Spots = {
			{ Along = -370, Side = -1, Phase = 0 }, -- over the avenue
			{ Along = -1170, Side = 1, Phase = 0.5 },
			{ Street = -600, Along = -600, Side = -1, Phase = 0.25 },
			{ Street = -1400, Along = 600, Side = 1, Phase = 0.75 },
		},
		-- At Period 3 the avenue's balls cross the middle at about 130
		-- studs/s and the cross streets' at about 67, as they swing less far.
		Ball = {
			Period = 3,
			Radius = 12,
			Reach = 5,
			Smack = 140,
			Lift = 110,
			MinShare = 0.5,
			Outrun = 1.25,
		},
		-- The car's motion reaches the server late, so the server checks a
		-- smack against where the ball was over the last Lag seconds, Slack
		-- further out. Only a jump in the car's speed of at least Kick counts,
		-- once every Cooldown, and no hit is measured for HitGrace after.
		Server = {
			Lag = 0.5,
			Slack = 4,
			Kick = 40,
			Cooldown = 1,
			HitGrace = 0.4,
		},
	},
	-- What goes on the roofs (Roofs): a lip along every edge, and one kind
	-- each, picked by Weight from Seed, its footprint Width along x by Depth
	-- along z (or turned) placed near the roof's middle.
	Roofs = {
		Seed = 26,
		LipHeight = 3,
		LipLength = 6,
		Clearance = 4,
		Step = 2,
		Kinds = {
			{ Name = "Plain", Weight = 1, Width = 0, Depth = 0 },
			{ Name = "Pool", Weight = 1, Width = 80, Depth = 50 },
			{ Name = "Garden", Weight = 2, Width = 100, Depth = 100 },
			{ Name = "Solar", Weight = 2, Width = 100, Depth = 80 },
			{ Name = "WaterTower", Weight = 2, Width = 30, Depth = 30 },
			{ Name = "Helipad", Weight = 1, Width = 70, Depth = 70 },
		},
		-- A wooden tank of Staves on four legs under a stepped roof. Every
		-- part is a knockable prop in one Shatter model with Target "Water
		-- tower", so flying through any of it bursts it all (PropService).
		WaterTower = {
			Radius = 9,
			TankHeight = 14,
			Staves = 18,
			StaveThickness = 1,
			LegHeight = 14,
			LegSize = 1.5,
			RoofRise = 5, -- the stepped roof's height above the tank
			ResetTime = 6,
			CarSpeedShare = 0.6,
		},
		-- Rows of panels (Roofs.solarRows) on a frame a car drives up. Each
		-- row is panels Panel wide along it, Seam apart.
		Solar = {
			Height = 3,
			Run = 9,
			Back = 9, -- as long as Run: steeper, a car driving up it flips
			Gap = 10,
			Panel = 6,
			Seam = 0.4,
		},
		-- A pad the size of the kind's footprint, a yellow Ring (its middle
		-- Ring - RingWidth out) round a white H, Letter tall with Stroke wide
		-- bars, and Lights round the edge. Only the pad is solid.
		Helipad = {
			Ring = 30,
			RingWidth = 3,
			Letter = 26,
			Stroke = 4,
			Lights = 12,
		},
		-- A raised pool deck (Roofs.poolLayout), its water WaterBelow under
		-- the deck's top. Cars drive on the basin's floor under the water.
		Pool = {
			Height = 4,
			Ramp = 8,
			Rim = 4,
			Shallow = 12,
			Side = 8,
			WaterBelow = 0.6,
		},
		-- A lawn with crossing paths, and in each corner a tree, a flower bed
		-- and two seats (Roofs.gardenLayout). Trees, beds and seats are
		-- knockable props, back after ResetTime; the seats are tagged
		-- GardenSeat.
		Garden = {
			Path = 6,
			TreeInset = 8,
			BedLength = 26,
			BedWidth = 5,
			BedInset = 2,
			SeatOut = 16,
			SeatAlong = { 12, 22 },
			TreeHeight = 10,
			Canopy = 6, -- the treetop's radius
			BedHeight = 1.5,
			ResetTime = 4,
		},
		-- While the game runs: a hull's middle inside a pool's water, or up
		-- to Margin above it, is in the pool (ScoreService). Falling in faster
		-- than Speed throws a splash of Drops and Mist on each client
		-- (WaterTowerSplash).
		PoolSplash = {
			Margin = 4, -- high enough that wheels landing on a slope by the wall still count
			Speed = 30,
			Drops = 150,
			Mist = 40,
		},
		-- While the game runs (CityRoofs.start): a car coming down onto a
		-- solar row faster than Speed cracks the panels within Radius of it,
		-- mended after Time seconds.
		Crack = {
			Speed = 40,
			Reach = 6, -- below the hull's middle, where a falling car is about to land
			Radius = 8,
			Time = 8,
		},
		-- Drawn on each client when a water tower bursts (WaterTowerSplash).
		Splash = {
			Drops = 120,
			Mist = 30,
		},
	},
	-- A kaiju about 150 tall that walks the streets and hunts cars the way
	-- Dino Valley's T-Rex does (Rex, run by Parks.CityKaiju through
	-- Parks.DinoRex): the numbers below mean what they do in
	-- Tuning.Dino.Rex. It keeps to Streets (park coordinates), the avenue
	-- south of the elevated train, the two cross streets under it and the
	-- plaza at the end, and starts at X, Z facing Heading.
	Kaiju = {
		X = 0,
		Z = -1000,
		Heading = 0,
		Seed = 11,
		Streets = {
			{ MinX = -80, MaxX = 80, MinZ = -1500, MaxZ = 150 },
			{ MinX = -900, MaxX = 900, MinZ = -650, MaxZ = -550 },
			{ MinX = -900, MaxX = 900, MinZ = -1450, MaxZ = -1350 },
			{ MinX = -1000, MaxX = 1000, MinZ = -1770, MaxZ = -1440 },
		},
		WalkSpeed = 25,
		RunSpeed = 60, -- slower than every car
		Accel = 40,
		TurnRate = 45,
		Sight = 450,
		Lose = 650,
		RoamRadius = 600,
		GoalReach = 30,
		GoalTime = 40,
		Body = 30,
		Neck = 15,
		Reach = 90,
		BiteHeight = 160,
		Cone = 45,
		WindUp = 0.7,
		AirWindUp = 0.3,
		Snap = 0.25,
		Recover = 1.5,
		Rest = 3,
		Grip = 1.5,
		EscapeJets = 0.6,
		SlipChance = 0.3,
		Stun = 3,
		Chew = 2,
		Bite = 18,
		AirHeight = 8,
		Gravity = Tuning.World.Gravity,
		-- Where its head goes, in the frame of its feet on the ground facing
		-- -Z, as in Tuning.Dino.Rex.Head. It stands upright, so its head
		-- rests high over its feet.
		Head = {
			Size = Vector3.new(22, 20, 34),
			Rest = Vector3.new(0, 140, -30),
			Back = Vector3.new(0, 148, -12),
			Shoulders = Vector3.new(0, 130, -15),
			Hold = Vector3.new(0, 120, -45),
			HoldTip = -20,
			CarDrop = 4,
			CarIn = 2,
		},
		-- How it is drawn on each client (KaijuLook), only for looks, as in
		-- Tuning.Dino.Rex.Look. It roars as it spots a car (the raptors'
		-- screech at RoarPitch, deeper still), its jaw open for RoarJaw
		-- seconds. Its eyes hum Charge as a laser charges and Shot plays as
		-- it fires, heard out to LaserHearing.
		Look = {
			ChompRate = 3,
			Smooth = 15,
			MinStride = 18,
			MaxStride = 56,
			StridePerSpeed = 0.7,
			Lift = 12,
			JawOpen = 35,
			Grip = 8,
			ChompOpen = 25,
			TailSway = 6,
			TailRate = 0.4,
			Roar = "rbxassetid://9125474229",
			RoarPitch = 0.35,
			RoarVolume = 1,
			RoarHearing = 900,
			RoarJaw = 1.2,
			Charge = "rbxassetid://9125973984",
			Shot = "rbxassetid://9116227010",
			LaserVolume = 1,
			LaserHearing = 700,
		},
		-- Its eye lasers (Laser, run by Parks.CityKaiju), at cars too far
		-- to bite that its eyes can see past the buildings, ground or air.
		-- The eyes glow over Charge; the aim locks Lock before the shot, so
		-- a swerve dodges it. A struck car is blasted up and away, which
		-- starts a run like a launch pad and pays
		-- Tuning.Score.TargetPoints.Zapped on it (ScoreService), with no
		-- damage: the server keeps the run armed and measures no hit for
		-- Grace while the blast reaches the driver's game. Eyes is the spot
		-- between the eyes in the head's frame; the beam shows for BeamTime
		-- (KaijuLook).
		Laser = {
			MinRange = 140,
			MaxRange = 500,
			Charge = 1.5,
			Lock = 0.4,
			Cooldown = 5,
			Cancel = 1.5,
			BeamRadius = 10,
			Lift = 200,
			Push = 60,
			Keep = 0.5,
			Gravity = Tuning.World.Gravity,
			Eyes = Vector3.new(0, 7, -4),
			BeamTime = 0.35,
			Grace = 1.5,
		},
	},
	-- Walkers on the curbs who dive out of a car's way (Pedestrians, run by
	-- Parks.CityPedestrians). Each goes round a loop at the bottom of the
	-- curve in front of the buildings, a lane in from the road, crossing the
	-- road at corners: round each cross street out to the FarAlley-th alley,
	-- and round the avenue beside each of AvenueBlocks (not block 1, where
	-- the overpass is low over the avenue).
	Pedestrians = {
		Lanes = { 2, 6 },
		FarAlley = 3,
		CornerIn = 10, -- clear of the railway's and overpass's pillars
		AvenueBlocks = { 2, 3, 4 },
		Count = 80,
		Seed = 23,
		MinSpeed = 5,
		MaxSpeed = 7,
		Rate = 10, -- server steps a second
		EyeHeight = 5, -- what a walker sees past the buildings from
		AirHeight = 8, -- a car's middle higher than this above the floor is in the air, unseen
		NearMissBonus = 50, -- cash, paid at once (ScoreService)
		-- What each walker does about a car (Pedestrian): times in seconds,
		-- distances in studs.
		Dodge = {
			SeeDistance = 80,
			SeeTime = 1.2,
			SeeSpeed = 15,
			DiveRadius = 12,
			NearMiss = 12,
			HitRadius = 5,
			HitHeight = 10,
			DiveTime = 0.35,
			DiveDistance = 7,
			DiveDown = 0.6,
			FlopTime = 0.4,
			FlopDistance = 10,
			FlopDown = 1.2,
			GetUp = 0.6,
			Fist = 1.4,
			ReturnSpeed = 6,
			Cooldown = 10,
			-- Downtown's kaiju this near makes it run round its loop FleeRate
			-- times as fast, away, until the kaiju is CalmRadius off.
			FleeRadius = 120,
			CalmRadius = 180,
			FleeRate = 2.5,
		},
		-- Each client draws only the nearest DrawCount walkers within
		-- DrawRange of its camera (PedestrianLook).
		DrawCount = 10,
		DrawRange = 300,
		-- People sitting in Downtown's roof gardens (CityRoofs' GardenSeat
		-- seats): a Share of the seats, picked from Seed, each dodging cars
		-- like a walker whose loop never moves (CityPedestrians).
		Sitters = {
			Share = 0.6,
			Seed = 5,
		},
		-- How they are drawn (PedestrianLook): angles in degrees.
		Look = {
			Recline = 55, -- leaning back on a lounger
			SitArms = 20, -- sitting, hands forward on the lap
			Stride = 4, -- studs walked per step with each foot
			LegSwing = 30,
			ArmSwing = 25,
			Bob = 0.15,
			DiveHop = 1.5, -- how high a dive arcs
			FlopHop = 3, -- how high being knocked flat throws it
			-- What it carries flies FlyFurther on past where it lands, FlyHeight
			-- up at the top, and lands FlyExtra seconds after it does.
			FlyFurther = 6,
			FlyHeight = 8,
			FlyExtra = 0.35,
			LieReach = 6, -- lying down, feet to fingertips: how far it checks the ground rises
			DogSide = 1.8, -- to its right
			DogAhead = 1,
			BubbleDistance = 150,
			-- Sounds, all Pro Sound Effects, from each walker: a whoosh as it
			-- dives, a grunt as it is knocked flat, a thud as it lands from
			-- either, and its dog yapping while it is busy (a coyote's bark,
			-- sped up), every YapEvery seconds.
			Hearing = 150,
			Whoosh = { Id = "rbxassetid://9120711172", Pitch = 1.2, Volume = 0.6 },
			Grunt = { Id = "rbxassetid://9120417632", Pitch = 1.1, Volume = 0.8 },
			Thud = { Id = "rbxassetid://9113480917", Pitch = 1, Volume = 0.8 },
			Yap = { Id = "rbxassetid://9113955728", Pitch = 1.6, Volume = 0.6 },
			YapEvery = 0.8,
			-- Fleeing the kaiju: a scream as it starts to run, its legs swinging
			-- FleeSwing times as far, and one of FleeLines in its bubble.
			Scream = { Id = "rbxassetid://9125905021", Pitch = 1.1, Volume = 0.5 },
			FleeSwing = 1.5,
			FleeLines = { "RUN!", "KAIJU!", "AAAH!", "NOT AGAIN!", "SAVE YOURSELVES!" },
			-- Said getting up from a dive, picked by when it dived.
			Lines = { "WATCH IT!", "I'M WALKING HERE!", "HEY!", "LEARN TO DRIVE!", "ROAD HOG!", "SLOW DOWN!" },
			-- Said getting up after being knocked flat, about what it carried.
			PropLines = {
				Coffee = "MY COFFEE!",
				Briefcase = "MY PAPERS!",
				Phone = "I'M ON A CALL!",
				Newspaper = "I WAS READING THAT!",
				Dog = "WATCH THE DOG!",
			},
		},
	},
}

-- The skate park (ServerScriptService.Parks.Skate). X and Z are studs from
-- the park's center; the arrival point is at X -300, Z 800, facing -Z. Each
-- launcher has a runway from RunwayZ toward -Z, and resets put the car at its
-- start. Ramps are CurvedWall pieces: Radius and Angle shape the curve.
Tuning.Skate = {
	WallThickness = 2,
	-- Along the foot of every ramp's sides and back, rising to straight up the
	-- side, as round a downtown building (Tuning.City.Buildings). Where a side
	-- is lower than the curve, the curve is cut off at the side's top, in
	-- pieces each rising at most MaxRise past the last.
	Foot = {
		Radius = 20,
		Steps = 8,
		CornerSlices = 4,
		MaxRise = 1,
		MinHeight = 0.5, -- lower sides get no curve
	},
	-- Straight ahead of the arrival: a kicker over a gap onto a long landing
	-- ramp. At 220 a straight launch comes down on the landing ramp.
	Mega = {
		X = -300,
		LipZ = 450,
		Width = 40,
		RunwayZ = 860,
		KickRadius = 60,
		KickAngle = 35,
		KickSteps = 10,
		PadPlanks = 4,
		LaunchSpeed = 220,
		Gap = 260, -- from the kicker's lip to the top of the landing ramp
		LandWidth = 60,
		LandRadius = 500,
		LandAngle = 20,
		LandSteps = 16,
		DeckDepth = 10, -- flat top on the landing ramp
	},
	-- A pad strip into a vertical quarter pipe: straight up, then back down.
	Vert = {
		X = -700,
		BaseZ = 400, -- where the curve starts
		Width = 50,
		RunwayZ = 750,
		Radius = 40,
		Steps = 12,
		PadLength = 50,
		LaunchSpeed = 200,
		DeckDepth = 20,
	},
	-- A ramp all around the outside leads up to the rim from any side, with
	-- booster pads at its foot. Drop in, ride up any part of the wall, and the
	-- pads around its top launch the car up and out over the lip.
	Bowl = {
		X = 400,
		Z = -280,
		FloorRadius = 240,
		Radius = 120, -- with Angle 80, a wall about 99 studs high
		Angle = 80,
		-- Many small planks, so a car riding the wall crosses folds of about
		-- 3 degrees instead of bumping over bigger ones.
		Steps = 24,
		Slices = 144,
		PadPlanks = 4, -- per slice, at the top of the wall
		LaunchSpeed = 220,
		BermRun = 213, -- the outside ramp, from its foot in to the rim: about 25 degrees
		BermSteps = 8,
		BermSlices = 96,
		BoostSpeed = 190, -- the bottom ring of the outside ramp
		-- The Bowl Gap: take off anywhere from GapInside below the rim out to
		-- GapOutside past the outside ramp's foot, and come down in the same
		-- ring at least GapAngle degrees around.
		GapInside = 60,
		GapOutside = 60,
		GapAngle = 120,
	},
	-- A swing set: Count giant swings (Tuning.Swing) in a row, a kicker in
	-- front aiming at the seats, and a deck at each end of the row lined up
	-- with an end seat at the bottom of its swing. Unturned, the row runs
	-- along X and the kicker is on the +Z side; Turn turns the whole set
	-- about the middle of its pivot line (90 puts the kicker on the +X side,
	-- -90 on the -X side, which then needs X moved about 200 east).
	Swings = {
		X = -480,
		Z = -500, -- the middle of the pivot line
		Turn = 90, -- degrees
		Count = 3,
		Spacing = 60, -- between seat centers
		SeatHeight = 12, -- the seat's top face above the floor, hanging still
		StartAngles = { 35, -15, 20 }, -- degrees, so the seats swing out of step
		LegGap = 20, -- from the outer seats' edges to the legs
		LegSpread = 60, -- each leg's foot, out from the pivot line along Z
		LipDistance = 76, -- from the pivot line to the kicker's lip
		KickRadius = 40,
		KickAngle = 35,
		KickSteps = 8,
		PadPlanks = 3,
		LaunchSpeed = 110, -- lands about LipDistance on, near the bottom of the seats' swing
		RunwayLength = 200,
		DeckGap = 2, -- from the end seats' edges
		DeckLength = 40,
		DeckWidth = 30,
		RampLength = 60,
	},
	-- Tall walls with pads along the bottom of both, so a car rolling toward
	-- either wall is boosted up it and into the air, then comes back down on
	-- top of the same wall (PipeCatch) and rolls across to the other: back
	-- and forth.
	HalfPipe = {
		X = -700,
		Z = -470,
		FlatWidth = 60,
		Radius = 70,
		Angle = 94, -- the top plank tilts about 90.6, so cars leave it going straight up
		Steps = 14,
		Length = 800,
		PadPlanks = 3, -- per wall, from the bottom
		LaunchSpeed = 220,
		DeckDepth = 20,
		-- A car flying up off the top of a wall has its speed across the pipe
		-- set once so it comes down Inset studs inside that wall's lip (the
		-- hull's middle rides about 2.6 off the wall), and its spin across
		-- the pipe stopped so it comes back down wheels to the wall.
		Catch = {
			Inset = 3,
			Reach = 12, -- studs either side of the lip, across the pipe
			MinRise = 20, -- studs per second up
		},
	},
	-- Knocked flying by a car, back in place after Tuning.Props.ResetTime.
	Props = {
		ConeSpacing = 40,
		ConeStartZ = 820,
		ConeEndZ = 520,
		ConeX = 26, -- either side of the Mega Ramp's runway
		Benches = {
			{ X = -360, Z = 770, Turn = 0 },
			{ X = -240, Z = 770, Turn = 0 },
			{ X = -560, Z = 600, Turn = 90 },
			{ X = -440, Z = 600, Turn = 90 },
			{ X = -40, Z = 560, Turn = 90 },
			{ X = -600, Z = -30, Turn = 0 },
		},
	},
	Rails = {
		X = -500,
		StartZ = 650,
		Length = 500,
		Count = 3,
		Spacing = 30,
		Height = 3,
		PostSpacing = 50,
	},
	-- A ramp up to a deck, then stairs down toward -Z with a handrail to grind
	-- along each side. TopZ is where the stairs start, at the deck's edge.
	Stairs = {
		X = 450,
		TopZ = 700,
		Height = 30,
		Steps = 20,
		StepDepth = 6,
		Width = 40,
		DeckDepth = 40,
		RampLength = 140,
		RailHeight = 3, -- above the line of the step noses
		RailInset = 3, -- in from each side of the stairs
	},
	-- Two small kickers back to back with a flat deck between, for free play.
	Funbox = {
		X = -100,
		Z = 500,
		Width = 40,
		Radius = 60,
		Angle = 25,
		Steps = 8,
		DeckLength = 30,
	},
}

-- Dino Valley (ServerScriptService.Parks.Dino), the prehistoric park. X and
-- Z are studs from the park's center.
Tuning.Dino = {
	Thickness = 2,
	PayScale = 0.6,
	-- The brontosaurus (Bronto): drive up its tail from the ground, over its
	-- back and up its neck, and launch off the top of its head. The path
	-- leaves the tail tip at X, StartZ facing Heading degrees (0 faces -Z,
	-- positive turns left), from the park's northwest corner across to its
	-- southeast corner, the longest way to land. Its planks are its skin;
	-- the body hangs Depth under them, on legs at Hips and Shoulders (studs
	-- along the path). Every BoostEvery planks is a booster; the head's
	-- planks launch.
	Bronto = {
		X = -950,
		StartZ = 1050,
		Heading = -42,
		Step = 5,
		Start = { Width = 30, Depth = 2 },
		Segments = {
			{ Length = 150, Angle = 15, Width = 40, Depth = 14 }, -- the tail lifts off the ground
			{ Length = 150, Angle = 15, Width = 50, Depth = 30 },
			-- Over the hips, easing off 11 degrees over 150, a crest radius of
			-- about 780, so a car at 200 studs/s stays on.
			{ Length = 150, Angle = 4, Width = 60, Depth = 50 },
			{ Length = 150, Angle = 4, Width = 60, Depth = 55 }, -- the back
			{ Length = 300, Angle = 40, Width = 32, Depth = 22 }, -- the neck curves up
			{ Length = 36, Angle = 40, Width = 36, Depth = 20 }, -- the top of the head
		},
		Hips = 400,
		Shoulders = 570,
		LegSize = 24,
		BoostEvery = 6,
		BoostSpeed = 200,
		LaunchSpeed = 320,
		-- The back is rounded (Bronto.crown): flat over the middle Flat of
		-- its width, rolling down over Strips strips each side to Drop times
		-- the width below at the edges, so 6 down on the 60-wide back.
		Crown = { Flat = 0.5, Drop = 0.1, Strips = 3 },
		-- Cars pass through that skin and drive on an invisible track: flat
		-- over the middle Flat of the width, then a straight lip up each edge
		-- like the corkscrew track's, Height times the width high: 9 up on
		-- the back and about 5 on the neck, 37 degrees (the corkscrew's are
		-- 28), so it pushes a drifting car back in. More Strips curve it.
		-- The lips start flat at From studs along the path, where the tail
		-- starts to lift, and grow to full height over Grow, so a car still
		-- on the ground never meets them.
		Lip = { Flat = 0.6, Height = 0.15, Strips = 1, From = 30, Grow = 60 },
		-- Only for looks. Spots on the back from the tail tip to the neck,
		-- wrinkle bands across the neck from WrinklesFrom (studs along the
		-- path) every WrinkleEvery planks, and round scales along both edges
		-- every ScaleEvery studs.
		Spots = { Count = 70, From = 30, To = 600, MinSize = 3, MaxSize = 9, Seed = 65 },
		WrinklesFrom = 600,
		WrinkleEvery = 3,
		ScaleEvery = 12,
		-- The tail's tip, lying on the ground Height tall and swishing side to
		-- side (DinoTail, on each client). It starts where the path has risen
		-- to Height, as wide as the back there, and runs Length past the
		-- path's start in blocks about Length / Segments long, narrowing to
		-- TipWidth. Past the path's start it bends up to Swing degrees at the
		-- tip, once each way every Period seconds. Spots of the back's dark
		-- spots lie on it, and the back's booster stripes carry on along it.
		Tail = { Length = 90, Segments = 9, TipWidth = 4, Height = 1, Swing = 50, Period = 4, Spots = 6 },
	},
	-- Palm trees dotted about the park (Scatter): Count of them at least Gap
	-- apart, Edge in from the park's edges, and clear of the brontosaurus
	-- (BrontoClear from its line, tail to head) and the arrival point. Each
	-- trunk stands at least as tall as halfway up the brontosaurus's neck
	-- (Bronto.Segments[Neck], halfway between its bottom and top heights),
	-- plus up to Spread more at random. It is solid, bending over by up to
	-- Lean at the top; its fronds are only for looks. Driving or flying into a tree drops its coconuts onto
	-- the car (PropService): an invisible box round the trunk, Hit across so a car
	-- brushing it counts, and one round the fronds. In the air on a run it
	-- pays Tuning.Score.TargetPoints["Palm tree"]. Everything is back up
	-- after ResetTime seconds.
	Palms = {
		Count = 45,
		Seed = 12,
		Gap = 100,
		Edge = 80,
		BrontoClear = 80,
		ArrivalClear = 120,
		Neck = 5,
		Spread = 6,
		Lean = 10,
		TrunkSize = 10,
		TrunkSegments = 6,
		Fronds = 8,
		FrondLength = 50,
		Coconuts = 4,
		CoconutSize = 3,
		RollSpeed = 20, -- landed coconuts roll off at up to this, any way
		Hit = 20,
		ResetTime = 6,
		VolcanoClear = 30, -- past the volcano's lava lake
	},
	-- Bushes the raptors hide in, as many as Palms.Count, scattered with
	-- their own Seed over the same ground as the palms, so they fall near a
	-- tree only by chance. Each is Blobs leafy balls, MinWidth to MaxWidth
	-- across and MinHeight to MaxHeight tall. Cars drive straight through,
	-- and each client rustles a bush a car moves through (Bush).
	Bushes = {
		Seed = 31,
		Gap = 60,
		MinWidth = 18,
		MaxWidth = 26,
		MinHeight = 9,
		MaxHeight = 13,
		Blobs = 6,
		Rustle = {
			MinSpeed = 4,
			Rise = 5,
			Fade = 1.5,
			Tilt = 12,
			Rate = 2.5,
		},
	},
	-- Mounds of dirt with a flat top TopWidth by TopLength, Top high (Mound):
	-- Count of them scattered with their own Seed over the palms' ground,
	-- Gap apart, facing any way. Each reaches Spread out from its top in
	-- Rings, rounding each corner in CornerSteps, so a car drives up from any
	-- side. The top is an any-way launch pad, throwing a car whichever way it
	-- is going at LaunchSpeed, LaunchPitch degrees up. Nothing else stands
	-- within Room of its middle, and no palm within Room + PalmClear. A wreck
	-- or reset puts the car Approach studs out from the mound, facing its
	-- end. Bushes and dinos keep Clear from the mound.
	Mounds = {
		Count = 6,
		Seed = 47,
		Gap = 400,
		TopLength = 44,
		TopWidth = 14,
		Top = 8,
		Spread = 30,
		Rings = 5,
		CornerSteps = 2,
		LaunchSpeed = 200,
		LaunchPitch = 25,
		Approach = 30,
		Room = 90,
		PalmClear = 10,
		Clear = 10,
	},
	-- The volcano in the park's southwest corner (Volcano): a hollow blocky
	-- cone of Tiers, each a ring of blocks at most BlockWidth across, Shell
	-- thick, stepping in from BaseRadius at the foot to TopRadius at the rim,
	-- Height up. Tops stand up to Jitter higher, so the ledges look rocky.
	-- Its middle is at X, Z in the park, its front facing Heading (degrees,
	-- 0 faces -Z, positive turns left), toward the park's middle. A round
	-- tube shaped like Tuning.City.Tunnels climbs inside (Tunnel.volcano,
	-- Climb; SliceAngle degrees of turn per ring of planks). Its mouth is
	-- set into the foot in front, Climb.Inset from the middle, on the line
	-- Climb.Radius to the right of it, at the end of a rock Causeway across
	-- the lava lake that rings the foot out to Lake.Radius. Round the tube
	-- the cone's blocks are left out Slot.Half each side, on the tiers
	-- below Slot.Top, and rebuilt in blocks at most Slot.Column wide, with a
	-- face on each tier's step that fits round the tube. The tube comes up
	-- through the crater floor under a rock dome that steps in DomeStep at
	-- a time as the tube inside sinks, and out level along a rock path
	-- PathWidth wide to the vent, which erupts the car out of the crater;
	-- the rest of the floor is lava, in strips StripWidth wide. Rivers run
	-- lava down the outside from the rim, Down tiers, at Yaw degrees round
	-- from the back.
	Volcano = {
		X = -520,
		Z = -620,
		Heading = -135,
		Seed = 7,
		Cone = {
			BaseRadius = 400,
			TopRadius = 230,
			Height = 285,
			TierHeight = 18,
			Shell = 40,
			BlockWidth = 50,
			Jitter = 5,
		},
		Climb = {
			Radius = 100,
			Pitch = 72,
			Loops = 2,
			Inset = 368, -- the foot, where the slot's far side meets it
			LevelRun = 80, -- just the mouth on the crater floor
			Outside = 33,
			FloorThickness = 2,
			SliceAngle = 7.5,
		},
		Crater = {
			PathWidth = 80,
			StripWidth = 12,
			DomeStep = 12,
			-- The vent: a short ramp on the path Run past the tube's mouth,
			-- curving up to Angle degrees round Radius in Steps planks. An
			-- invisible box over it (Volcano.boostZone) throws any car that
			-- comes out of the tube Angle degrees up at exactly LaunchSpeed,
			-- whatever its speed or which way up it is, so nothing past the
			-- mouth can be reached. Angle sets this launch alone.
			Vent = {
				Run = 4,
				Radius = 12,
				Angle = 70,
				Steps = 8,
				LaunchSpeed = 420,
				ZoneFrom = 10,
				ZonePast = 10,
				ZoneWidth = 120,
				ZoneHeight = 120,
			},
		},
		Slot = { Half = 56, Top = 63, Column = 10 },
		-- In front of the vent the crater wall above the floor is only Shell
		-- thick (Cone.Shell elsewhere), Half degrees either side of where the
		-- vent's line meets the rim, so it stands back from an eruption.
		Breach = { Half = 30, Shell = 15 },
		-- Only for looks, on each client (VolcanoEruption): when a car flies
		-- up off the vent faster than UpSpeed, Spray drops of lava and Smoke
		-- puffs burst out of the vent, at most every Cooldown seconds per car.
		-- Delay seconds later, behind the car, the crater erupts for Duration
		-- seconds (another launch makes it last longer): a flash FlashSize
		-- across and a shock ring RingSize across, a boom, a light Glow bright
		-- fading over GlowTime after it ends, a fountain of FountainRate lava
		-- drops a second FountainSize across at FountainMinSpeed to
		-- FountainMaxSpeed, RockRate glowing lumps a second MinRock to MaxRock
		-- across at MinSpeed to MaxSpeed within Spread degrees of straight up,
		-- gone after RockTime, and PuffRate balls of fire a second that climb
		-- PuffRise up the column, growing to PuffSize and cooling to smoke
		-- over PuffTime. AshRate balls of dark smoke a second climb AshRise,
		-- growing to AshSize over AshTime, the top leaning AshLean back from
		-- the way cars are thrown so it doesn't hide them, and keep coming
		-- AshLinger after the eruption ends. Starting BoltStart after the
		-- blast, BoltRate lightning bolts a second strike from BoltLow to
		-- BoltHigh up the column down onto the cone, BoltWidth thick, BoltTime
		-- long, in BoltSegments pieces wandering BoltReach, each with a branch
		-- and a crack of thunder.
		-- While the car flies off the vent, the camera (EruptionCamera) swings
		-- Above over the car and Back behind it, looking down between the car
		-- and the crater, so both are in view. See Volcano.Watch for its times.
		Watch = { EaseIn = 0.5, Hold = 4.5, EaseOut = 1.2, Above = 40, Back = 6, Grace = 0.5 },
		-- Smoke rising from the whole crater all the time (VolcanoEruption,
		-- on each client): Rate puffs a second, MinSize to MaxSize across as
		-- they grow, rising at MinRise to MaxRise studs a second, drifting
		-- Drift studs a second faster each second toward +X, lasting about
		-- Lifetime seconds. Thickness is how see-through they are at their
		-- thickest, 0 solid to 1 gone. EruptRate puffs a second while it erupts.
		Smoke = {
			Rate = 6,
			EruptRate = 60,
			MinSize = 40,
			MaxSize = 100,
			MinRise = 15,
			MaxRise = 35,
			Drift = 1.5,
			Lifetime = 14,
			Thickness = 0.3,
		},
		Eruption = {
			UpSpeed = 120,
			Spray = 120,
			Smoke = 30,
			Cooldown = 2,
			Delay = 0.5,
			Duration = 6,
			FlashSize = 420,
			FlashTime = 0.6,
			RingSize = 1200,
			RingTime = 1.4,
			BoomId = "rbxassetid://9125484367",
			BoomVolume = 2,
			BoomReach = 3000,
			Glow = 20,
			GlowRange = 60,
			GlowTime = 2,
			FountainRate = 200,
			FountainSize = 14,
			FountainMinSpeed = 200,
			FountainMaxSpeed = 450,
			RockRate = 14,
			MinRock = 3,
			MaxRock = 14,
			MinSpeed = 200,
			MaxSpeed = 520,
			Spread = 22,
			RockTime = 7,
			PuffRate = 10,
			PuffRise = 650,
			PuffSize = 190,
			PuffSpread = 90,
			PuffTime = 7,
			Fire = Color3.fromRGB(255, 120, 30),
			PuffSmoke = Color3.fromRGB(58, 50, 46),
			AshRate = 10,
			AshRise = 800,
			AshSize = 280,
			AshSpread = 130,
			AshLean = 160,
			AshTime = 10,
			AshLinger = 4,
			AshClear = 0.4,
			Ash = Color3.fromRGB(38, 34, 33),
			BoltStart = 1,
			BoltRate = 2,
			BoltLow = 300,
			BoltHigh = 650,
			BoltWidth = 5,
			BoltTime = 0.3,
			BoltSegments = 12,
			BoltReach = 60,
			BoltColor = Color3.fromRGB(200, 220, 255),
			ThunderPitch = 1.5,
			ThunderVolume = 1,
		},
		Causeway = { Width = 110 },
		Lake = { Radius = 500, BlockWidth = 60 },
		-- A ring of boulders round the lake's outside edge, Depth deep and
		-- MinHeight to MaxHeight tall, at most Width across, with no gaps a
		-- car fits through, open at the causeway. A car slower than BreakSpeed
		-- bumps off; a faster one smashes through (PropService), taking
		-- Tuning.Toughness.BoulderDamagePerSpeed over it, and the boulder is
		-- back after ResetTime.
		Boulders = {
			Width = 14,
			Depth = 10,
			MinHeight = 5,
			MaxHeight = 10,
			BreakSpeed = 120,
			ResetTime = 5,
		},
		Rivers = {
			{ Yaw = 125, Down = 9 },
			{ Yaw = 215, Down = 6 },
			{ Yaw = 290, Down = 11 },
		},
	},
	-- The plant eater NPCs (Grazer, run by Parks.DinoGrazers on the server):
	-- each Herd entry is a dino car Look, drawn Scale times its car's size
	-- (DinoNpcLook; an entry's own Scale, if it has one), starting at X, Z
	-- facing Heading, picking spots to walk to from its Seed. An entry's
	-- Brain numbers take the place of the shared ones below, for a dino of
	-- another size. They roam wherever the palm trees may stand and run
	-- from cars; Grazer says what each number does. RunSpeed is well under
	-- every car's top speed, so a car can always catch one. Body is how far
	-- its middle stays from the trees' edges and keep-outs. A car crashes into
	-- one (DinoBump) when its hull's middle comes within Hit.Radius of the
	-- line from Hit.Back behind its middle to Hit.Front ahead, up to
	-- Hit.Height high; the tail doesn't count.
	Grazers = {
		Scale = 9,
		Herd = {
			{
				Look = "Brachiosaurus",
				X = -400,
				Z = 200,
				Heading = 120,
				Seed = 21,
				Scale = 27, -- about 270 long and 225 tall
				Hit = { Front = 153, Back = 108, Radius = 90, Height = 225 },
				Brain = {
					Body = 150,
					GoalReach = 120,
					RoamRadius = 1000,
					Sight = 360,
					Calm = 780,
					FleeAhead = 450,
				},
			},
			{
				Look = "Triceratops",
				X = 300,
				Z = -500,
				Heading = -60,
				Seed = 22,
				Hit = { Front = 51, Back = 33, Radius = 30, Height = 48 },
			},
		},
		-- After a car crashes into an NPC, seconds before that car can again.
		HitRest = 2,
		-- Studs a second a car must be going for touching an NPC to count as
		-- a crash, so a parked car doesn't keep knocking it.
		HitSpeed = 20,
		-- Only for sounds (DinoNpcLook). Each footfall thuds (Step), louder
		-- the bigger its stride, heard out to Hearing. Starting to run from a
		-- car, or the Spinosaurus starting a chase, it calls (Call: the
		-- T-Rex's roar). Pitch by Look, bigger dinos deeper.
		Sounds = {
			Step = { Id = "rbxassetid://9113480917", Volume = 0.7, Hearing = 500 },
			Call = { Id = "rbxassetid://9125474229", Volume = 1, Hearing = 900 },
			Pitch = {
				Brachiosaurus = { Step = 0.3, Call = 0.3 },
				Triceratops = { Step = 0.55, Call = 0.9 },
				Spinosaurus = { Step = 0.5, Call = 0.6 },
			},
		},
		WalkSpeed = 10,
		RunSpeed = 45,
		Accel = 40,
		TurnRate = 90,
		Sight = 120,
		Calm = 260,
		RoamRadius = 400,
		GoalReach = 40,
		GoalTime = 30,
		Body = 75,
		AirHeight = 8,
		StumbleTime = 1.5,
		FleeAhead = 150,
	},
	-- The T-Rex (Rex, run by Parks.DinoRex on the server): roams wherever
	-- the palm trees may stand, starting at X, Z facing Heading, picking
	-- spots to walk to from Seed, and hunts cars. Rex says what each number
	-- does. Speeds are studs per second; RunSpeed is under every car's top
	-- speed (80 at the bottom of the ladder), so a car that keeps going gets
	-- away. Body is how far its middle stays from the trees' edges and
	-- keep-outs. Reach and BiteHeight are how far ahead of its hips and how
	-- high its jaws snap. A car it catches is lifted and shaken for Grip
	-- seconds with no harm done: EscapeJets seconds of jets in that time, or
	-- a SlipChance roll at its end, drop it free and level, and the T-Rex
	-- rests Stun seconds. Otherwise it is chewed for Chew seconds, its
	-- toughness draining evenly to a wreck (ScoreService), and the T-Rex
	-- rests Rest seconds once it is gone.
	Rex = {
		X = 550,
		Z = 650,
		Heading = 45,
		Seed = 3,
		WalkSpeed = 20,
		RunSpeed = 70,
		Accel = 40,
		TurnRate = 50,
		Sight = 300,
		Lose = 500,
		RoamRadius = 500,
		GoalReach = 30,
		GoalTime = 40,
		Body = 60,
		Neck = 40,
		Reach = 120,
		BiteHeight = 110,
		Cone = 40,
		WindUp = 0.6,
		AirWindUp = 0.25,
		Snap = 0.2,
		Recover = 1.2,
		Rest = 2,
		Grip = 1.5,
		EscapeJets = 0.6,
		SlipChance = 0.3,
		Stun = 3,
		Chew = 2,
		Bite = 16,
		AirHeight = 8,
		Gravity = Tuning.World.Gravity,
		-- Where its head goes, in the frame of its hips on the ground facing
		-- -Z (Parks.DinoRex moves it; TRexLook draws it). It stands at Rest,
		-- looking away from Shoulders; pulls Back over a lunge's wind-up; and
		-- holds a car lower, at Hold, tipped HoldTip degrees nose down. A
		-- held car's middle is CarDrop under the head and as far out its
		-- front as leaves the back CarIn studs of the car in its mouth; a
		-- snap brings that spot to the bite.
		Head = {
			Size = Vector3.new(20, 17, 36),
			Rest = Vector3.new(0, 90, -76),
			Back = Vector3.new(0, 102, -58),
			Shoulders = Vector3.new(0, 86, -44),
			Hold = Vector3.new(0, 78, -80),
			HoldTip = -20,
			CarDrop = 4,
			CarIn = 2,
		},
		-- How it is drawn on each client (TRexLook), only for looks. It
		-- glides after the server's T-Rex, Smooth per second. Each foot
		-- steps Stride studs (MinStride standing, growing StridePerSpeed for
		-- each stud per second to MaxStride), lifting Lift high. The jaw
		-- opens JawOpen degrees for a lunge, Grip holding a car and ChompOpen
		-- at the top of each chomp, ChompRate times a second. The tail
		-- sways TailSway degrees each way TailRate times a second. Spotting a
		-- car, it roars: the raptors' screech (Raptors.Look.Screech) played
		-- RoarPitch times as fast, so deeper, heard out to RoarHearing studs.
		Look = {
			Roar = "rbxassetid://9125474229",
			RoarPitch = 0.5,
			RoarVolume = 1,
			RoarHearing = 600,
			Smooth = 15,
			MinStride = 16,
			MaxStride = 50,
			StridePerSpeed = 0.6,
			Lift = 10,
			JawOpen = 35,
			Grip = 8,
			ChompOpen = 25,
			ChompRate = 3,
			TailSway = 8,
			TailRate = 0.5,
		},
	},
	-- The Spinosaurus NPC, which hunts cars the way the T-Rex does (Rex, run
	-- through Parks.DinoRex): the numbers below mean what they do in
	-- Tuning.Dino.Rex. It looks like its dino car, Tuning.Dino.Grazers.Scale
	-- times bigger (DinoNpcLook), about 135 long, so it walks the trees' ground
	-- from X, Z facing Heading. Its Head is where its
	-- drawn head is at that size, and the whole Spinosaurus is drawn following
	-- it, so a lunge throws its body forward and a held car shakes it all.
	Spino = {
		X = -600,
		Z = 700,
		Heading = 200,
		Seed = 23,
		WalkSpeed = 12,
		RunSpeed = 55, -- slower than every car
		Accel = 40,
		TurnRate = 70,
		Sight = 200,
		Lose = 320,
		RoamRadius = 400,
		GoalReach = 40,
		GoalTime = 30,
		Body = 75,
		Neck = 36,
		Reach = 90,
		BiteHeight = 60,
		Cone = 40,
		WindUp = 0.5,
		AirWindUp = 0.2,
		Snap = 0.2,
		Recover = 1.2,
		Rest = 3,
		Grip = 1.5,
		EscapeJets = 0.6,
		SlipChance = 0.3,
		Stun = 3,
		Chew = 2,
		Bite = 24,
		AirHeight = 8,
		Gravity = Tuning.World.Gravity,
		Head = {
			Size = Vector3.new(22, 24, 33),
			Rest = Vector3.new(0, 26.25, -36.45),
			Back = Vector3.new(0, 31.5, -27),
			Shoulders = Vector3.new(0, 26.25, -6),
			Hold = Vector3.new(0, 21, -39),
			HoldTip = -15,
			CarDrop = 6,
			CarIn = 6,
		},
		-- Only ChompRate is used: how often its jaws chomp while it chews.
		Look = { ChompRate = 3 },
		-- Its body for crashes, as in Tuning.Dino.Grazers.Herd.
		Hit = { Front = 54, Back = 39, Radius = 30, Height = 51 },
	},
	-- The pterodactyl (Ptero; Parks.DinoPtero runs it). It perches on a
	-- rock spire at X, Z in the park facing Heading degrees, takes off after
	-- PerchTime and circles CruiseHeight up at CruiseSpeed, over the same
	-- ground as the T-Rex. It swoops on a car on the ground within Sight:
	-- Warn seconds of warning, then a dive up to DiveSpeed that drops up to
	-- DiveDrop studs a second; its talons within Grab of the car's top grab
	-- it. A car that takes off, gets past Lose or lasts SwoopTime of diving
	-- gets away, and it flies Recover seconds before hunting again. A grabbed
	-- car is carried round a spiral CarryRadius across, kept CarryEdge
	-- inside the park, at CarrySpeed, climbing CarryClimb studs a second to
	-- CarryHeight above the floor, and dropped there. EscapeJets seconds of
	-- jets drop it sooner, and FumbleChance of grabs fumble it somewhere
	-- between FumbleFrom and FumbleTo up. The drop starts a run, its height
	-- counted from the ground, paying PayScale of its cash, and no hits count
	-- for DropGrace seconds while the driver's game takes the car back. Then
	-- it flies home and perches.
	-- The spire stands Spire.Height, in Tiers of rock blocks from
	-- BaseWidth to TopWidth across, a nest NestWidth across on top; the
	-- T-Rex and the palms keep Clear past its foot.
	-- A ledge winds up it (Spire): no lip, climbing Pitch studs a turn and
	-- narrowing from StartWidth to EndWidth, cars being 6 wide, up to a flat
	-- platform PlatformRadius from the middle. Fall off and it is back to the
	-- ground. A car that gets to the top, within SnatchReach of the perch flat
	-- and SnatchHeight above it, brings the pterodactyl straight back to grab
	-- it.
	Ptero = {
		X = 950,
		Z = 700,
		Heading = 55,
		Seed = 4,
		Spire = {
			Height = 250,
			Tiers = 10,
			BaseWidth = 90,
			TopWidth = 40,
			Twist = 25, -- most degrees a tier turns from the one below
			NestWidth = 50,
			NestSticks = 10,
			Clear = 40,
			Ledge = {
				Pitch = 50,
				StartWidth = 20,
				EndWidth = 11,
				StepsPerTurn = 60,
				Thickness = 2,
				Clear = 1,
				Into = 18,
				PlatformRadius = 50,
				PlatformTurn = 0.75,
				Start = math.pi,
			},
		},
		SnatchReach = 55,
		SnatchHeight = 12,
		CruiseHeight = 300,
		CruiseSpeed = 70,
		TurnRate = 40,
		Accel = 60,
		ClimbRate = 40,
		Edge = 250,
		GoalReach = 60,
		GoalTime = 30,
		Sight = 400,
		AirHeight = 8,
		Warn = 1.5,
		DiveSpeed = 150,
		DiveTurnRate = 90,
		DiveDrop = 150,
		SwoopTime = 6,
		Lose = 600,
		Grab = 14,
		CarTop = Tuning.Chassis.HullSize.Y / 2,
		Recover = 5,
		CarryHeight = 800,
		CarryClimb = 110,
		CarrySpeed = 90,
		CarryRadius = 150,
		CarryEdge = 450,
		EscapeJets = 0.6,
		FumbleChance = 0.3,
		FumbleFrom = 250,
		FumbleTo = 650,
		PerchTime = 10,
		PerchReach = 20,
		PayScale = 0.6,
		DropGrace = 1,
		-- How it is drawn on each client (PteroLook), only for looks. It
		-- glides after the server's pterodactyl, Smooth per second, banks
		-- into turns up to MostBank degrees and tips up or down with its
		-- climb up to MostPitch. Its wings beat FlapRate times a second,
		-- FlapAngle degrees each way, faster and harder carrying a car, swept
		-- back in a dive and folded on its perch. Its shadow, ShadowSize
		-- across, lies on the ground under it, darker the lower it flies.
		-- Starting a swoop, it screeches (Screech, a Pro Sound Effects
		-- pterodactyl screech, played ScreechPitch times as fast), heard out
		-- to ScreechHearing studs.
		Look = {
			Screech = "rbxassetid://9125474505",
			ScreechPitch = 1,
			ScreechVolume = 1,
			ScreechHearing = 800,
			Smooth = 12,
			MostBank = 40,
			MostPitch = 35,
			FlapRate = 0.9,
			FlapAngle = 22,
			CarryFlapRate = 1.8,
			CarryFlapAngle = 35,
			ShadowSize = 36,
		},
	},
	-- Packs of three velociraptors that hide behind the mounds or in the
	-- bushes and ambush cars (Raptors; Parks.DinoRaptors runs them). Speeds
	-- are studs a second: WalkSpeed between covers, SneakSpeed slipping
	-- round a mound or heading back, RunSpeed chasing, all at most Accel
	-- studs a second faster each second and turning TurnRate degrees a
	-- second. Distances are studs. A raptor stays Body inside the palms'
	-- ground and clear of its keep-outs, though not of the mounds. Seconds:
	-- BiteEvery, PinTime, ChaseTime, Rest, Cooldown (how long a pack leaves
	-- a car it attacked alone), and StayMin to StayMax (how long it stays at
	-- a cover with no car near). A car is in the air with nothing
	-- under its middle within AirProbe. A latched raptor sits at its
	-- Slots spot in its car's frame (a pinned player's root's for Pin), its
	-- middle Stand above the ground otherwise. Each bite takes BiteDamage of
	-- the car's full toughness (ScoreService). Shaking a pack off pays
	-- ShakeBonus cash at once, and surviving its bites SurviveBonus.
	Raptors = {
		Packs = 3,
		Seed = 21,
		WalkSpeed = 30,
		SneakSpeed = 45,
		RunSpeed = 110,
		Accel = 300,
		TurnRate = 540,
		Body = 4,
		Watch = 400,
		Ambush = 120,
		HideGap = 8,
		Spacing = 9,
		Wide = 12,
		ViaReach = 8,
		Lead = 0.3,
		LatchReach = 10,
		ChaseTime = 6,
		Lose = 250,
		StopSpeed = 4,
		BiteEvery = 1,
		Bites = 5,
		PinTime = 2.5,
		Rest = 5,
		Cooldown = 20,
		StayMin = 30,
		StayMax = 60,
		BiteDamage = 0.05,
		ShakeBonus = 150,
		SurviveBonus = 100,
		AirProbe = 6,
		Stand = 3.5,
		Slots = {
			Roof = Vector3.new(0, 3.5, 0),
			Hood = Vector3.new(0, 3, -4.5),
			Trunk = Vector3.new(0, 3, 4.5),
			Left = Vector3.new(-7, 0.5, 0),
			Right = Vector3.new(7, 0.5, 0),
			Pin = Vector3.new(0, 0, -3),
		},
		-- How each client draws them (RaptorLook): the riding raptors' blocks
		-- (CarVisuals) Scale times bigger, gliding after the server's part
		-- Smooth per second, and onto a car over LatchBlend seconds. Running,
		-- a stride is Stride studs, the legs swing LegSwing degrees and the
		-- body bobs Bob studs, both full by FullSpeed. The tail sways TailSway
		-- degrees TailRate times a second, more running. Crouching drops the
		-- body Crouch studs. A bite opens the jaw JawOpen degrees for BiteOpen
		-- seconds, then snaps it shut over BiteSnap. Springing an ambush, each
		-- screeches (Screech, played MinPitch to MaxPitch times as fast, up to
		-- ScreechDelay seconds apart); each bite snaps (Snap, played
		-- SnapMinPitch to SnapMaxPitch times as fast). Both are Pro Sound
		-- Effects sounds, heard out to Hearing studs.
		Look = {
			Scale = 3.2,
			Smooth = 15,
			LatchBlend = 0.2,
			Stride = 10,
			LegSwing = 40,
			Bob = 0.5,
			FullSpeed = 60,
			TailSway = 12,
			TailRate = 1.2,
			Crouch = 0.9,
			JawOpen = 40,
			BiteOpen = 0.15,
			BiteSnap = 0.1,
			Screech = "rbxassetid://9125474229",
			ScreechVolume = 0.8,
			MinPitch = 1.15,
			MaxPitch = 1.45,
			ScreechDelay = 0.3,
			Snap = "rbxassetid://9119056795",
			SnapVolume = 0.35,
			SnapMinPitch = 0.75,
			SnapMaxPitch = 0.9,
			Hearing = 300,
		},
	},
	-- The lagoon (Lagoon), a jungle on the park's annex behind the volcano
	-- (Tuning.Map), its ground sculpted in Roblox terrain. Points are in the
	-- park's space, like the rest of Tuning.Dino. A shallow river winds from
	-- a spring behind the volcano east into a deep round lake; Surface is
	-- the water's top, below the grass, so the river is Depth + Surface
	-- deep and the lake Depth + Surface in the middle. Bare ground runs Shore
	-- studs back from the water. Bumps are scattered on the dry ground, their
	-- feet Clear of the water.
	Lagoon = {
		Seed = 61,
		Surface = -1,
		Shore = 14,
		River = {
			Points = {
				{ X = -760, Z = -1360 },
				{ X = -560, Z = -1560 },
				{ X = -280, Z = -1470 },
				{ X = -20, Z = -1720 },
				{ X = 260, Z = -1640 },
				{ X = 500, Z = -1800 },
				{ X = 800, Z = -1850 },
			},
			Step = 20,
			BedHalf = 18,
			Bank = 14,
			Depth = 5,
		},
		Lake = { X = 800, Z = -1850, Radius = 220, Depth = 51 },
		Bumps = {
			Count = 120,
			Gap = 45,
			MinRadius = 14,
			MaxRadius = 40,
			MinHeight = 2,
			MaxHeight = 6,
			Clear = 15,
		},
		-- The tall jungle trees (Jungle): a tree line along the edge with the
		-- valley with its Gaps open as the ways in (X along the edge, in the
		-- park's space; one right behind the volcano), and Count more
		-- scattered over the lagoon. Their crowns join into a leaf roof about
		-- Roof up. Trunks and branches are solid; leaves are only for looks,
		-- and push on a car in them (Tuning.Leaves).
		Jungle = {
			Seed = 67,
			Count = 260,
			Gap = 75,
			Edge = 25,
			Clear = 10,
			Roof = 80,
			RoofSpread = 6,
			CrownThick = 16,
			MinCrown = 45,
			MaxCrown = 65,
			MinTrunk = 6,
			MaxTrunk = 10,
			Line = {
				Inset = 15,
				Step = 16,
				Jitter = 4,
				Gaps = {
					{ X = -1000, Width = 90 },
					{ X = -520, Width = 90 },
					{ X = 250, Width = 90 },
					{ X = 800, Width = 90 },
				},
			},
		},
		-- Shorter palms under the leaf roof, built like the valley's
		-- (Tuning.Dino.Palms), MinHeight to MinHeight + Palms.Spread tall.
		-- They stand Clear of the water and TreeClear of the jungle trees.
		Palms = {
			Seed = 71,
			Count = 24,
			Gap = 60,
			MinHeight = 34,
			Clear = 6,
			TreeClear = 20,
		},
		-- Plants under the jungle trees (Undergrowth), only for looks: cars
		-- drive through them, and each client rustles the ferns, tree ferns,
		-- cycads and reeds as a car moves through (BushRustle, with
		-- Tuning.Dino.Bushes.Rustle). Size is how far each reaches out.
		Undergrowth = {
			Seed = 73,
			TrunkClear = 4,
			-- Solid mossy rocks, Size the half width of the biggest, each in an
			-- invisible hit box that pays a Mossy boulder target to a run that
			-- crashes into it in the air (PropService, ScoreService).
			Boulders = { Count = 45, Gap = 55, MinSize = 5, MaxSize = 11 },
			TreeFerns = { Count = 60, Gap = 45, MinSize = 8, MaxSize = 12 },
			Cycads = { Count = 70, Gap = 40, MinSize = 5, MaxSize = 8 },
			Ferns = { Count = 550, Gap = 16, MinSize = 7, MaxSize = 14 },
			Reeds = { Count = 160, Gap = 12, MinSize = 3, MaxSize = 5, Wet = 1.5, Dry = 1 },
			LilyPads = { Count = 140, Gap = 9, MinSize = 2.5, MaxSize = 5.5, Shallow = 1.5 },
			Vines = { Share = 0.6, MinLength = 15, MaxLength = 45, Reach = 0.7 },
		},
		-- Roots fanning out from the foot of a Share of the scattered jungle
		-- trees, Count each, MinLength to MaxLength long and Thick across,
		-- half sunk, rising toward the trunk. Solid, so they toss a car.
		Roots = { Share = 0.5, Count = 3, MinLength = 8, MaxLength = 14, Thick = 2.4 },
		-- Kicker ramps on the river's banks (Kickers): dirt launch pads Rise
		-- degrees up that push a car up to Speed, and slow a faster one down
		-- to it, so every hop across the river lands in its lane, low under
		-- the leaf roof. Thick reaches down from the ramp's top to under the
		-- ground at its lip.
		Kickers = {
			Count = 6,
			From = 0.08,
			To = 0.8,
			Edge = 2,
			Length = 16,
			Width = 12,
			Back = 40,
			Landing = 40,
			LaneClear = 6,
			Rise = 20,
			Speed = 115,
			Thick = 8,
		},
		-- Spinosauruses that live in the water (LagoonSpinos), hunting like
		-- the valley's with its numbers (Tuning.Dino.Spino), but only within
		-- Bank of the river's banks and the lake's rim, and roaming only in
		-- the water, HomeIn inside them. In the water their feet sink Sink
		-- under its top, so only the sail shows, easing up and down Rise of
		-- the way a second. Each starts at X, Z (the park's space) in its own
		-- swamp colors. Only used while the game runs.
		Spinos = {
			Bank = 60,
			HomeIn = 14,
			Sink = 40,
			Rise = 1.5,
			List = {
				{
					X = -560,
					Z = -1560,
					Heading = 90,
					Skin = Color3.fromRGB(58, 84, 52),
					Stripe = Color3.fromRGB(92, 116, 68),
					Belly = Color3.fromRGB(150, 160, 120),
					Sail = Color3.fromRGB(70, 98, 58),
				},
				{
					X = 260,
					Z = -1640,
					Heading = 270,
					Skin = Color3.fromRGB(88, 70, 48),
					Stripe = Color3.fromRGB(118, 98, 66),
					Belly = Color3.fromRGB(172, 152, 118),
					Sail = Color3.fromRGB(100, 82, 58),
				},
				{
					X = 800,
					Z = -1850,
					Heading = 180,
					Skin = Color3.fromRGB(84, 102, 62),
					Stripe = Color3.fromRGB(56, 76, 46),
					Belly = Color3.fromRGB(160, 168, 126),
					Sail = Color3.fromRGB(96, 116, 70),
				},
			},
		},
		-- Raptor packs that hide in the lagoon's ferns, hunting like the
		-- valley's with its numbers (Tuning.Dino.Raptors), each starting in
		-- the fern nearest its Start (the park's space). Only used while the
		-- game runs.
		Raptors = {
			Starts = {
				{ X = -650, Z = -1950 },
				{ X = 350, Z = -1450 },
			},
		},
		-- Bones hidden around the lagoon (LagoonBones, Parks.DinoBones): Ferns
		-- under ferns, River on the river's bed, Lake on the lake's bed, each
		-- worth one bone. Each player grabs each one once, and it is back for
		-- them Respawn seconds later. Laid out whenever a server starts.
		Bones = {
			Seed = 79,
			Ferns = 14,
			River = 8,
			Lake = 6,
			Gap = 80,
			Respawn = 180,
		},
	},
}

-- What the lagoon's leaf roof does to a car flying into it (Jungle), outside
-- Tuning.Dino so changing it doesn't mark the frozen park as out of date:
-- drags it back, pushes it down, and weakens its jets.
Tuning.Leaves = {
	Drag = 2.5,
	Sink = 0.6,
	Jets = 0.3,
}

-- How the lagoon's water treats a car (Wading), outside Tuning.Dino so
-- changing it doesn't mark the frozen park as out of date. The hull's middle
-- sits about 2 above the ground, so on the river's bed the car is about
-- four fifths in, and in the lake all the way. Splash drops and mist are
-- for the biggest splash; smaller ones throw fewer. Under shows how the
-- screen looks with the camera under the water.
Tuning.Wading = {
	Soak = 6,
	Lift = 0.7,
	Drag = 0.6,
	RiseDrag = 2.5,
	TopSpeed = 0.5,
	Jets = 0.4,
	SplashSpeed = 25,
	SplashFull = 120,
	SprayRate = 80,
	Splash = { Drops = 120, Mist = 30 },
	Bubbles = 10, -- a second, off a car all the way under
	Under = {
		Tint = Color3.fromRGB(120, 175, 150),
		Saturation = -0.3,
		Brightness = -0.1,
		Blur = 8,
	},
}

-- The lagoon's sounds on each client (LagoonFx, LagoonWater), from Pro Sound
-- Effects in the Creator Store. A splash plays where a car goes in, louder
-- the bigger it is, heard out to Hearing studs. Jungle loops while the
-- camera is in the lagoon, and Underwater while it is under the water, each
-- fading in or out over Fade seconds; under the water the jungle drops to
-- UnderJungle of its volume.
Tuning.LagoonSounds = {
	Splash = { Id = "rbxassetid://9120585530", Volume = 0.8, Pitch = 1, Hearing = 250 },
	Jungle = { Id = "rbxassetid://9112803021", Volume = 0.35 },
	Underwater = { Id = "rbxassetid://9112889907", Volume = 0.5 },
	Fade = 1.5,
	UnderJungle = 0.2,
}

-- Each park's background loop (ParkSounds), keyed by its Tuning.Map.Areas
-- Id: it fades in over Fade seconds while the camera is over that area and
-- out when it leaves, quieter high above the park (Ambience.heightShare,
-- heights above the floor).
Tuning.ParkSounds = {
	Loops = {
		City = { Id = "rbxassetid://9112891671", Volume = 0.4 }, -- Urban Traffic 3
		Scrapyard = { Id = "rbxassetid://9112838931", Volume = 0.35 }, -- Oil Refinery Ambience 2
	},
	Fade = 1.5,
	Height = { Full = 300, Quiet = 900, Least = 0.3 },
}

-- The first-session tutorial (Tutorial, TutorialHints). One prompt shows at a
-- time, naming the player's own controls. The arrow floats Arrow.Height above
-- the start of the hub ramp while the player should head for it.
Tuning.Tutorial = {
	DriveSpeed = 20, -- studs per second with the gas held to finish Drive
	JetHold = 0.5, -- seconds of jets in a run to finish Jets
	TiltInput = 0.5, -- how far a steer, gas, brake, or stick input counts as tilting
	TiltHold = 0.5, -- seconds of tilting in a run to finish Tilt
	FinishTime = 5, -- seconds the last line shows
	Arrow = { X = 0, Z = Tuning.TestPark.RampStartZ, Height = 30 },
	Text = {
		Drive = { Keyboard = "Hold W to drive", Gamepad = "Hold RT to drive", Touch = "Push the stick up to drive" },
		Ramp = {
			Keyboard = "Steer with A and D. Hit the ramp!",
			Gamepad = "Steer with the left stick. Hit the ramp!",
			Touch = "Steer with the stick. Hit the ramp!",
		},
		Again = { Keyboard = "Hit the ramp again!", Gamepad = "Hit the ramp again!", Touch = "Hit the ramp again!" },
		Jets = { Keyboard = "Hold SHIFT for jets!", Gamepad = "Hold A for jets!", Touch = "Hold JETS!" },
		Tilt = {
			Keyboard = "A and D spin. W and S tip the nose.",
			Gamepad = "The left stick spins and tips the nose.",
			Touch = "The stick spins and tips the nose.",
		},
		Land = {
			Keyboard = "Land it or crash it. Both pay!",
			Gamepad = "Land it or crash it. Both pay!",
			Touch = "Land it or crash it. Both pay!",
		},
		Earn = {
			Keyboard = "Airtime, tricks, and crashes pay cash. Go again!",
			Gamepad = "Airtime, tricks, and crashes pay cash. Go again!",
			Touch = "Airtime, tricks, and crashes pay cash. Go again!",
		},
		Open = {
			Keyboard = "You can buy an upgrade! Press C to open the GARAGE.",
			Gamepad = "You can buy an upgrade! Press X to open the GARAGE.",
			Touch = "You can buy an upgrade! Tap GARAGE to open it.",
		},
		-- Shows on the garage panel's status line, since the panel covers the
		-- middle of the screen.
		Upgrade = {
			Keyboard = "Buy an upgrade: click a yellow price under UPGRADES!",
			Gamepad = "Buy an upgrade: pick a yellow price under UPGRADES!",
			Touch = "Buy an upgrade: tap a yellow price under UPGRADES!",
		},
		Upgraded = {
			Keyboard = "Upgraded! Go launch it and see the difference!",
			Gamepad = "Upgraded! Go launch it and see the difference!",
			Touch = "Upgraded! Go launch it and see the difference!",
		},
		Finish = {
			Keyboard = "Airtime, tricks, and crashes pay cash. Go again!",
			Gamepad = "Airtime, tricks, and crashes pay cash. Go again!",
			Touch = "Airtime, tricks, and crashes pay cash. Go again!",
		},
	},
}

-- After a run that paid, a player who has never bought an upgrade and can
-- afford one is told where to buy it (UpgradeNudge, UpgradeHint).
Tuning.UpgradeNudge = {
	MaxShows = 3, -- times a session
	ShowTime = 8, -- seconds on screen, unless the garage opens first
	TutorialWait = 15, -- seconds it waits for the tutorial's last line to go
	Text = "You have {cash}! Open the GARAGE to buy an upgrade.",
}

-- Picking up bones in bone rain (DinoWeather, BonePickup). A car picks up a
-- bone whose box is inside its hull grown by Reach on every side; on foot,
-- touching one does. The picker's own client spots its car reaching a bone,
-- hides it and plays the pickup at once, then skips the server's word for that
-- bone if it comes within PredictWindow seconds. The picker hears a chime a
-- little lower than a coin's,
-- a step higher for each bone grabbed within StreakGap seconds of the last,
-- and their car glows bone white for a moment.
Tuning.BonePickup = {
	Reach = Vector3.new(1, 2.5, 1), -- studs; Y reaches down to bones on the ground under the hull
	Sound = { Id = Tuning.Coins.CoinSound.Id, Pitch = 0.8, Volume = 0.45 },
	PitchStep = 0.05,
	PitchMax = 1.4,
	StreakGap = 2, -- seconds
	Color = Color3.fromRGB(230, 210, 160),
	FlashTransparency = 0.5, -- the glow's strongest, 1 is none
	FlashTime = 0.3, -- seconds to fade out
	PredictWindow = 1, -- seconds
}

-- The Bone Trader that wanders during bone rain (DinoWeather): its "Trade
-- bones" prompt shows within PromptRange studs and opens the garage on its
-- Bones tab (GarageMenu).
Tuning.BoneTrader = {
	PromptRange = 25,
}

-- Server-wide timed events (TimedEvents, EventService). Every server runs the
-- same schedule from the clock: an event starts every Every seconds and lasts
-- Duration, taking turns down Rotation. Titles name them on the HUD.
Tuning.TimedEvents = {
	Every = 20 * 60,
	Duration = 3 * 60,
	Rotation = { "Mega", "BoneRain" },
	Titles = { Mega = "MEGA BOOSTERS", BoneRain = "BONE RAIN" },
	Icons = { Mega = "🚀", BoneRain = "🦴" }, -- on the timer chip (EventHud)
	-- The line under the title on the start banner.
	Blurbs = { Mega = "Every booster throws harder!", BoneRain = "Grab the bones! Find the Bone Trader!" },
	BannerTime = 4, -- seconds the start banner shows
	-- Played when an event starts. For now the obby's finish fanfare.
	StartSound = { Id = Tuning.ObbySounds.Finish.Id, Pitch = 1, Volume = 0.5 },
	-- Boosters launch at this times their speed during Mega Boosters, except
	-- obby boosters (NoRun).
	Mega = { LaunchScale = 1.5 },
}

-- Tornados (Tornado): they touch down anywhere on the map but the obby,
-- wander, suck cars up their funnel and throw them out the top. Heights in
-- studs above the ground, Spin and Tumble in radians a second.
Tuning.Tornado = {
	Every = 3 * 60, -- seconds between touchdowns, the first as the server starts (TornadoService)
	AdminArea = 1000, -- an admin's tornado off the map's areas wanders a square this wide
	MinHeight = 200,
	MaxHeight = 600,
	LifeMin = 50, -- seconds it roams
	LifeMax = 80,
	TouchTime = 3, -- coming down, catching nothing
	LiftTime = 3, -- going back up, catching nothing
	Edge = 80, -- how far inside an area's sides it touches down and wanders
	Apart = 600, -- closest two tornados touch down
	Tries = 20,
	Speed = 20, -- slower than any car, so you can drive in or get away
	GoalReach = 30,
	BaseRadius = 20, -- the funnel at the ground
	TopSpread = 0.3, -- studs wider for every stud up
	CatchBelow = 10,
	CatchScale = 1.25, -- catches this far out of the funnel's width, about as wide as it is drawn
	Lead = 0.2, -- seconds ahead it judges a moving car, since the server sees it late
	Climb = 60, -- a rider's climb, studs a second: 200 tall takes about 3 s, 600 about 10 s
	Spin = 2.5, -- about 2.5 s a turn
	RideRadius = 0.6, -- riders circle this far out of the funnel's width
	Tumble = 4,
	RiderGap = 0.8, -- closest two riders sit round the middle
	EscapeJets = 0.6, -- seconds of jets that break a rider free
	Recatch = 4, -- seconds before a tornado can catch a car it threw out
	WalkerRest = 15, -- seconds after a throw before any tornado can catch that player on foot again
	FlingSpeed = 110,
	FlingUp = 70,
	FlingOut = 0.5, -- how much the throw turns outward from along the spin
	-- A throw's run pays this times normal cash, under the pterodactyl's 0.6
	-- since tornados are always about.
	PayScale = 0.5,
	-- How each client draws one (TornadoLook), like a cartoon whirlwind: a
	-- churning cloud with short swoosh lines popping up all over it. Rates
	-- are radians a second; ranges are { low, high }, rolled each time.
	Look = {
		Levels = 10, -- rings of cloud puffs, bottom to top
		Puffs = 3, -- puffs in each ring
		PuffColors = { Color3.fromRGB(150, 138, 120), Color3.fromRGB(122, 112, 98), Color3.fromRGB(170, 160, 145) },
		PuffTransparency = 0.45,
		-- With the camera inside the funnel or within PuffInsideReach of its
		-- width (riding it), the puffs thin to this, so the car shows.
		PuffInside = 0.85,
		PuffInsideReach = 1.6,
		PuffSize = { 0.6, 0.95 }, -- a puff's width over the funnel's there
		PuffOffset = 0.35, -- how far off the middle a puff whirls, over the funnel's width
		PuffSpin = { 5, 9 },
		PuffWobble = 0.15, -- how much a puff's distance off the middle wobbles
		PuffWobbleRate = { 4, 9 },
		PuffBob = 0.3, -- how far a puff bobs up and down, over the gap between rings
		PuffBobRate = { 3, 7 },
		Swooshes = 44, -- swoosh lines each tornado can show at once
		SwooshSegments = 4, -- pieces in each line's curve
		SwooshColors = {
			Color3.fromRGB(70, 64, 56),
			Color3.fromRGB(55, 50, 45),
			Color3.fromRGB(140, 120, 95),
			Color3.fromRGB(245, 242, 235),
		},
		SwooshTransparency = 0.1,
		SwooshLife = { 0.25, 0.6 }, -- seconds a line shows, fading out over its last half
		SwooshGap = { 0, 0.4 }, -- seconds before the same line pops up again
		SwooshArc = { 1.2, 2.6 }, -- how far round the funnel a line reaches
		SwooshSpin = { 8, 14 },
		SwooshTilt = 0.3, -- most a line leans off level, either way
		SwooshOut = { 1, 1.25 }, -- how far out it sweeps, over the funnel's width
		SwooshThick = 0.07, -- its height over the funnel's width there
		SwooshThickMin = 1.2,
		Sway = 0.08, -- the top wanders this much of the height from the base
		SwayRate = 0.6,
		CloudColor = Color3.fromRGB(68, 68, 76),
		CloudTransparency = 0.15,
		CloudPuffs = 5, -- flat lumps of storm cloud whirling on top
		CloudScale = 1.4, -- a lump's width over the funnel's top
		CloudThick = 26,
		CloudSpin = { 0.8, 1.6 },
		Debris = 10, -- bits of junk circling inside
		DebrisColors = { Color3.fromRGB(120, 85, 55), Color3.fromRGB(110, 110, 115), Color3.fromRGB(90, 120, 70) },
		DebrisClimb = 60, -- studs a second, then back to the bottom
		DebrisSpin = 5,
		DebrisOut = 0.85, -- how far out in the funnel they circle
		DustColor = Color3.fromRGB(165, 145, 115),
		DustRate = 60,
		DustSize = 50, -- a puff's width as it fades
		DustTransparency = 0.15,
		Smooth = 8, -- how fast the drawing catches up with the server's spot
		Far = 2500, -- past this from the camera, only the cloud draws, without swooshes or junk
		KeepGone = 12, -- tornados already gone kept for replays
		-- Pro Sound Effects. The roar plays from the funnel's middle at the
		-- camera's height; full volume within Near, silent past Reach.
		Roar = { Id = "rbxassetid://9125443744", Volume = 1.2, Near = 80, Reach = 900 },
		Whoosh = { Id = "rbxassetid://9126229255", Volume = 1.5, Near = 40, Reach = 500 },
	},
	-- While a car rides one, its driver's camera sits Back studs further out
	-- from the funnel's middle than the car, and at least Clear studs outside
	-- the funnel, Lift up, then comes Zoom of the way back in toward the car
	-- (0.5 is half as far), looking at it.
	Camera = { Back = 45, Clear = 25, Lift = 15, Zoom = 0.5, Follow = 8 },
	-- A riding driver's arms flail over their head (TornadoRiders), in radians:
	-- shoulders raised Raise, swinging Swing forward and back and Side out and
	-- in, elbows bent Bend give or take BendSwing, each at its own Rates.
	Flail = { Raise = 2.8, Swing = 0.6, Side = 0.5, Out = 0.35, Bend = 0.7, BendSwing = 0.6, Rates = { 7, 11 } },
}

-- Players with admin commands (AdminCommands), by UserId, since a player can
-- change their name: Bananadad981 and bannanaman0175.
Tuning.AdminIds = { 9569197820, 8921665256 }

return Tuning
