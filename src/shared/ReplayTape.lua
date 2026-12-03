--!strict
-- ReplayTape (ModuleScript) -> ReplicatedStorage.ReplayTape
-- Records the last few seconds of a car so a run can be watched again. Pure,
-- see InputAxes.
--
-- The tape keeps one pose per step (record) and a mark for every part that
-- breaks off (mark) or hit on the edge glass (burst), and when a switch
-- such as the jets turns on or off (flip), forgetting anything older than
-- MaxLength. When a run is
-- over, window says which stretch of the tape shows it, and cut copies that
-- stretch into a clip whose time starts at zero, so the tape can record on.
--
-- The tape also follows whether the car is in the air (fly), so any flight
-- gets a clip, not only scored runs: driving off a roof counts too. A flight
-- of at least MinAirtime waits Tail seconds after it lands, then due hands
-- out its window. Lifting off again before then carries on the same flight,
-- so a bounce or a scrape along a wall doesn't split a jump in two.
--
-- A pose is whatever the caller records; the client records the hull's
-- CFrame. sample gives the two poses around a time and how far between them
-- it is, for the caller to blend.

local ReplayTape = {}

-- Same fields as Tuning.Replay, declared here so this module needs no require.
export type Tuning = {
	LeadIn: number, -- seconds of the clip before liftoff
	Tail: number, -- seconds of the clip after the run ends
	MaxLength: number, -- longest clip, in seconds; also how much the tape keeps
	MinAirtime: number, -- seconds from liftoff a run lasts to get a clip
}

export type Frame<P> = {
	t: number,
	pose: P,
}

export type Mark = {
	t: number,
	slot: string, -- the CarDesign slot a part broke off
}

-- The car hitting the edge glass, setting off a forcefield burst there.
export type Burst = {
	t: number,
	strength: number, -- how hard it hit (CarSensor's impact)
}

-- A named switch on the car, such as its jets, turning on or off.
export type Flip = {
	t: number,
	name: string,
	on: boolean,
}

-- A finished flight waiting for its tail to be recorded.
export type Window = {
	start: number, -- liftoff
	from: number,
	to: number,
	airtime: number, -- liftoff to the last landing
}

export type Tape<P> = {
	frames: { Frame<P> },
	marks: { Mark },
	bursts: { Burst },
	flips: { Flip },
	liftoff: number?, -- when the flight under way lifted off, nil on the ground
	waiting: Window?,
}

export type Clip<P> = {
	frames: { Frame<P> }, -- at least two, the first at t = 0
	marks: { Mark },
	bursts: { Burst },
	flips: { Flip }, -- a switch on at the start has a flip at t = 0
	duration: number,
	start: number, -- the tape time of its first frame
}

-- Old frames are dropped in batches about this many seconds long, so the
-- tape is not shifted every step.
local TRIM_SLACK = 1

function ReplayTape.new<P>(): Tape<P>
	return { frames = {}, marks = {}, bursts = {}, flips = {} }
end

-- Adds the pose at time `t`, which is after every time recorded before.
function ReplayTape.record<P>(tape: Tape<P>, t: number, pose: P, tuning: Tuning)
	table.insert(tape.frames, { t = t, pose = pose })
	local oldest = t - tuning.MaxLength
	local frames = tape.frames
	if frames[1].t >= oldest - TRIM_SLACK then
		return
	end
	local first = 1
	while frames[first].t < oldest do
		first += 1
	end
	tape.frames = table.move(frames, first, #frames, 1, {})
	local marks = {}
	for _, mark in tape.marks do
		if mark.t >= oldest then
			table.insert(marks, mark)
		end
	end
	tape.marks = marks
	local bursts = {}
	for _, burst in tape.bursts do
		if burst.t >= oldest then
			table.insert(bursts, burst)
		end
	end
	tape.bursts = bursts
	-- A switch flipped on before then and still on keeps its flip, so a
	-- later clip knows it was on.
	local last: { [string]: Flip } = {}
	local flips = {}
	for _, flip in tape.flips do
		if flip.t < oldest then
			last[flip.name] = flip
		else
			table.insert(flips, flip)
		end
	end
	for _, flip in last do
		if flip.on then
			table.insert(flips, 1, flip)
		end
	end
	tape.flips = flips
end

-- Notes that a part broke off `slot` at time `t`.
function ReplayTape.mark<P>(tape: Tape<P>, t: number, slot: string)
	table.insert(tape.marks, { t = t, slot = slot })
end

-- Notes that the car hit the edge glass `strength` hard at time `t`.
function ReplayTape.burst<P>(tape: Tape<P>, t: number, strength: number)
	table.insert(tape.bursts, { t = t, strength = strength })
end

-- Notes that the switch `name`, such as the jets, turned on or off at time
-- `t`, which is at or after every flip noted before.
function ReplayTape.flip<P>(tape: Tape<P>, t: number, name: string, on: boolean)
	table.insert(tape.flips, { t = t, name = name, on = on })
end

-- The stretch of tape that shows a run which lifted off at `startT` and
-- ended at `endT`: from LeadIn before to Tail after, cut to MaxLength by
-- dropping the start, since the end is the landing or the crash.
function ReplayTape.window(startT: number, endT: number, tuning: Tuning): (number, number)
	local to = endT + tuning.Tail
	return math.max(startT - tuning.LeadIn, to - tuning.MaxLength), to
end

-- A copy of the frames and marks from `from` to `to`, with times counted
-- from its first frame. Nil if fewer than two frames fall in it.
function ReplayTape.cut<P>(tape: Tape<P>, from: number, to: number): Clip<P>?
	local frames: { Frame<P> } = {}
	for _, frame in tape.frames do
		if frame.t >= from and frame.t <= to then
			table.insert(frames, frame)
		end
	end
	if #frames < 2 then
		return nil
	end
	local zero = frames[1].t
	local shifted: { Frame<P> } = {}
	for i, frame in frames do
		shifted[i] = { t = frame.t - zero, pose = frame.pose }
	end
	local marks: { Mark } = {}
	for _, mark in tape.marks do
		if mark.t >= from and mark.t <= to then
			table.insert(marks, { t = mark.t - zero, slot = mark.slot })
		end
	end
	local bursts: { Burst } = {}
	for _, burst in tape.bursts do
		if burst.t >= from and burst.t <= to then
			table.insert(bursts, { t = burst.t - zero, strength = burst.strength })
		end
	end
	local before: { [string]: boolean } = {}
	local flips: { Flip } = {}
	for _, flip in tape.flips do
		if flip.t < zero then
			before[flip.name] = flip.on
		elseif flip.t <= to then
			table.insert(flips, { t = flip.t - zero, name = flip.name, on = flip.on })
		end
	end
	for name, on in before do
		if on then
			table.insert(flips, 1, { t = 0, name = name, on = true })
		end
	end
	return {
		frames = shifted,
		marks = marks,
		bursts = bursts,
		flips = flips,
		duration = shifted[#shifted].t,
		start = zero,
	}
end

-- The poses just before and after `t` in the clip, and how far between them
-- it is (0 to 1). Before the start or after the end it holds that frame.
function ReplayTape.sample<P>(clip: Clip<P>, t: number): (P, P, number)
	local frames = clip.frames
	local time = math.clamp(t, 0, clip.duration)
	-- The last frame at or before `time`.
	local low, high = 1, #frames
	while low < high do
		local middle = (low + high + 1) // 2
		if frames[middle].t <= time then
			low = middle
		else
			high = middle - 1
		end
	end
	local a = frames[low]
	local b = frames[low + 1]
	if not b then
		return a.pose, a.pose, 0
	end
	return a.pose, b.pose, (time - a.t) / (b.t - a.t)
end

-- How many parts have broken off each slot by time `t` in the clip.
function ReplayTape.broken<P>(clip: Clip<P>, t: number): { [string]: number }
	local counts: { [string]: number } = {}
	for _, mark in clip.marks do
		if mark.t <= t then
			counts[mark.slot] = (counts[mark.slot] or 0) + 1
		end
	end
	return counts
end

-- Whether the switch `name` is on at time `t` in the clip.
function ReplayTape.lit<P>(clip: Clip<P>, name: string, t: number): boolean
	local on = false
	for _, flip in clip.flips do
		if flip.t > t then
			break
		end
		if flip.name == name then
			on = flip.on
		end
	end
	return on
end

-- When the switch `name` first turned on in the clip, nil if it never did.
function ReplayTape.switchedOn<P>(clip: Clip<P>, name: string): number?
	for _, flip in clip.flips do
		if flip.name == name and flip.on then
			return flip.t
		end
	end
	return nil
end

-- When parts broke off each slot in the clip, in order.
function ReplayTape.breaks<P>(clip: Clip<P>): { [string]: { number } }
	local times: { [string]: { number } } = {}
	for _, mark in clip.marks do
		local list = times[mark.slot] or {}
		table.insert(list, mark.t)
		times[mark.slot] = list
	end
	return times
end

-- When the last part left on the car broke off in the clip, as a wreck
-- knocks them all off, or nil if some are still on at its end or there were
-- none. `left` counts the parts on each slot at the start of the clip.
function ReplayTape.stripped<P>(clip: Clip<P>, left: { [string]: number }): number?
	local broken: { [string]: number } = {}
	local last: number? = nil
	for _, mark in clip.marks do
		if (left[mark.slot] or 0) > 0 then
			broken[mark.slot] = (broken[mark.slot] or 0) + 1
			last = math.max(last or mark.t, mark.t)
		end
	end
	for slot, count in left do
		if (broken[slot] or 0) < count then
			return nil
		end
	end
	return last
end

-- Whether a run that lifted off at `startT` and ended at `endT` is worth a
-- clip, so a hop while rolling after a landing doesn't replace the jump.
function ReplayTape.keeps(startT: number, endT: number, tuning: Tuning): boolean
	return endT - startT >= tuning.MinAirtime
end

-- Notes whether the car is in the air at time `t`.
function ReplayTape.fly<P>(tape: Tape<P>, t: number, inAir: boolean, tuning: Tuning)
	if inAir then
		if not tape.liftoff then
			local waiting = tape.waiting
			tape.liftoff = if waiting then waiting.start else t
			tape.waiting = nil
		end
		return
	end
	local start = tape.liftoff
	if not start then
		return
	end
	tape.liftoff = nil
	if ReplayTape.keeps(start, t, tuning) then
		local from, to = ReplayTape.window(start, t, tuning)
		tape.waiting = { start = start, from = from, to = to, airtime = t - start }
	end
end

-- The window of the last flight once its tail is recorded by time `t`, or
-- at once if `force` (the car is gone). Each window is handed out once.
function ReplayTape.due<P>(tape: Tape<P>, t: number, force: boolean): Window?
	local waiting = tape.waiting
	if waiting and (force or t >= waiting.to) then
		tape.waiting = nil
		return waiting
	end
	return nil
end

-- Adds `item` as the newest in `list`, which runs oldest first, dropping the
-- oldest past `keep`.
function ReplayTape.remember<T>(list: { T }, item: T, keep: number)
	table.insert(list, item)
	while #list > keep do
		table.remove(list, 1)
	end
end

-- The item `by` places on from `current` in a list from remember (negative is
-- older), or nil past either end. A `current` that has dropped off the list
-- was older than all of it.
function ReplayTape.step<T>(list: { T }, current: T, by: number): T?
	local at = table.find(list, current) or 0
	if at == 0 and by < 0 then
		return nil
	end
	return list[at + by]
end

return ReplayTape
