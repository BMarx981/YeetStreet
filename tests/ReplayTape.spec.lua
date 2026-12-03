--!strict
local Check = require("./Check")
local ReplayTape = require("../src/shared/ReplayTape")

local TUNING: ReplayTape.Tuning = {
	LeadIn = 1,
	Tail = 2,
	MaxLength = 10,
	MinAirtime = 1,
}

-- A tape with one pose every `step` seconds from `from` to `to`, each pose
-- being its own time, so a sample's pose says which frame it came from.
local function filled(from: number, to: number, step: number): ReplayTape.Tape<number>
	local tape = ReplayTape.new()
	local t = from
	while t <= to + 1e-9 do
		ReplayTape.record(tape, t, t, TUNING)
		t += step
	end
	return tape
end

Check.test("a window starts LeadIn before liftoff and ends Tail after the run", function()
	local from, to = ReplayTape.window(20, 24, TUNING)
	Check.eq(from, 19, "from")
	Check.eq(to, 26, "to")
end)

Check.test("a long run's window keeps its end and drops its start", function()
	local from, to = ReplayTape.window(20, 40, TUNING)
	Check.eq(from, 32, "from")
	Check.eq(to, 42, "to")
end)

Check.test("a clip starts at zero and lasts from its first frame to its last", function()
	local tape = filled(0, 30, 0.5)
	local clip = ReplayTape.cut(tape, 22, 29)
	assert(clip, "clip")
	Check.eq(clip.frames[1].pose, 22, "first pose")
	Check.eq(clip.frames[1].t, 0, "first time")
	Check.eq(clip.frames[#clip.frames].pose, 29, "last pose")
	Check.eq(clip.duration, 7, "duration")
end)

Check.test("a clip remembers the tape time of its first frame", function()
	local tape = filled(0, 30, 0.5)
	local clip = ReplayTape.cut(tape, 21.8, 29)
	assert(clip, "clip")
	Check.eq(clip.start, 22, "first frame in the window")
end)

Check.test("a clip keeps its frames when the tape records on", function()
	local tape = filled(0, 10, 1)
	local clip = ReplayTape.cut(tape, 2, 5)
	assert(clip, "clip")
	for t = 11, 30 do
		ReplayTape.record(tape, t, t, TUNING)
	end
	Check.eq(#clip.frames, 4, "frames")
	Check.eq(clip.frames[1].pose, 2, "first pose")
end)

Check.test("the tape forgets frames older than MaxLength", function()
	local tape = filled(0, 30, 0.5)
	Check.eq(ReplayTape.cut(tape, 0, 15), nil, "long gone")
	local clip = ReplayTape.cut(tape, 20, 30)
	assert(clip, "recent clip")
	Check.eq(clip.frames[1].pose, 20, "recent first pose")
end)

Check.test("a window with fewer than two frames makes no clip", function()
	local tape = filled(0, 5, 1)
	Check.eq(ReplayTape.cut(tape, 2.2, 2.8), nil, "no frames")
	Check.eq(ReplayTape.cut(tape, 2.5, 3.5), nil, "one frame")
	Check.eq(ReplayTape.cut(ReplayTape.new(), 0, 5), nil, "empty tape")
end)

Check.test("sampling between frames gives both and how far between", function()
	local clip = ReplayTape.cut(filled(0, 4, 1), 0, 4)
	assert(clip, "clip")
	local a, b, alpha = ReplayTape.sample(clip, 1.25)
	Check.eq(a, 1, "before")
	Check.eq(b, 2, "after")
	Check.near(alpha, 0.25, "alpha")
end)

Check.test("sampling on a frame gives that frame", function()
	local clip = ReplayTape.cut(filled(0, 4, 1), 0, 4)
	assert(clip, "clip")
	local a, _, alpha = ReplayTape.sample(clip, 2)
	Check.eq(a, 2, "frame")
	Check.near(alpha, 0, "alpha")
end)

Check.test("sampling outside the clip holds its first or last frame", function()
	local clip = ReplayTape.cut(filled(0, 4, 1), 0, 4)
	assert(clip, "clip")
	local a, b, alpha = ReplayTape.sample(clip, -3)
	Check.eq(a, 0, "early before")
	Check.eq(b, 1, "early after")
	Check.near(alpha, 0, "early alpha")
	a, b, alpha = ReplayTape.sample(clip, 99)
	Check.eq(a, 4, "late before")
	Check.eq(b, 4, "late after")
	Check.near(alpha, 0, "late alpha")
end)

Check.test("sampling finds frames with uneven gaps", function()
	local tape = ReplayTape.new()
	for _, t in { 0, 0.1, 0.15, 0.4, 1, 1.05 } do
		ReplayTape.record(tape, t, t, TUNING)
	end
	local clip = ReplayTape.cut(tape, 0, 2)
	assert(clip, "clip")
	local a, b, alpha = ReplayTape.sample(clip, 0.7)
	Check.eq(a, 0.4, "before")
	Check.eq(b, 1, "after")
	Check.near(alpha, 0.5, "alpha")
end)

Check.test("breaks count by slot up to the time asked", function()
	local tape = filled(0, 10, 0.5)
	ReplayTape.mark(tape, 1, "nose")
	ReplayTape.mark(tape, 4, "nose")
	ReplayTape.mark(tape, 4.5, "roof")
	ReplayTape.mark(tape, 9, "tail")
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	local early = ReplayTape.broken(clip, 1.9)
	Check.eq(early.nose, nil, "nothing broken yet")
	local mid = ReplayTape.broken(clip, 2)
	Check.eq(mid.nose, 1, "nose at its break")
	Check.eq(mid.roof, nil, "roof not yet")
	local late = ReplayTape.broken(clip, clip.duration)
	Check.eq(late.nose, 1, "nose broken before the clip is not counted")
	Check.eq(late.roof, 1, "roof")
	Check.eq(late.tail, nil, "tail broke after the clip")
end)

Check.test("breaks lists when each slot's parts broke off, in order", function()
	local tape = ReplayTape.new()
	for t = 0, 10 do
		ReplayTape.record(tape, t, t, TUNING)
	end
	ReplayTape.mark(tape, 1, "nose")
	ReplayTape.mark(tape, 4, "nose")
	ReplayTape.mark(tape, 5, "roof")
	ReplayTape.mark(tape, 6.5, "nose")
	ReplayTape.mark(tape, 9, "tail")
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	local breaks = ReplayTape.breaks(clip)
	Check.eq(#breaks.nose, 2, "nose breaks in the clip")
	Check.near(breaks.nose[1], 2, "first nose, clip time")
	Check.near(breaks.nose[2], 4.5, "second nose")
	Check.eq(#breaks.roof, 1, "roof")
	Check.near(breaks.roof[1], 3, "roof time")
	Check.eq(breaks.tail, nil, "tail broke after the clip")
end)

Check.test("stripped is when the last part left broke off, if they all did", function()
	local tape = ReplayTape.new()
	for t = 0, 10 do
		ReplayTape.record(tape, t, t, TUNING)
	end
	ReplayTape.mark(tape, 3, "nose")
	ReplayTape.mark(tape, 6, "roof")
	ReplayTape.mark(tape, 6, "nose")
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	Check.near(ReplayTape.stripped(clip, { nose = 2, roof = 1 }) or -1, 4, "all gone at the wreck")
	Check.eq(ReplayTape.stripped(clip, { nose = 2, roof = 1, tail = 1 }), nil, "the tail is still on")
	Check.eq(ReplayTape.stripped(clip, { nose = 3, roof = 1 }), nil, "a nose part is still on")
	Check.eq(ReplayTape.stripped(clip, { nose = 2, roof = 1, tail = 0 }) ~= nil, true, "an empty slot")
	Check.eq(ReplayTape.stripped(clip, {}), nil, "no parts to break")
end)

Check.test("the tape forgets breaks older than MaxLength", function()
	local tape = ReplayTape.new()
	ReplayTape.record(tape, 0, 0, TUNING)
	ReplayTape.mark(tape, 0, "nose")
	for t = 1, 30 do
		ReplayTape.record(tape, t, t, TUNING)
	end
	Check.eq(#tape.marks, 0, "marks")
end)

Check.test("a clip keeps its glass bursts with their strength, timed from its start", function()
	local tape = filled(0, 10, 0.5)
	ReplayTape.burst(tape, 1, 40)
	ReplayTape.burst(tape, 3, 90)
	ReplayTape.burst(tape, 9, 120)
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	Check.eq(#clip.bursts, 1, "only the burst inside the clip")
	Check.near(clip.bursts[1].t, 1, "from the clip's start")
	Check.near(clip.bursts[1].strength, 90, "strength")
end)

Check.test("the tape forgets bursts older than MaxLength", function()
	local tape = ReplayTape.new()
	ReplayTape.record(tape, 0, 0, TUNING)
	ReplayTape.burst(tape, 0, 50)
	for t = 1, 30 do
		ReplayTape.record(tape, t, t, TUNING)
	end
	Check.eq(#tape.bursts, 0, "bursts")
end)

Check.test("lit follows a switch on and off through the clip", function()
	local tape = filled(0, 10, 0.5)
	ReplayTape.flip(tape, 2.5, "JetsBurning", true)
	ReplayTape.flip(tape, 4, "JetsBurning", false)
	ReplayTape.flip(tape, 6, "JetsBurning", true)
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", 0), false, "off at the start")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", 0.5), true, "on at its flip")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", 1.9), true, "still on")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", 2), false, "off")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", 4), true, "on again")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", clip.duration), true, "on at the end")
end)

Check.test("a switch already on when the clip starts is lit from its start", function()
	local tape = filled(0, 10, 0.5)
	ReplayTape.flip(tape, 1, "JetsBurning", true)
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", 0), true, "on at the start")
	ReplayTape.flip(tape, 1.5, "JetsBurning", false)
	clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip again")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", 0), false, "turned off before the clip")
end)

Check.test("a flip after the clip is not in it", function()
	local tape = filled(0, 10, 0.5)
	ReplayTape.flip(tape, 9, "JetsBurning", true)
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", clip.duration), false, "off")
end)

Check.test("switchedOn gives when a switch first turned on in the clip", function()
	local tape = filled(0, 10, 0.5)
	ReplayTape.flip(tape, 5, "Wrecked", true)
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	Check.near(ReplayTape.switchedOn(clip, "Wrecked") :: number, 3)
end)

Check.test("switchedOn is nil for a switch that never turned on in the clip", function()
	local tape = filled(0, 10, 0.5)
	ReplayTape.flip(tape, 3, "JetsBurning", true)
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	Check.eq(ReplayTape.switchedOn(clip, "Wrecked"), nil)
end)

Check.test("switchedOn skips a switch turning off", function()
	local tape = filled(0, 10, 0.5)
	ReplayTape.flip(tape, 1, "JetsBurning", true)
	ReplayTape.flip(tape, 3, "JetsBurning", false)
	ReplayTape.flip(tape, 4, "JetsBurning", true)
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	Check.near(ReplayTape.switchedOn(clip, "JetsBurning") :: number, 0, "on at the start")
end)

Check.test("switches go by name", function()
	local tape = filled(0, 10, 0.5)
	ReplayTape.flip(tape, 3, "JetsBurning", true)
	local clip = ReplayTape.cut(tape, 2, 8)
	assert(clip, "clip")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", 2), true, "jets")
	Check.eq(ReplayTape.lit(clip, "Burning", 2), false, "another switch")
end)

Check.test("a switch left on stays lit past MaxLength", function()
	local tape = ReplayTape.new()
	ReplayTape.record(tape, 0, 0, TUNING)
	ReplayTape.flip(tape, 0, "JetsBurning", true)
	ReplayTape.flip(tape, 0, "Burning", true)
	ReplayTape.flip(tape, 0.5, "Burning", false)
	for t = 1, 30 do
		ReplayTape.record(tape, t, t, TUNING)
	end
	Check.eq(#tape.flips, 1, "only the switch still on is kept")
	local clip = ReplayTape.cut(tape, 20, 30)
	assert(clip, "clip")
	Check.eq(ReplayTape.lit(clip, "JetsBurning", 0), true, "jets still on")
	Check.eq(ReplayTape.lit(clip, "Burning", 0), false, "fire went out")
end)

Check.test("a run is kept from MinAirtime in the air up", function()
	Check.eq(ReplayTape.keeps(10, 10.4, TUNING), false, "a hop")
	Check.eq(ReplayTape.keeps(10, 10.999, TUNING), false, "just under")
	Check.eq(ReplayTape.keeps(10, 11, TUNING), true, "at")
	Check.eq(ReplayTape.keeps(10, 25, TUNING), true, "a big jump")
end)

-- Follows a tape through a list of (time, in the air) steps.
local function flown(steps: { { any } }): ReplayTape.Tape<number>
	local tape = ReplayTape.new()
	for _, step in steps do
		ReplayTape.fly(tape, step[1], step[2], TUNING)
	end
	return tape
end

Check.test("a flight is due Tail after it lands, not before", function()
	local tape = flown({ { 10, true }, { 13, false } })
	Check.eq(ReplayTape.due(tape, 14.9, false), nil, "tail not recorded yet")
	local window = ReplayTape.due(tape, 15, false)
	assert(window, "due")
	Check.eq(window.from, 9, "from")
	Check.eq(window.to, 15, "to")
end)

Check.test("a due window is handed out once", function()
	local tape = flown({ { 10, true }, { 13, false } })
	Check.eq(ReplayTape.due(tape, 15, false) ~= nil, true, "first")
	Check.eq(ReplayTape.due(tape, 16, false), nil, "second")
end)

Check.test("staying on the ground is never due", function()
	local tape = flown({ { 1, false }, { 2, false }, { 3, false } })
	Check.eq(ReplayTape.due(tape, 10, true), nil, "nothing flew")
end)

Check.test("a hop shorter than MinAirtime is never due", function()
	local tape = flown({ { 10, true }, { 10.5, false } })
	Check.eq(ReplayTape.due(tape, 20, false), nil, "hop")
end)

Check.test("lifting off again within the tail carries on the same flight", function()
	local tape = flown({ { 10, true }, { 13, false }, { 14, true }, { 14.3, false } })
	Check.eq(ReplayTape.due(tape, 15, false), nil, "the bounce pushed the tail back")
	local window = ReplayTape.due(tape, 16.3, false)
	assert(window, "due")
	Check.eq(window.from, 9, "from the first liftoff")
	Check.eq(window.to, 16.3, "to Tail after the bounce")
end)

Check.test("a hop after the tail is its own flight and keeps the jump's clip", function()
	local tape = flown({ { 10, true }, { 13, false } })
	local jump = ReplayTape.due(tape, 15, false)
	assert(jump, "jump")
	ReplayTape.fly(tape, 16, true, TUNING)
	ReplayTape.fly(tape, 16.4, false, TUNING)
	Check.eq(ReplayTape.due(tape, 30, false), nil, "hop")
end)

Check.test("forcing ends a flight in the air and hands out its window at once", function()
	local tape = flown({ { 10, true }, { 12, true } })
	ReplayTape.fly(tape, 12.5, false, TUNING)
	local window = ReplayTape.due(tape, 12.5, true)
	assert(window, "due")
	Check.eq(window.from, 9, "from")
	Check.eq(window.to, 14.5, "to")
end)

Check.test("forcing with nothing waiting hands out nothing", function()
	Check.eq(ReplayTape.due(ReplayTape.new(), 5, true), nil, "empty")
end)

Check.test("a window says how long the flight was in the air", function()
	local window = ReplayTape.due(flown({ { 10, true }, { 13, false } }), 15, false)
	assert(window, "due")
	Check.near(window.airtime, 3, "liftoff to landing")
end)

Check.test("a bounce within the tail adds to the flight's airtime", function()
	local tape = flown({ { 10, true }, { 13, false }, { 14, true }, { 14.3, false } })
	local window = ReplayTape.due(tape, 16.3, false)
	assert(window, "due")
	Check.near(window.airtime, 4.3, "first liftoff to last landing")
end)

Check.test("remember keeps the newest few, oldest first", function()
	local list: { string } = {}
	for _, item in { "a", "b", "c", "d" } do
		ReplayTape.remember(list, item, 3)
	end
	Check.eq(#list, 3, "count")
	Check.eq(list[1], "b", "the oldest went")
	Check.eq(list[3], "d", "newest last")
end)

Check.test("step moves through the list and stops at its ends", function()
	local list = { "a", "b", "c" }
	Check.eq(ReplayTape.step(list, "b", -1), "a", "older")
	Check.eq(ReplayTape.step(list, "b", 1), "c", "newer")
	Check.eq(ReplayTape.step(list, "a", -1), nil, "nothing older")
	Check.eq(ReplayTape.step(list, "c", 1), nil, "nothing newer")
end)

Check.test("step from an item that has dropped off only goes newer", function()
	local list = { "b", "c" }
	Check.eq(ReplayTape.step(list, "a", 1), "b", "the oldest left")
	Check.eq(ReplayTape.step(list, "a", -1), nil, "nothing older")
end)

Check.finish("ReplayTape")
