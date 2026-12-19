extends RefCounted
## The hand-flown landing: no F, no sequence flying it in. The pilot finds a
## spot and puts the plane (scripts/sky_plane.gd) on it however they like:
## slow and tidy, or hot and hard and then drift it to a stop like a kart.
## Almost every touch sticks; only stopped can the pilot get out, and only
## by asking (Exit). The landing study (studies/landing_study.gd) and the
## game under `--manual-landing` (scripts/wanderer_eye.gd) both run it;
## plain state and maths over the plane, so tests can step it.
## docs/design/manual-landing.md (round 2: the drift; round 3: the slam,
## backing up and steering the slide).
##
## In Endless Flight (`bush`) a fresh pull launches from rest or on the move.
## Without it the spring follows the ground until a crest or drop releases it.
## The assisted takeoff and timed dip below belong to the other studies.
##
## Its phases:
##   AIR      flying as ever (SkyPlane `step`). Each step the wheels are
##            watched: the first step the plane rides the land (SkyGlide
##            `skimming`, over ground the `floor` has) is the touch, graded
##            on the air step before it (`grade`). Near the land, rising air
##            is calmed (CALM_LOW to CALM_HIGH m), so a slow approach is not
##            held up off the ground by ridge lift or a gust.
##   ROLL     on its wheels, sliding or gripping (below). Boost opens the
##            throttle (ROLL_PUSH, up to ROLL_TOP), the stick steers. Under
##            power the tail comes up off the grass; rolling straight past
##            ROTATE_FROM with Boost held, the stick pulled back brings the
##            nose up on the main wheels, and nose up at LIFT_SPEED the
##            wheels let go (`events.lifted`). Off them it is heavy a
##            while (the unstick, below). Rolled or slid
##            off the land's edge it is flying again too, its slide carried on as the air drift's slip,
##            and first it dips (`dipping`): it falls, the nose eases down
##            to DIP_NOSE, and only once the dive (DIP_GAIN of the fall
##            along it, Boost's PUSH) has it up to FLY_SPEED do the wings
##            catch it (`events.wings`). Off slow it dips deep; nose held up
##            it dips on; after DIP_MAX s the wings catch it anyway.
##   JUMP     off the wheels under gravity. Back to ROLL on contact, or
##            into AIR after enough time, clearance and speed for lift.
##   STOPPED  stood still, the brakes holding, the engine ticking over. Boost
##            rolls it off again; Exit gets out. Brake and Boost held, the
##            stick near centre, runs it up on the brakes (`strain` builds
##            over SPOOL_TIME, `events.spool`); let the brake go and it
##            lunges (`events.let_go`), the push SURGE over at full strain,
##            easing off over SURGE_TIME: a short-field takeoff. Brake held REVERSE_DELAY s
##            backs it up (`reversing`, in ROLL: below); Brake, a blip of
##            Boost and the stick pivot it on the spot (SPOT_TURN).
##   EXIT     the engine spins down (SPIN) and the pilot hops out (HOP_TIME,
##            `hop` 0 to 1), then OUT: the caller parks it and walks.
##
## The touch (`grade`): a "greaser" is slower than TOUCH_FAST along the
## ground, sinking under GREASE_SINK, wings within GREASE_BANK and the nose
## no lower than GREASE_NOSE, not drifting (the air drift's slip under
## GREASE_SLIP): it settles with two small hops and rolls out straight and
## tidy. Within round 1's limits (TOUCH_FAST, TOUCH_SINK, TOUCH_BANK,
## TOUCH_NOSE) it is "firm", the same with a firmer settle. Faster is
## "hot", sinking harder or nose first is "hard", a wing low (past
## TOUCH_BANK, a knife edge too) is "wingtip": all of them stick. The plane
## takes the hit: a squash and a little hop that stays on the wheels
## (`events.thump`, its strength `k` for the caller's thump, dust, shake
## and pad pulse), a little speed lost to the sink (THUMP_SCRUB), and
## LOOSE_TIME of loose wheels that slide at less provocation. A wingtip
## first touch also kicks the nose round (WINGTIP_KICK) into a slide. Three
## touches don't stick: mid barrel roll ("tumble"), onto land steeper than
## TOUCH_SLOPE ("rough"), or flown straight into the ground ("slam": the
## dive's path steeper than SLAM_ANGLE, or its sink, the speed down the
## nose's line, over SLAM_SINK). Those hop: a thump, kicked up at BOUNCE_UP
## plus BOUNCE_GIVE of the sink (at most BOUNCE_TOP), the wings put level,
## the nose up to BOUNCE_NOSE, BOUNCE_GRACE s before the wheels count
## again. Never a crash. The slam is judged on the dive remembered over the
## last moments (`dive`, `dive_sink`), which forget only at DIVE_FORGET
## rad/s and SINK_FORGET m/s², a little slower than the stick can pull the
## nose up: so a flare must be flown, and a flick of the nose on the last
## frame (the mouse can) lands as the dive it came out of. The sink every
## grade reads is remembered the same way. Speed alone never hops: a hot,
## shallow touch sticks and slides.
##
## On the wheels it is a kart. Gripping, the tail wheel steers it
## (TAXI_TURN, less slow) and the wheels hold the way it points, the
## brakes slowing it straight (ROLL_DRAG, WHEEL_BRAKE). It breaks loose and
## slides when it asks more of the wheels than they have (the turn's rate
## times the speed over GRIP m/s², less with loose wheels), when the
## knife-edge lean (Q E, LB RB: the air drift's button) is held with a real
## turn of the stick (over DRIFT_ONSET), when it is braked and steered at
## once (a power-slide), or when it already points well off its way (over
## SLIDE_SLIP: a crab, a drift carried down from the air). Sliding, the
## nose swings to an angle off its track that the stick asks for:
## SLIDE_ANGLE for a drift (PIVOT rad/s), BRAKE_ANGLE braked (BRAKE_PIVOT),
## and with the throttle opened too the prop's wash on the tail swings it
## right round to POWER_ANGLE (POWER_PIVOT): a power-slide, pivoting on its
## wheels; a blip of it is enough, the brakes holding the tail where it
## swung. The more sideways it goes the more it scrubs (SCRUB m/s² fully
## sideways, the brakes' along the wheels, whichever is more), so a
## power-slide stops shorter than a straight brake. Its path bends towards
## the nose at SLIDE_BEND rad/s (less braked): a drift curves round. Let
## the stick go and the nose swings back to its track; within CATCH it
## grips again. The throttle without the brake pushes along the nose, to
## power out of a drift.
##
## Steering the slide, as a kart's drift: the slide keeps the side the
## nose went out to (`drift_side`). Full stick into it is round 2's line;
## easing the stick off bends the line wider by LINE_STEER rad/s per whole
## stick, and steering against it (counter-steer) wider still (twice
## LINE_STEER at full), the nose kept out at DRIFT_COUNTER of the angle, as
## the air drift's turn against the lean does. The lean (Q E, LB RB: the
## air drift's button) held bends it tighter by LINE_STEER more. Only the
## stick let go swings the nose back and grips again. LINE_STEER scales
## with the plane's `drift_strength` (`--drift`). The scrub is the slip's,
## so a counter-steered slide stops no shorter.
##
## Backing up: stopped, Brake held REVERSE_DELAY s rolls it backwards
## (`reversing`) up to REVERSE_SPEED, and the stick turns it as a car
## backs (stick right, the tail goes right) at up to REVERSE_TURN. Let the
## brake go and it stops; Boost stops it and rolls on forwards. It never
## backs off the land: with no land REVERSE_LOOK m behind it, it stops
## there ("edge_behind"). Stopped, Brake, Boost and the stick pivot it on
## its wheels (SPOT_TURN), and rolling, an open throttle turns it at the
## full TAXI_TURN even stood still (the prop's wash on the rudder): so a
## plane nosed into stone can turn away. Into something (`blocked`), it is
## stopped short; already in it (a slide's swing, a pivot), any move that
## heads out (clear ESCAPE_REACH m on) goes, so it never sticks there.
##
## It counts what the study measures (`stats`): every touch (speed, sink,
## bank, its grade), greasers, hops (`bounces`), go-arounds (low over the
## land, under LOW_PASS m, then back up over GO_AROUND m without stopping),
## the rollout from the touch to the stop (m), the time to the stop,
## touch-and-gos, rolls off the edge, Exit asked before the stop, and the
## slide: metres slid, the peak slip (radians, nose off its track) and the
## stop's margin to the edge (m on along the way it was going).

const SkyPlane = preload("res://scripts/sky_plane.gd")
const FlightWeight = preload("res://scripts/flight_weight.gd")
const PlaneStrip = preload("res://scripts/plane_strip.gd")
const PlaneLanding = preload("res://scripts/plane_landing.gd")
const WorldScale = preload("res://scripts/world_scale.gd")

enum {AIR,ROLL,STOPPED,EXIT,OUT,JUMP}
const NAMES := ["air","roll","stopped","exit","out","jump"]

## Round 1's good touch, now the firm one: the most speed along the ground
## (m/s), sink (m/s), bank (radians), nose down (radians), and slope of the
## land (m per m; steeper hops).
const TOUCH_FAST := 10.5
const TOUCH_SINK := 2.4
const TOUCH_BANK := 0.35
const TOUCH_NOSE := -0.4
const TOUCH_SLOPE := 0.4
## A greaser, within TOUCH_FAST: the most sink (m/s), bank and nose down
## (radians), and the air drift's slip (radians; a crab in the wind is not
## the pilot's and doesn't count).
const GREASE_SINK := 1.2
const GREASE_BANK := 0.2
const GREASE_NOSE := -0.2
const GREASE_SLIP := 0.12
## The slam: a dive whose path is steeper than SLAM_ANGLE (radians, nose
## down), or whose sink down the nose's line is over SLAM_SINK (m/s), hops
## instead of sticking. The hardest flown touch the bots make sinks about
## 3.3 m/s at 18 degrees; a hot touch nosed down at cruise (the kit isle's
## test) about 5 m/s at 21. The dive and the sink are remembered, forgetting
## at DIVE_FORGET rad/s and SINK_FORGET m/s² (the stick pulls the nose up at
## SkyPlane.PITCH_SPEED, 1.4 rad/s), so a last-frame flare can't hide one.
const SLAM_ANGLE := 0.55
const SLAM_SINK := 9.0
const DIVE_FORGET := 1.0
const SINK_FORGET := 12.0
## The grades that don't stick, and hop.
const HOPS := ["tumble","rough","slam"]
## A hard touch's hit: full at THUMP_SINK m/s of sink, THUMP_FAST m/s over
## TOUCH_FAST, or a wing right down; the speed it loses per m/s of sink;
## the squash (m down over SQUASH_TIME s) and the hop after it that stays on
## the wheels (m up over HOP_TIME s); the loose wheels after it (s, and the
## grip they lose at the hit's full); the nose kicked round by a wingtip
## first (radians at a full knife edge).
const THUMP_SINK := 6.0
const THUMP_FAST := 10.0
const THUMP_SCRUB := 0.25
const SQUASH := 0.16
const SQUASH_TIME := 0.1
const HOP := 0.3
const HOP_TIME := 0.34
const LOOSE_TIME := 0.6
const LOOSE_GRIP := 0.6
const WINGTIP_KICK := 0.6
## A hop: the kick up (m/s) and the share of the sink it gives back, at
## most BOUNCE_TOP (about 1.4 m of kick: "no, try again", not a launch),
## the pull that brings the kick down (m/s²), the nose it throws up to
## (radians), the speed it scrubs (m/s) and the seconds before the wheels
## count again (after a touch-and-go too).
const BOUNCE_UP := 3.2
const BOUNCE_GIVE := 0.5
const BOUNCE_TOP := 5.0
const BOUNCE_PULL := 9.0
const BOUNCE_NOSE := 0.3
const BOUNCE_SCRUB := 1.0
const BOUNCE_GRACE := 0.7
## On the wheels, gripping: the slowing rolling with the throttle closed
## (m/s²), the wheel brakes' most (m/s²), the throttle's push (m/s², the
## takeoff's), how hard a slope pulls (m/s² per m per m), the tail wheel's
## turn (radians a second at full stick, at TAXI_FULL m/s and over; a
## quarter of it stopped), and the speed at which it lifts off with Boost
## held.
const ROLL_DRAG := 0.9
const WHEEL_BRAKE := 4.2
const PUSH := PlaneLanding.PUSH
const SLOPE_PULL := 7.0
const TAXI_TURN := 0.9
const TAXI_FULL := 3.0
const LIFT_SPEED := PlaneLanding.LIFT_SPEED
## The throttle's push rolling (m/s²): harder than the sequence's, so a
## small isle has room to reach LIFT_SPEED.
const ROLL_PUSH := 6.0
## Lifting off the land: under power the tail comes up between TAIL_FROM
## and TAIL_FULL m/s (over TAIL_TIME s), the nose down to TAIL_NOSE
## (radians); the stick pulled back past ROTATE_PULL (or the mouse pulling
## up) from ROTATE_FROM m/s brings the nose up on the mains at ROTATE_RATE
## rad/s, and at ROTATE_NOSE, at LIFT_SPEED or more, the wheels let go.
const TAIL_FROM := 2.0
const TAIL_FULL := 6.0
const TAIL_TIME := 0.5
const TAIL_NOSE := 0.04
const ROTATE_PULL := 0.3
const ROTATE_FROM := 8.0
const ROTATE_RATE := 0.35
const ROTATE_NOSE := 0.22
## The assisted takeoff is heavy for UNSTICK_TIME s. It climbs only
## UNSTICK_FLOAT of what its nose asks at first (hanging over the grass),
## the whole of it by the end; its speed builds at no more than
## UNSTICK_PUSH m/s²; the nose comes up no faster than UNSTICK_NOSE rad/s
## over where it left the wheels. All of it eases out, so nothing snaps.
const UNSTICK_TIME := 1.6
const UNSTICK_FLOAT := 0.15
const UNSTICK_PUSH := 2.5
const UNSTICK_NOSE := 0.18
## The run-up on the brakes (s to full strain), and the let-go's lunge: the
## push SURGE over at full strain, easing off over SURGE_TIME s.
const SPOOL_TIME := 1.0
const SURGE := 1.0
const SURGE_TIME := 0.6
## The fastest the throttle rolls it on the wheels (m/s), under FLY_SPEED,
## so every takeoff off an edge dips. The dip: the speed the wings catch
## it at (m/s), the nose it eases to with the stick let go (radians, down
## negative) and how fast (s), the pull along the dive (m/s² per sine of
## it; a nose held up loses speed), and the longest it lasts (s).
const ROLL_TOP := 11.0
const FLY_SPEED := 12.5
const DIP_NOSE := -0.35
const EASE_DIP := 0.3
const DIP_GAIN := 9.0
const DIP_MAX := 3.0
## The slide: the wheels' grip (m/s² sideways before they let go), the
## slowest it slides (m/s; a power-slide from POWER_MIN), the stick that
## starts a drift with the lean held, the nose already off its track that
## slides by itself, and that grips again (radians).
const GRIP := 7.0
const SLIDE_MIN := 2.0
const POWER_MIN := 1.5
const DRIFT_ONSET := 0.3
const SLIDE_SLIP := 0.35
const CATCH := 0.12
## Sliding: the nose's angle off its track at full stick (radians) and how
## fast it swings there (rad/s): a drift, braked, braked with the throttle
## open (the power-slide); the scrub fully sideways (m/s²); how fast its
## path bends towards the nose (rad/s; braked, by BRAKE_BEND's share less;
## the lean held, by LEAN_BEND's more).
const SLIDE_ANGLE := 0.6
const PIVOT := 2.6
const BRAKE_ANGLE := 0.95
const BRAKE_PIVOT := 2.8
const POWER_ANGLE := 1.45
const POWER_PIVOT := 5.5
const SCRUB := 8.5
const SLIDE_BEND := 1.1
const BRAKE_BEND := 0.8
const LEAN_BEND := 0.4
## Steering the slide: the line bent by the stick (rad/s for each whole
## stick off full into the slide, not lessened by the brake): full into it
## round 2's line, less wider, against it wider again (twice LINE_STEER at
## full counter-steer), and the lean held tighter by as much again; against
## it the nose holds DRIFT_COUNTER of its angle (the air drift's).
const LINE_STEER := 0.3
const DRIFT_COUNTER := SkyPlane.DRIFT_COUNTER
## Backing up: Brake pressed afresh once stopped (let go since the stop:
## held on from the roll it stays stopped, however long) and held this long
## (s) backs it up, to at most
## REVERSE_SPEED (m/s, under SLIDE_MIN so it never slides), gaining it at
## REVERSE_PUSH and losing it with the brake let go at REVERSE_STOP (m/s²);
## the stick turns it at up to REVERSE_TURN (rad/s, at REVERSE_SPEED; a
## quarter of it barely moving); it looks REVERSE_LOOK m behind its middle
## for the land's edge (the tail's over it).
const REVERSE_DELAY := 0.4
const REVERSE_SPEED := 1.6
const REVERSE_PUSH := 2.5
const REVERSE_STOP := 4.0
const REVERSE_TURN := 0.8
const REVERSE_LOOK := 1.2
## Pivoting: stopped, Brake, Boost and the stick turn it on its wheels at
## SPOT_TURN rad/s; rolling with the throttle open (WASH_FULL of it is
## enough) the tail wheel turns it at the full TAXI_TURN however slow. Into something, a hit under HIT_FELT
## m/s (pushing on it) is not felt; already in it, a move clear
## ESCAPE_REACH m on is heading out and goes.
const SPOT_TURN := 0.9
const WASH_FULL := 0.3
const HIT_FELT := 1.0
const ESCAPE_REACH := 0.5
## The grit thrown off the wheels (`grit` 0 to 1): full sliding sideways at
## SPRAY_FULL m/s, and braking straight at most SPRAY_BRAKE of it (full at
## SPRAY_BRAKE_AT m/s); how fast it follows (s).
const SPRAY_FULL := 7.0
const SPRAY_BRAKE := 0.3
const SPRAY_BRAKE_AT := 14.0
const EASE_GRIT := 0.08
## The bank it leans out of a slide by, per radian of slip, and the
## seconds the tail takes to come down after the touch.
const SLIDE_LEAN := 0.12
const TAIL_DOWN := 1.2
## Stopped: slower than STOP_SPEED for STOP_HOLD seconds.
const STOP_SPEED := 0.25
const STOP_HOLD := 0.25
## The touch's settle: a small hop or two on the wheels (heights m, lengths
## s), as the scripted landing's.
const SETTLE := Vector2(0.09,0.025)
const SETTLE_TIME := Vector2(0.26,0.16)
## Go-arounds: low over the land under LOW_PASS m, then back over GO_AROUND.
const LOW_PASS := 3.0
const GO_AROUND := 8.0
## Rising air is calmed near the land: none under CALM_LOW m over it, all
## of it from CALM_HIGH m.
const CALM_LOW := 1.0
const CALM_HIGH := 5.0
## How far on the stop's margin to the edge is looked for (m).
const MARGIN_REACH := 80.0

var plane: RefCounted
var phase := AIR
## Seconds in this phase, and since `begin`.
var time := 0.0
var elapsed := 0.0
## The engine running (0 to 1) and the throttle (-1 to 1), for the hum and
## the propeller; the pilot's hop out (0 in, 1 out).
var engine := 1.0
var throttle := 0.0
var hop := 0.0
## What the last touch was ("" none yet; its grade).
var last_touch := ""
## On the wheels: sliding or not, the nose off its track now (radians,
## heading less track), power-sliding (braked and steered) now, and the grit
## thrown off the wheels (0 to 1, for the caller's spray and hiss).
var sliding := false
var slip := 0.0
var power := false
var grit := 0.0
## The side the slide's nose is out to (1 or -1, 0 not sliding), and
## backing up now.
var drift_side := 0.0
var reversing := false
## In the air: the dive remembered (radians, nose down; and its sink down
## the nose's line, m/s), and the sink remembered (m/s), as `grade` reads
## them at the touch.
var dive := 0.0
var dive_sink := 0.0
var sink_seen := 0.0
## The numbers (see the header).
var stats := {}
## Seconds left before the wheels count, and the hop's kick still lifting
## (m/s).
var _grace := 0.0
var _kick := 0.0
## Off an edge, not yet flying: the speed it has (m/s) and seconds dipping
## (negative: not dipping).
var _dip_speed := 0.0
var _dip_time := -1.0
## The air step's velocity before the wheels met the land, and its pose.
var _air_velocity := Vector3.ZERO
var _air_pitch := 0.0
var _air_bank := 0.0
var _air_rolling := false
var _air_slip := 0.0
## On the wheels: the velocity over the ground (global XZ, m/s), the touch's
## pitch and hit (0 to 1), seconds since the touch, seconds of loose wheels
## left, seconds slow, where it touched (for the rollout), the land's height
## last seen under it, and the way it last went (for the stop's margin).
var _v := Vector2.ZERO
var _touch_pitch := 0.0
var _thump_k := 0.0
var _since_touch := 0.0
var _loose := 0.0
var _slow_for := 0.0
var _pinned := false
var _touch_at := Vector3.ZERO
var _land_y := NAN
var _way := Vector2(0.0,-1.0)
## Low over the land since the last go-around; in a power-slide (for its
## count).
var _low := false
var _in_power := false
## Stopped: seconds Brake has been held (to back up), and whether it was
## let go since the stop (only a fresh press backs it up); backing up,
## stopped at the land's edge behind (said once).
var _brake_held := 0.0
var _brake_fresh := true
var _at_edge := false
## The run-up on the brakes: how hard it strains (0 to 1, for the caller's
## rumble and shake), and the let-go's lunge left (0 to 1, easing off).
var strain := 0.0
var _surge := 0.0
## Taking off: the tail up (0 to 1), the nose brought up on the mains (0 to
## 1 of the way to ROTATE_NOSE), and seconds into the unstick (-1: none),
## its speed and nose at the let-go.
var _tail := 0.0
var _rot := 0.0
var _unstick := -1.0
var _unstick_speed := 0.0
var _unstick_nose := 0.0
## Its height through the unstick, kept here: the plane's skim would pop it
## up to SKIM over the grass the moment it flies.
var _unstick_y := 0.0
## A load hung under it (set from outside each frame, e.g. by scripts/
## carry/carry_host.gd from carry_weights.gd LOAD; none by default): the
## share of the rolling push it loses, m/s more it needs to lift off the
## wheels, times longer the unstick hangs, m/s more the wings need off an
## edge, the most the throttle rolls it (m/s), and too heavy to fly (it
## won't lift off, and stops at the land's edge rather than roll off it:
## `held_by_load` while it is held there).
var load_roll := 0.0
var load_top := INF
var load_lift := 0.0
var load_unstick := 1.0
var load_dip := 0.0
var too_heavy := false
var held_by_load := false

## Takes charge of `on_plane`: in the air (`on_ground` false, flying as it
## is), or stood stopped where it is (`on_ground`, as a parked plane boarded
## without the takeoff sequence).
## Over this speed along the land (m/s) a flown touch is no landing: the
## wheels leave it to the flight's own contact (endless flight's weighted
## presets, scripts/endless/flight_contact.gd: a scrape or a crash). INF,
## the default: every touch is graded as a landing, as ever.
var land_most := INF

## Endless Flight's default handling. The wheels own turf impacts at any speed.
var bush := false
var cruise_latched := false
var launch_charge := 0.0
var _pull_held := false
const LAUNCH_SPOOL := 0.22
# The axle rides a moving surface. Measure travel relative to the wheels,
# so lifting the tail or moving the elevator can't put energy into a jump.
var _support := NAN
var _travel := 0.0
var jump_y := NAN
var _edge := false
var _wing_share := 1.0
var _wing_load := 0.0
const TRAVEL_DOWN := 0.085
const TRAVEL_UP := 0.055
const SPRING := 22.0
const DAMPING := 0.48
const WING_CLEAR := 3.5
const WING_DELAY := 0.38
## An unassisted jump carries on tumbling past the minimum flying speed.
const CATCH_SPEED := 16.0
## Seconds to load the wings after a drop, or a fast/rising launch.
const WING_LOAD := Vector2(1.35,0.45)
var gliding := false
var roll_metres := 0.0
var room := MARGIN_REACH
const BUSH_TOP := 26.0
const BUSH_PUSH := 6.25
const BUSH_STEER := 1.4
const BUSH_REVERSE := 3.6
const BUSH_STEP := 0.28
const CLIMB_GRADE := 0.95
var carve := 0.0
## Traction recovered by straightening a powered slide. Seconds of
## sideways travel at full slip, spent once on catching the slide.
var drift_load := 0.0
const BUSH_BRAKE := 8.5
## A slam loses extra forward speed. The gear takes the vertical impact.
const ABSORB := 12.0
const HOP_KEEP := 0.88
const BUSH_SCRUB := 13.0
const DROP_GRADE := 0.65

## Off the wheels the body turns freely (`_tumble`). Torques are rad/s² at
## full bite: the elevator, the rudder and a lean's ailerons; over the drag
## (per s: pitch, yaw, roll) each gives the fastest it turns. The controls
## bite BITE_LEAST stood still and in full by about AIR_FULL m/s.
const AIR_PITCH := 7.5
const AIR_YAW := 5.0
const AIR_ROLL := 15.0
const AIR_DRAG := Vector3(2.4,2.0,2.8)
const AIR_FULL := 20.0
const BITE_LEAST := 0.4
## The mouse's turn, and the roll button's flick: how fast it goes round
## (rad/s), how hard it starts and how hard it stops (rad/s²).
const AIR_LOOK := 2.6
const ROLL_FLICK := 10.0
const FLICK_BITE := 110.0
const FLICK_STOP := 45.0
## The tail's pull into the wind, how much of the path's slope the nose
## takes, the dihedral's levelling and the lean a held turn settles at.
const VANE := 4.5
const PATH_NOSE := 0.95
const LEVEL := 6.0
const TURN_LEAN := 0.42
## More than WHEELS_TILT off the land (radians) it isn't landing on its
## wheels: the hull strikes and bounces (STRIKE_GIVE back, STRIKE_RUB of it
## as friction, at least STRIKE_HOP m/s up), then it rights itself. After
## STRIKES_MOST in one jump it goes on its wheels regardless.
const WHEELS_TILT := 0.75
const STRIKE_REACH := 3.0
const STRIKES_MOST := 4
const STRIKE_GIVE := 0.35
const STRIKE_RUB := 0.35
const STRIKE_HOP := 2.6
const STRIKE_SPIN := 9.0
const STRIKE_KEEP := 0.85
const RIGHTING := 34.0
const RIGHTING_TIME := 0.7
const INERTIA := 0.7
## The wings catch with the body's up this far up and the nose this far
## along the path (cosines).
const CATCH_UP := 0.55
const CATCH_NOSE := 0.25
## The wheels' contact in the figure's frame, which it is drawn scaled about,
## and the ends of the plane at toy size: tail, spinner, wingtips, fin, top.
const AXLE := Vector3(0.0,-PlaneStrip.WHEEL_DROP,-PlaneStrip.WHEEL)
const HULL: Array[Vector3] = [Vector3(0.0,-0.12,0.66),Vector3(0.0,0.0,-0.72),Vector3(-0.66,-0.1,-0.1),Vector3(0.66,-0.1,-0.1),
	Vector3(-0.7,0.3,-0.15),Vector3(0.7,0.3,-0.15),Vector3(0.0,0.28,0.68),Vector3(0.0,0.34,-0.1),Vector3(-0.2,-0.41,-0.28),Vector3(0.2,-0.41,-0.28)]
## The body's turning (rad/s about its own axes), on the wheels and off them;
## seconds left of righting itself, and the strikes this jump.
var turning := Vector3.ZERO
var strikes := 0
var _righting := 0.0
var _swing := Vector3.ZERO
## What is left of a roll asked for (radians, signed; a whole turn while it
## waits for the height to do it in, `_clear_under` m).
var _flick := 0.0
var _clear_under := 0.0

func begin(on_plane: RefCounted, on_ground := false) -> void:
	roll_metres = 0.0
	room = MARGIN_REACH
	_support = NAN
	_travel = 0.0
	_wing_share = 1.0
	jump_y = NAN
	cruise_latched = false
	launch_charge = 0.0
	_pull_held = false
	gliding = false
	carve = 0.0
	drift_load = 0.0
	plane = on_plane
	_enter(STOPPED if on_ground else AIR)
	strain = 0.0
	_surge = 0.0
	_tail = 0.0
	_rot = 0.0
	_unstick = -1.0
	elapsed = 0.0
	engine = 1.0
	throttle = 0.0
	hop = 0.0
	last_touch = ""
	_grace = 0.0
	_kick = 0.0
	_dip_time = -1.0
	_air_velocity = plane.velocity
	_air_pitch = float(plane.pitch)
	_air_bank = float(plane.bank)
	_air_slip = 0.0
	_v = Vector2.ZERO
	_loose = 0.0
	_thump_k = 0.0
	sliding = false
	slip = 0.0
	power = false
	grit = 0.0
	drift_side = 0.0
	reversing = false
	dive = 0.0
	dive_sink = 0.0
	sink_seen = 0.0
	_brake_held = 0.0
	_brake_fresh = true
	_low = false
	stats = {"touches":[],"bounces":0,"go_arounds":0,"touch_and_gos":0,"off_edge":0,"early_exits":0,
		"rollout":NAN,"time_to_stop":NAN,"stopped":false,"bounce_reasons":{},"greasers":0,
		"slide_distance":0.0,"peak_slip":0.0,"power_slides":0,"stop_margin":NAN,"stop_grade":"","reverses":0,"lift_offs":0}

## Off an edge and falling, the wings not yet carrying it.
func dipping() -> bool:
	return phase == AIR and _dip_time >= 0.0

func flying() -> bool:
	return phase == AIR

func jumping() -> bool:
	return phase == JUMP

func on_ground() -> bool:
	return phase in [ROLL,STOPPED,EXIT]

## True stood still with the pilot still in: Exit gets out.
func can_exit() -> bool:
	return phase == STOPPED

func done() -> bool:
	return phase == OUT

## What a touch like this one is (see the header): "greaser", "firm",
## "hot", "hard" or "wingtip", which stick, or "tumble", "rough" or "slam",
## which hop. `slip` is the air drift's (SkyPlane `slip`); `dive` and
## `dive_sink` the dive (radians nose down, and m/s down the nose's line;
## by default the nose's and the sink).
static func grade(speed: float, sink: float, bank: float, pitch: float, slope: float, rolling := false, drift_slip := 0.0, dive_now := NAN, dive_sink_now := NAN) -> String:
	if rolling: return "tumble"
	if slope > TOUCH_SLOPE: return "rough"
	if slams(maxf(0.0,-pitch) if is_nan(dive_now) else dive_now,sink if is_nan(dive_sink_now) else dive_sink_now): return "slam"
	if absf(bank) > TOUCH_BANK: return "wingtip"
	if sink > TOUCH_SINK or pitch < TOUCH_NOSE: return "hard"
	if speed > TOUCH_FAST: return "hot"
	if sink <= GREASE_SINK and absf(bank) <= GREASE_BANK and pitch >= GREASE_NOSE and absf(drift_slip) <= GREASE_SLIP: return "greaser"
	return "firm"

## Whether a dive this steep (radians nose down) or sinking this hard down
## its line (m/s) is flown straight into the ground.
static func slams(dive_now: float, dive_sink_now: float) -> bool:
	return dive_now > SLAM_ANGLE or dive_sink_now > SLAM_SINK

## Whether a touch of this grade stays on the wheels.
static func sticks(touch_grade: String) -> bool:
	return not touch_grade in HOPS

## How hard a touch hits, 0 (a greaser's) to 1.
static func thump(speed: float, sink: float, bank: float) -> float:
	var k := maxf((sink-GREASE_SINK)/(THUMP_SINK-GREASE_SINK),(speed-TOUCH_FAST)/THUMP_FAST)
	k = maxf(k,(absf(bank)-TOUCH_BANK)/(PI*0.5-TOUCH_BANK))
	return clampf(k,0.0,1.0)

## What a touch now would be, as `grade` reads the plane at the touch,
## the dive and sink remembered ("" not flying).
func grade_now(floor_at: Callable) -> String:
	if phase != AIR or plane == null: return ""
	var v: Vector3 = plane.velocity
	var at := Vector2(plane.position.x,plane.position.z)
	var now := _dive_now()
	return grade(Vector2(v.x,v.z).length(),maxf(sink_seen,maxf(0.0,-v.y-_kick)),float(plane.bank),float(plane.pitch),_slope(floor_at,at,v),
		bool(plane.get("rolling")),float(plane.get("slip")),maxf(dive,now.x),maxf(dive_sink,now.y))

## Whether a touch now would be a greaser (for a landing mark).
func would_grease(floor_at: Callable) -> bool:
	return grade_now(floor_at) == "greaser"

## One step. `input` is the plane's (SkyPlane `step`), plus `exit` (true on
## the frame Exit is asked for). `ground` is the flight's solids (SkyGlide
## `step`), `floor_at` Callable(Vector2) -> float, the land's height under a
## global XZ point (NAN off the land: the wheels' ground); `air` as the
## flight's. `blocked`, if given, Callable(Vector3) -> bool, true where
## something stands in the way of the wheels. Returns what happened:
##   touch {speed, sink, bank, grade, ...}, settled {grade, k} (it stuck),
##   greaser, thump {k} (a hard one), bounce {reason, sink, speed} (a hop),
##   slide (it broke loose), caught (it gripped again), stopped {margin},
##   off_edge {speed}, wings {speed} (the dip over, flying), go_around, not_yet (Exit
##   before the stop), hit (slid into something), out (the pilot is out).
func step(delta: float, input: Dictionary, ground: Callable, floor_at: Callable, air := Callable(), blocked := Callable()) -> Dictionary:
	var out := {}
	time += delta
	elapsed += delta
	if bool(input.get("exit",false)) and phase in [AIR,ROLL,JUMP]:
		out["not_yet"] = true
		stats.early_exits += 1
	# The tyres take the upward push until the ground lets go. The
	# forward impulse carries over the lip even with the motor cut.
	if bush and phase in [ROLL,JUMP] and not reversing and not too_heavy:
		var gust: Vector2 = input.get("eddy",Vector2.ZERO)
		if gust.x > 0.0 and _v.length() > 2.0:
			var room_left := maxf(0.0,minf(load_top,BUSH_TOP+12.0)-_v.length())
			_v += _v.normalized()*minf(room_left,gust.x)*(1.0-float(input.get("brake",0.0)))
		if jumping(): jump_y += gust.y
	if bush: _pull_away(delta,input,ground,blocked,out)
	match phase:
		AIR: _fly(delta,input,ground,floor_at,air,out)
		ROLL: _roll(delta,input,floor_at,blocked,out)
		JUMP: _jump(delta,input,floor_at,blocked,out)
		STOPPED: _stopped(delta,input,floor_at,out)
		EXIT:
			engine = maxf(0.0,engine-delta/PlaneLanding.SPIN)
			throttle = -1.0
			hop = clampf((time-PlaneLanding.BEAT_TIME)/PlaneLanding.HOP_TIME,0.0,1.0)
			_hold(floor_at)
			if time >= PlaneLanding.BEAT_TIME+PlaneLanding.HOP_TIME:
				engine = 0.0
				hop = 1.0
				_enter(OUT)
				out["out"] = true
		OUT: _hold(floor_at)
	if bush and (on_ground() or jumping() or out.has("lifted") or out.has("off_edge")):
		engine = 1.0 if float(input.get("boost",0.0)) > 0.05 or reversing or cruise_latched or launch_charge > 0.0 else 0.0
		gliding = flying() and engine == 0.0
	return out

## A fresh pull asks for flight. A flare held through touchdown keeps
## rolling, and a tap at rest lets the prop finish winding up.
func _pull_away(delta: float, input: Dictionary, ground: Callable, blocked: Callable, out: Dictionary) -> void:
	var look: Vector2 = input.get("look",Vector2.ZERO)
	var pull := float(input.get("pitch",0.0)) > ROTATE_PULL or look.y > 0.006
	var asked := pull and not _pull_held
	_pull_held = pull
	if phase not in [STOPPED,ROLL,JUMP] or too_heavy or input.get("exit",false):
		launch_charge = 0.0
		return
	if not asked and launch_charge == 0.0: return
	var speed := _v.length()
	var run := smoothstep(0.0,SkyPlane.WING_SPEED+load_dip,speed)
	if not jumping() and run < 1.0:
		launch_charge += delta/(LAUNCH_SPOOL*(1.0-run))
		if launch_charge < 1.0: return
	launch_charge = 0.0
	if jumping() and (_attitude().y.y < CATCH_UP or _righting > 0.0): return
	# Use the flight body's padded underside, including low bridges.
	var pos: Vector3 = plane.position
	if ground.is_valid():
		var surface: Variant = ground.call(pos)
		if surface is Vector2 and pos.y < surface.y and surface.y-pos.y < 2.0: return
		if surface is float and surface > pos.y+0.3: return
	if blocked.is_valid() and (blocked.call(pos+Vector3.UP) or blocked.call(pos+Vector3.UP*2.0)): return
	var fwd := Vector2(-sin(plane.heading),-cos(plane.heading))
	var flat := _v if not reversing else Vector2.ZERO
	var floor_speed := SkyPlane.WING_SPEED+load_dip+2.5
	# Give the nose a rate instead of snapping it up to the launch angle.
	var nose := maxf(float(plane.pitch),0.04)
	var rise := maxf(float(plane.velocity.y),lerpf(10.0,3.2,run))
	if not jumping(): rise = maxf(rise,float(plane.velocity.y)+2.2)
	# The spring supplies the missing speed. At pace retain the lateral
	# momentum of a slide and the upward motion off a ramp.
	if speed < floor_speed:
		var reach := pos+Vector3(fwd.x,0.5,fwd.y)
		if blocked.is_valid() and blocked.call(reach):
			# Push off the face before the nose pulls the plane forward.
			# Straight up alone can catch a wing on a tapering jamb.
			var away := _obstacle_normal(blocked).normalized()
			if away.is_zero_approx(): away = -fwd
			flat = flat.slide(away)+away*4.5
			rise = maxf(rise,sqrt(maxf(0.0,floor_speed*floor_speed-flat.length_squared())))
		else:
			var along := flat.dot(fwd)
			var across := flat-fwd*along
			flat = across+fwd*maxf(along,sqrt(maxf(0.0,floor_speed*floor_speed-rise*rise-across.length_squared())))
	var moving := Vector3(flat.x,rise,flat.y)
	var lean := float(plane.bank)
	var rates := turning if phase != STOPPED else Vector3.ZERO
	rates.x = maxf(rates.x,1.8)
	_lift(moving.length(),nose,false)
	plane.take_path(moving)
	plane.take_turn(nose,lean,rates)
	_wing_share = lerpf(0.35,0.75,run)
	_wing_load = 0.38
	cruise_latched = true
	jump_y = NAN
	strain = 0.0
	_surge = 0.0
	last_touch = ""
	stats.lift_offs += 1
	out["lifted"] = {"speed":plane.speed}

func _enter(next: int) -> void:
	carve = 0.0
	_pinned = false
	_slow_for = 0.0
	if next != JUMP: turning = Vector3.ZERO
	phase = next
	time = 0.0

## Bush controls allow steering in place and holding Brake through
## the stop to back up. Assisted landings require a fresh press.
func _stopped(delta: float, input: Dictionary, floor_at: Callable, out: Dictionary) -> void:
	engine = 1.0
	throttle = -0.3
	grit = 0.0
	_hold(floor_at)
	var boost := clampf(float(input.get("boost",0.0)),0.0,1.0)
	var brake := clampf(float(input.get("brake",0.0)),0.0,1.0)
	var turn := clampf(float(input.get("turn",0.0)),-1.0,1.0)
	if boost <= 0.0 or absf(turn) > DRIFT_ONSET: strain = maxf(0.0,strain-delta*2.0)
	if brake <= 0.3: _brake_fresh = true
	_brake_held = _brake_held+delta if brake > 0.3 and boost <= 0.0 and (bush or _brake_fresh) else 0.0
	_at_edge = false
	if _pinned:
		if boost > 0.0 and brake <= 0.3 and is_zero_approx(turn): return
		_pinned = false
	if boost > 0.0 and brake <= 0.3:
		if strain > 0.0:
			out["let_go"] = {"strain":strain}
			_surge = strain
		strain = 0.0
		roll_metres = 0.0
		if bush: last_touch = ""
		_enter(ROLL)
		_v = Vector2.ZERO
		sliding = false
		reversing = false
		_since_touch = INF
	elif boost > 0.0 and brake > 0.3 and absf(turn) <= DRIFT_ONSET:
		# Run up on the brakes: full power, held, straining.
		throttle = boost
		strain = minf(1.0,strain+delta/SPOOL_TIME)
		out["spool"] = {"strain":strain}
	elif boost > 0.0 and absf(turn) > DRIFT_ONSET:
		# The prop's wash on the rudder, the brakes holding: round on the spot.
		throttle = boost-brake
		plane.heading = float(plane.heading)-turn*SPOT_TURN*delta
	elif _brake_held >= REVERSE_DELAY:
		roll_metres = 0.0
		if bush: last_touch = ""
		_enter(ROLL)
		_v = Vector2.ZERO
		sliding = false
		reversing = true
		_since_touch = INF
		stats.reverses += 1
		out["reverse"] = true
	elif bool(input.get("exit",false)): _enter(EXIT)
	elif bush and absf(turn) > 0.0 and brake <= 0.3:
		# Steer in place even when there's no room to roll forward.
		plane.heading = float(plane.heading)-turn*BUSH_STEER*delta

# --- In the air ----------------------------------------------------------------------

func _fly(delta: float, input: Dictionary, ground: Callable, floor_at: Callable, air: Callable, out: Dictionary) -> void:
	if bush:
		if float(input.get("boost",0.0)) > 0.05: cruise_latched = false
		gliding = not cruise_latched and float(input.get("boost",0.0)) <= 0.05
		input["glide"] = gliding
		input["wing_speed"] = SkyPlane.WING_SPEED+load_dip
		input["clearance"] = PlaneStrip.contact(clampf(float(plane.pitch),-0.1,0.35))
		input["wing_share"] = smoothstep(0.0,1.0,_wing_share)
		if _wing_share < 1.0: _wing_share = minf(1.0,_wing_share+delta/_wing_load)
	engine = 0.0 if gliding else 1.0
	grit = 0.0
	var calm := air
	if air.is_valid(): calm = func(p: Vector3) -> Dictionary: return calmed(air.call(p),p,floor_at)
	if _dip_time >= 0.0: plane.airborne = minf(float(plane.airborne),SkyPlane.FALL_TIME)
	var nose_was := float(plane.pitch)
	plane.step(delta,input,ground,calm)
	throttle = float(plane.throttle)
	if _unstick >= 0.0: _heavy(delta,nose_was,floor_at)
	if _dip_time >= 0.0: _dip(delta,input,out)
	# A hop's kick, lifting it clear and dying away.
	if _kick > 0.0:
		plane.position.y += _kick*delta
		_kick = maxf(0.0,_kick-BOUNCE_PULL*delta)
	_grace = maxf(0.0,_grace-delta)
	var at := Vector2(plane.position.x,plane.position.z)
	var land := float(floor_at.call(at))
	if not is_nan(land): _land_y = land
	_watch_go_around(land,out)
	var on_land: bool = not is_nan(land) and plane.skimming and plane.position.y <= land+SkyPlane.SKIM+0.05
	# The first step into a cliff can overlap it by only centimetres.
	# Leave the contact for FlightContact instead of planting the wheels
	# on a wall and launching off the suspension on the following frame.
	if bush and on_land and plane.weighted:
		var slope := _wall_normal(floor_at,at)
		if slope.length() > 1.4 and slope.dot(Vector2(plane.velocity.x,plane.velocity.z)) < 0.0:
			on_land = false
	if on_land and _grace <= 0.0:
		var pace := Vector2(_air_velocity.x,_air_velocity.z).length()
		if bush or pace <= land_most:
			if bush:
				# Use this frame's velocity before the skim flattened it.
				_air_velocity = plane.contact.get("velocity",_air_velocity)
			_touch(at,land,floor_at,out)
			return
	_remember(delta,on_land)
	# Riding the land during the grace counts as no sink: graded then on
	# its speed alone (and on what is remembered).
	_air_velocity = plane.velocity
	_air_pitch = float(plane.pitch)
	_air_bank = float(plane.bank)
	_air_rolling = bool(plane.rolling)
	_air_slip = float(plane.slip)

## One step of the dip: the nose eased down (the stick let go), the speed
## gained down the dive and from the throttle, lost climbing; at FLY_SPEED
## (or after DIP_MAX s) the wings catch it and the fall eases away.
func _dip(delta: float, input: Dictionary, out: Dictionary) -> void:
	_dip_time += delta
	var look: Vector2 = input.get("look",Vector2.ZERO)
	if is_zero_approx(float(input.get("pitch",0.0))) and is_zero_approx(look.y):
		plane.pitch = lerpf(float(plane.pitch),DIP_NOSE,1.0-exp(-delta/EASE_DIP))
	var boost := clampf(float(input.get("boost",0.0)),0.0,1.0)
	_dip_speed = clampf(_dip_speed+(-DIP_GAIN*sin(float(plane.pitch))+boost*PUSH)*delta,0.0,SkyPlane.FAST)
	plane.speed = maxf(_dip_speed,SkyPlane.SLOW)
	if _dip_speed >= FLY_SPEED+load_dip or _dip_time >= DIP_MAX:
		_dip_time = -1.0
		plane.speed = maxf(_dip_speed,FLY_SPEED+load_dip)
		out["wings"] = {"speed":_dip_speed}

## The dive now: Vector2(radians nose down, m/s down the nose's line).
func _dive_now() -> Vector2:
	var pitch := float(plane.pitch)
	var nose := maxf(0.0,-asin(sin(pitch)) if bush else -pitch)
	return Vector2(nose,float(plane.speed)*sin(nose))

## The dive and the sink remembered: each the larger of now and the last
## forgetting at its rate; riding the land (a hop's grace) nothing is
## forgotten, so a slam can't be ridden out on the ground.
func _remember(delta: float, riding: bool) -> void:
	var now := _dive_now()
	var sink := maxf(0.0,-float(plane.velocity.y)-_kick)
	var keep := 0.0 if riding else 1.0
	dive = maxf(now.x,dive-DIVE_FORGET*delta*keep)
	dive_sink = maxf(now.y,dive_sink-SINK_FORGET*delta*keep)
	sink_seen = maxf(sink,sink_seen-SINK_FORGET*delta*keep)

## The air at `p` (`here`, the flight's) with its rising part calmed near
## the land (CALM_LOW to CALM_HIGH m over it).
static func calmed(here: Dictionary, p: Vector3, floor_at: Callable) -> Dictionary:
	var wind: Vector3 = here.get("wind",Vector3.ZERO)
	if wind.y <= 0.0: return here
	var land := float(floor_at.call(Vector2(p.x,p.z)))
	if is_nan(land): return here
	var out := here.duplicate()
	wind.y *= smoothstep(CALM_LOW,CALM_HIGH,p.y-land)
	out["wind"] = wind
	return out

## Low over the land, then back up high without stopping: a go-around.
func _watch_go_around(land: float, out: Dictionary) -> void:
	var over := float(plane.position.y)-(land if not is_nan(land) else _land_y)
	if is_nan(over): return
	if over < LOW_PASS and not is_nan(land): _low = true
	elif _low and over > GO_AROUND:
		_low = false
		stats.go_arounds += 1
		out["go_around"] = true

## The wheels meet the land: graded on the air step before.
func _touch(at: Vector2, land: float, floor_at: Callable, out: Dictionary) -> void:
	_dip_time = -1.0
	var v := _air_velocity
	var speed := Vector2(v.x,v.z).length()
	var sink := maxf(maxf(0.0,-v.y),sink_seen)
	var slope := _slope(floor_at,at,v)
	var climb := 0.0
	if bush:
		_air_pitch = wrapf(_air_pitch,-PI,PI)
		# Land relative to the hillside. A descending slope can catch a
		# fast descent softly, while an uphill face hits much harder.
		var grade_xy := _gradient(floor_at,at).limit_length(DROP_GRADE)
		climb = Vector2(v.x,v.z).dot(grade_xy)
		sink = maxf(0.0,climb-v.y)
	var kind := grade(speed,sink,_air_bank,_air_pitch,slope,_air_rolling,_air_slip,dive,dive_sink)
	if bush:
		if sink > ABSORB or _air_rolling or absf(_air_bank) > 0.65 or absf(_air_pitch) > PI*0.5:
			kind = "tumble" if _air_rolling else "slam"
		elif not sticks(kind): kind = "firm"
	last_touch = kind
	var touch := {"t":elapsed,"speed":speed,"sink":sink,"bank":_air_bank,"pitch":_air_pitch,"slope":slope,"grade":kind,"result":kind,
		"dive":dive,"dive_sink":dive_sink}
	dive = 0.0
	dive_sink = 0.0
	sink_seen = 0.0
	(stats.touches as Array).append(touch)
	out["touch"] = touch
	_low = true
	if not sticks(kind):
		_bounce(kind,sink,speed,out)
		if not bush: return
		if absf(_air_pitch) > PI*0.5 and speed > 0.1:
			plane.heading = atan2(-v.x,-v.z)
		plane.bank = 0.0
	roll_metres = 0.0
	gliding = false
	cruise_latched = false
	_enter(ROLL)
	reversing = false
	drift_side = 0.0
	_thump_k = 0.0 if kind == "greaser" else thump(speed,sink,_air_bank)
	_v = Vector2(v.x,v.z)
	if _thump_k > 0.0:
		_v = _v.normalized()*maxf(0.0,speed-THUMP_SCRUB*sink) if speed > 0.01 else Vector2.ZERO
		_loose = LOOSE_TIME*_thump_k
		out["thump"] = {"k":_thump_k}
	else:
		_loose = 0.0
	if not sticks(kind): _v *= HOP_KEEP
	if kind == "greaser":
		stats.greasers += 1
		out["greaser"] = true
	# A wingtip first drags that side and kicks the nose round.
	if kind == "wingtip": plane.heading = float(plane.heading)-signf(_air_bank)*WINGTIP_KICK*clampf(absf(_air_bank)/(PI*0.5),0.0,1.0)
	slip = _slip_now()
	sliding = absf(slip) > SLIDE_SLIP and _v.length() > SLIDE_MIN
	if sliding: out["slide"] = true
	_touch_pitch = clampf(_air_pitch,-0.1,0.35)
	_since_touch = 0.0
	_slow_for = 0.0
	_touch_at = plane.position
	plane.rolling = false
	plane.spin = 0.0
	plane.knife = 0.0
	if sticks(kind): out["settled"] = {"grade":kind,"k":_thump_k}
	_place_on(land,floor_at,0.0)
	if bush:
		_travel = 0.0
		plane.g_load = 1.0
		plane.carry(plane.position,Vector3(_v.x,climb-sink,_v.y),_v.length())

## The assisted plane uses a kick. The bush plane rebounds on its gear.
func _bounce(reason: String, sink: float, speed: float, out: Dictionary) -> void:
	stats.bounces += 1
	var reasons: Dictionary = stats.bounce_reasons
	reasons[reason] = int(reasons.get(reason,0))+1
	out["bounce"] = {"reason":reason,"sink":sink,"speed":speed}
	if bush: return
	_kick = minf(BOUNCE_UP+BOUNCE_GIVE*sink,BOUNCE_TOP)
	_grace = BOUNCE_GRACE
	plane.pitch = maxf(float(plane.pitch),BOUNCE_NOSE)
	plane.speed = maxf(float(plane.speed)-BOUNCE_SCRUB,SkyPlane.FLAP_SLOW)
	plane.rolling = false
	plane.spin = 0.0
	plane.bank = 0.0
	plane.knife = 0.0
	# Its own bank's memory too, so the wings come up level, not just drawn so.
	plane.set("_free_bank",0.0)
	plane.set("_lean",0.0)
	plane.set("drift",0.0)
	plane.set("slip",0.0)
	plane.position.y += 0.15
	if plane.velocity.y < 0.0: plane.velocity.y = 0.0
	dive = 0.0
	dive_sink = 0.0
	sink_seen = 0.0

# --- On the wheels -------------------------------------------------------------------

## The nose off the way it goes (radians, heading less track; 0 slow).
func _slip_now() -> float:
	if _v.length() < 0.3: return 0.0
	return angle_difference(atan2(-_v.x,-_v.y),float(plane.heading))

func _roll(delta: float, input: Dictionary, floor_at: Callable, blocked: Callable, out: Dictionary) -> void:
	engine = 1.0
	_since_touch += delta
	_loose = maxf(0.0,_loose-delta)
	var boost := clampf(float(input.get("boost",0.0)),0.0,1.0)
	var brake := clampf(float(input.get("brake",0.0)),0.0,1.0)
	var turn := clampf(float(input.get("turn",0.0)),-1.0,1.0)
	var lean := clampf(float(input.get("lean",0.0)),-1.0,1.0)
	var look: Vector2 = input.get("look",Vector2.ZERO)
	var pull := float(input.get("pitch",0.0)) > ROTATE_PULL or look.y > 0.002
	throttle = boost-brake if boost > 0.0 else -1.0
	_surge *= exp(-delta/SURGE_TIME)
	var rotate := false
	var at := Vector2(plane.position.x,plane.position.z)
	var heading := float(plane.heading)
	var heading_was := heading
	# The slope pulls it, any way it leans.
	var grade_xy := _gradient(floor_at,at)
	if bush:
		grade_xy = grade_xy.limit_length(DROP_GRADE)
		_v -= grade_xy*(FlightWeight.G/(1.0+grade_xy.length_squared()))*delta
	else: _v -= grade_xy*SLOPE_PULL*delta
	var road_top := minf(BUSH_TOP if bush else ROLL_TOP,load_top)
	# At speed the handbrake breaks traction in a turn. Straight
	# coasting loses speed to rolling resistance alone.
	var drag := 1.8 if bush else ROLL_DRAG
	var braking := (BUSH_BRAKE if bush else WHEEL_BRAKE)*brake
	var scrub := BUSH_SCRUB if bush else SCRUB
	var speed := _v.length()
	var track := atan2(-_v.x,-_v.y) if speed > 0.3 else heading
	# Backing up: Boost calls it off (it stops, then rolls on forwards).
	if reversing and boost > 0.0 and _v.dot(Vector2(-sin(heading),-cos(heading))) > -STOP_SPEED: reversing = false
	power = brake > 0.3 and absf(turn) > DRIFT_ONSET and speed > POWER_MIN and not reversing
	var grip := GRIP*(1.0-LOOSE_GRIP*clampf(_loose/LOOSE_TIME,0.0,1.0))
	# The tail wheel turns it more the faster it goes, and at its full with
	# the throttle open (the prop's wash on the rudder), stood still or not.
	var steer := -turn*TAXI_TURN*lerpf(0.25,1.0,clampf(maxf(speed/TAXI_FULL,boost/WASH_FULL),0.0,1.0))
	if bush:
		# Load the outside wheel before carving. Unload immediately on
		# a reversal so the old turn doesn't fight the new input.
		if carve*turn <= 0.0: carve = 0.0
		carve = move_toward(carve,turn,delta*5.5)
		var pace := smoothstep(8.0,32.0,speed)
		var lock := lerpf(turn,carve,0.85*pace)
		var rudder := maxf(boost*0.85,smoothstep(0.0,3.0,speed))
		steer = -lock*BUSH_STEER*lerpf(0.45,1.0,rudder)*lerpf(1.0,0.62,pace)
	var beta := angle_difference(track,heading)
	if reversing:
		sliding = false
	elif not sliding and speed > SLIDE_MIN:
		# Asked more than the wheels hold, the drift's lean, a power-slide,
		# or already well off its way: it breaks loose.
		var drift_asked := absf(lean) > 0.5 and absf(turn) > DRIFT_ONSET
		if power or drift_asked or (not bush and absf(steer)*speed > grip) or absf(beta) > SLIDE_SLIP:
			sliding = true
			drift_side = 0.0
			out["slide"] = true
	if reversing:
		_in_power = false
		drift_side = 0.0
		# Backing up as a car backs: the stick turns the nose the other way
		# (stick right, the tail goes right); the brake held keeps it going.
		var fwd := Vector2(-sin(heading),-cos(heading))
		var along := minf(_v.dot(fwd),0.0)
		var back_speed := BUSH_REVERSE if bush else REVERSE_SPEED
		var rate := BUSH_STEER if bush else REVERSE_TURN*lerpf(0.25,1.0,clampf(-along/REVERSE_SPEED,0.0,1.0))
		heading += turn*rate*delta
		fwd = Vector2(-sin(heading),-cos(heading))
		if brake > 0.3 and boost <= 0.0: along = move_toward(along,-back_speed*brake,(7.0 if bush else REVERSE_PUSH)*delta)
		else: along = move_toward(along,0.0,(10.0 if bush else REVERSE_STOP)*delta)
		_v = fwd*along
		beta = 0.0
	elif bush and sliding:
		# The tyre path answers the stick immediately. The nose swings
		# farther into the corner, then springs back onto that path.
		var tight := clampf(brake+absf(lean)*0.6,0.0,1.0)
		var steer_rate := steer*(1.0+0.24*tight)
		track += steer_rate*delta
		var want := -turn*lerpf(0.0,0.70,tight)*smoothstep(2.0,9.0,speed)
		beta = move_toward(beta,want,delta*(5.8 if beta*turn >= 0.0 else 4.4))
		heading = track+beta
		var side := absf(sin(beta))
		var driving := boost > 0.3 and power
		var loss := maxf(braking*absf(cos(beta)),scrub*side*side)
		if driving: loss *= 0.55
		var drive := BUSH_PUSH*boost*(1.0-load_roll)*cos(beta) if speed < road_top else 0.0
		speed = maxf(0.0,speed+(drive-loss-drag*(1.0-boost))*delta)
		_v = Vector2(-sin(track),-cos(track))*speed
		stats.slide_distance += speed*delta
		stats.peak_slip = maxf(float(stats.peak_slip),absf(beta))
		if power and not _in_power: stats.power_slides += 1
		_in_power = power
		if driving and speed > 8.0: drift_load = minf(0.6,drift_load+side*delta)
		if (absf(beta) < CATCH and (absf(turn) < DRIFT_ONSET or tight < 0.15)) or speed < SLIDE_MIN:
			if speed > 8.0 and drift_load > 0.2 and boost > 0.3 and brake < 0.3:
				_surge = drift_load/0.6
				out["drift_release"] = _surge
				# A clean exit still pays off at full taxi speed.
				_v += _v.normalized()*minf(4.0*_surge,maxf(0.0,minf(load_top,BUSH_TOP+4.0)-speed))
			drift_load = 0.0
			sliding = false
			out["caught"] = true
	elif sliding:
		# The slide keeps the side its nose went out to; the stick into it or
		# against it (counter-steer) is how far it holds it out.
		if drift_side == 0.0 or absf(beta) < CATCH and absf(turn) < DRIFT_ONSET:
			drift_side = signf(beta) if absf(beta) > CATCH*0.5 else signf(-turn)
		var into := -turn*drift_side
		# The nose swings to the angle the stick asks; braked, further; with
		# the throttle open too, right round on its wheels.
		var angle := SLIDE_ANGLE
		var rate := PIVOT
		if power:
			angle = lerpf(BRAKE_ANGLE,POWER_ANGLE,boost)
			rate = lerpf(BRAKE_PIVOT,POWER_PIVOT,boost)
		var want := drift_side*angle*(into if into >= 0.0 else -into*DRIFT_COUNTER)
		# Braked, the tail stays where a blip of throttle swung it (never past
		# POWER_ANGLE, however the line is steered away from the nose).
		if power and signf(beta) == signf(want) and absf(beta) > absf(want): want = signf(beta)*minf(absf(beta),POWER_ANGLE)
		var next := move_toward(beta,want,rate*delta)
		heading += next-beta
		beta = next
		# The scrub: the more sideways, the more; the brakes along the wheels.
		var side := sin(beta)
		var loss := drag*(1.0-boost)+maxf(braking*absf(cos(beta)),scrub*side*side)
		var push := boost*ROLL_PUSH*(1.0-load_roll)*(1.0-brake)*cos(beta) if speed < road_top else 0.0
		speed = maxf(0.0,speed+(push-loss)*delta)
		# The path bends towards the nose, and the stick bends the line:
		# into the slide tighter, against it wider.
		var bend := SLIDE_BEND*(1.0-BRAKE_BEND*brake)*(1.0+LEAN_BEND*absf(lean))
		track += clampf(beta,-bend*delta,bend*delta)
		if speed > SLIDE_MIN: track += drift_side*(into-1.0+absf(lean))*LINE_STEER*_drift_strength()*delta
		beta = angle_difference(track,heading)
		_v = Vector2(-sin(track),-cos(track))*speed
		stats.slide_distance += speed*delta
		if speed > SLIDE_MIN: stats.peak_slip = maxf(float(stats.peak_slip),absf(beta))
		if power and not _in_power: stats.power_slides += 1
		_in_power = power
		if absf(beta) < CATCH and absf(turn) < DRIFT_ONSET or speed < SLIDE_MIN and not power:
			sliding = false
			drift_side = 0.0
			out["caught"] = true
	else:
		_in_power = false
		drift_side = 0.0
		# Gripping: the tail wheel steers and the wheels hold the way it
		# points; slowed straight by the drag and the brakes.
		heading += steer*delta
		var fwd := Vector2(-sin(heading),-cos(heading))
		var along := _v.dot(fwd)
		along = move_toward(along,0.0,(drag*(1.0-boost)+braking)*delta)
		if along < road_top:
			along = minf(along+boost*(BUSH_PUSH if bush else ROLL_PUSH)*(1.0-load_roll)*(1.0+SURGE*_surge)*(1.0-brake)*delta,road_top)
		_v = fwd*along
		beta = 0.0
		# Only the assisted studies let the elevator rotate the plane on its wheels.
		rotate = not bush and boost > 0.0 and brake <= 0.3 and along >= ROTATE_FROM and pull
	plane.heading = heading
	slip = beta
	speed = _v.length()
	if speed > 0.3 or (bush and speed > 0.0): _way = _v.normalized()
	var want_grit := clampf(speed*absf(sin(beta))/SPRAY_FULL,0.0,1.0) if sliding else 0.0
	want_grit = maxf(want_grit,SPRAY_BRAKE*brake*clampf(speed/SPRAY_BRAKE_AT,0.0,1.0))
	grit = lerpf(grit,want_grit,1.0-exp(-delta/EASE_GRIT))
	var next_at := at+_v*delta
	var obstructed := false
	if blocked.is_valid() and speed > 0.0 and _blocks(blocked,at,next_at):
		if bush and not reversing and speed >= HIT_FELT:
			_slide_hit(speed,out,_obstacle_normal(blocked))
			return
		# Into something: stopped short with a thump, never through it.
		if speed >= HIT_FELT: out["hit"] = {"speed":speed}
		obstructed = true
		_v = Vector2.ZERO
		speed = 0.0
		sliding = false
		drift_load = 0.0
		next_at = at
	if reversing and speed > 0.0:
		# Backing up never takes it off the land: stopped with its tail at
		# the edge.
		var back := _v.normalized()
		if is_nan(float(floor_at.call(next_at))) or is_nan(float(floor_at.call(next_at+back*REVERSE_LOOK))):
			if not _at_edge: out["edge_behind"] = true
			_at_edge = true
			_v = Vector2.ZERO
			speed = 0.0
			next_at = at
		else: _at_edge = false
	held_by_load = false
	if too_heavy and not reversing and speed > 0.0 and is_nan(float(floor_at.call(next_at+_v.normalized()*REVERSE_LOOK))):
		# Too heavy to fly: the load holds it back at the edge (it won't
		# roll off into a fall it can't climb out of).
		if not _at_edge: out["too_heavy"] = true
		_at_edge = true
		held_by_load = true
		_v = Vector2.ZERO
		speed = 0.0
		next_at = at
	var land := float(floor_at.call(next_at))
	var last_support := _support
	# Heightfields never end. At a lip, let go before the wheel probes
	# drag the frame down the face. Keep the reverse stop at a drop.
	if bush and speed > 0.0 and not is_nan(land):
		var here := float(floor_at.call(at))
		var run := speed*delta
		var ahead := float(floor_at.call(next_at+_way*0.8))
		if here-land > maxf(0.08,run*DROP_GRADE) or (not is_nan(ahead) and here-ahead > (run+0.8)*DROP_GRADE):
			if reversing or too_heavy:
				next_at = at
				land = here
				speed = 0.0
				_v = Vector2.ZERO
			else: land = NAN
		elif land-here > maxf(BUSH_STEP,run*CLIMB_GRADE) or (land-here > run*CLIMB_GRADE and ahead-here > (run+0.8)*CLIMB_GRADE):
			# The tyres can climb a short step or scramble up a slope.
			# A cliff still deflects the plane, even at taxi speed.
			if not reversing and speed >= HIT_FELT:
				_slide_hit(speed,out,_wall_normal(floor_at,next_at))
				return
			if speed >= HIT_FELT: out["hit"] = {"speed":speed}
			obstructed = true
			next_at = at
			land = here
			speed = 0.0
			_v = Vector2.ZERO
	if is_nan(land):
		if bush:
			_leave_wheels(true)
			_jump(delta,input,floor_at,blocked,out)
			return
		stats.off_edge += 1
		out["off_edge"] = {"speed":speed}
		plane.position = Vector3(next_at.x,plane.position.y,next_at.y)
		_lift(speed,0.0,true)
		_dip_speed = speed
		_dip_time = 0.0
		plane.slip = -clampf(beta,-1.2,1.2)
		return
	if bush and not last_touch.is_empty(): roll_metres += next_at.distance_to(at)
	plane.carry(Vector3(next_at.x,plane.position.y,next_at.y),Vector3(_v.x,plane.velocity.y if bush else 0.0,_v.y),speed)
	var prior_pitch := float(plane.pitch)
	var prior_bank := float(plane.bank)
	var ground_pitch := _place_on(land,floor_at,smoothstep(0.0,TAIL_DOWN,_since_touch))
	# The tail comes up as it rolls on its mains, following the slope.
	var tail_up := (boost > 0.0 or bush) and brake <= 0.3 and not sliding and not reversing
	var tail_target := smoothstep(TAIL_FROM,TAIL_FULL,speed) if tail_up else 0.0
	if bush and sliding and boost > 0.3:
		tail_target = 0.75*smoothstep(TAIL_FROM,TAIL_FULL,speed)
	_tail = move_toward(_tail,tail_target,delta/TAIL_TIME)
	if not rotate: _rot = move_toward(_rot,0.0,2.0*ROTATE_RATE/ROTATE_NOSE*delta)
	if _tail > 0.0 or _rot > 0.0:
		var was := float(plane.pitch)
		var level := lerpf(was,TAIL_NOSE+ground_pitch if bush else TAIL_NOSE,_tail)
		if rotate: _rot = minf(1.0,_rot+ROTATE_RATE/maxf(ROTATE_NOSE-level,0.05)*delta)
		var nose := lerpf(level,maxf(ROTATE_NOSE,level),_rot)
		plane.pitch = nose
		plane.position.y += PlaneStrip.contact(nose)-PlaneStrip.contact(was)
	if bush:
		# The fuselage pitches onto the new slope over several frames.
		var target := float(plane.pitch)
		plane.pitch = lerpf(prior_pitch,target,1.0-exp(-delta/0.10))
		plane.position.y += PlaneStrip.contact(plane.pitch)-PlaneStrip.contact(target)
		if delta > 0.0:
			# The turn it would leave the wheels with.
			var pitching := clampf((float(plane.pitch)-prior_pitch)/delta,-1.6,1.6)
			var yawing := clampf(angle_difference(heading_was,heading)/delta,-2.5,2.5)
			var rolling := clampf((float(plane.bank)-prior_bank)/delta,-1.2,1.2)
			var rates := _attitude().inverse()*(Vector3.UP*yawing)+Vector3(pitching,0.0,-rolling)
			turning = turning.lerp(rates,1.0-exp(-delta/0.05))
		_ride_gear(delta,last_support)
		if jumping(): return
	if rotate and _rot >= 1.0 and speed >= LIFT_SPEED+load_lift and not too_heavy:
		stats.lift_offs += 1
		out["lifted"] = {"speed":speed}
		_surge = 0.0
		var nose := float(plane.pitch)
		_lift(speed,nose,false)
		_unstick = 0.0
		_unstick_speed = speed
		_unstick_nose = nose
		_unstick_y = float(plane.position.y)
		return
	# Stopped: slow with the throttle shut or the brakes on; backing up, once
	# the brake is let go.
	var held := (brake <= 0.3 and boost <= 0.0) if reversing else (boost <= 0.0 or brake > 0.3)
	var pinned := bush and obstructed and not reversing and is_zero_approx(turn)
	held = held or pinned
	_slow_for = _slow_for+delta if speed < STOP_SPEED and held else 0.0
	if _slow_for >= STOP_HOLD:
		_v = Vector2.ZERO
		plane.set_pace(0.0)
		sliding = false
		slip = 0.0
		grit = 0.0
		var margin := edge_margin(floor_at,Vector2(plane.position.x,plane.position.z),_way,bush)
		room = margin
		if not bool(stats.stopped):
			stats.stopped = true
			stats.time_to_stop = elapsed
			stats.rollout = Vector2(plane.position.x-_touch_at.x,plane.position.z-_touch_at.z).length()
			stats.stop_margin = margin
			stats.stop_grade = last_touch
		reversing = false
		drift_side = 0.0
		_brake_held = 0.0
		_brake_fresh = brake <= 0.3
		drift_load = 0.0
		_enter(STOPPED)
		_pinned = pinned and boost > 0.0
		out["stopped"] = {"margin":margin}

## Follow the height of the mains with a damped spring. The tyres can push
## up but never pull down. When the road drops away only gravity is left.
func _ride_gear(delta: float, previous: float) -> void:
	if delta <= 0.0 or not is_finite(previous): return
	var road := (_support-previous)/delta
	var relative := float(plane.velocity.y)-road
	var left := delta
	while left > 0.0:
		var dt := minf(left,1.0/120.0)
		var force := -SPRING*SPRING*_travel-2.0*DAMPING*SPRING*relative
		relative += maxf(-FlightWeight.G,force)*dt
		_travel += relative*dt
		if _travel < -TRAVEL_DOWN:
			# Bottoming the strut dissipates most of the impact. Only a
			# descent contributes to a kick on top of the slope's own rise.
			_travel = -TRAVEL_DOWN
			relative = clampf(-minf(relative,0.0)-maxf(0.0,road),0.0,10.0)*0.32
		left -= dt
	if reversing or too_heavy:
		_travel = minf(_travel,TRAVEL_UP)
		if _travel >= TRAVEL_UP: relative = minf(relative,0.0)
	plane.position.y += _travel
	plane.velocity.y = road+relative
	if _travel > TRAVEL_UP: _leave_wheels(false)

func _leave_wheels(edge: bool) -> void:
	_edge = edge
	jump_y = plane.velocity.y
	_surge = 0.0
	grit = 0.0
	plane.speed = plane.velocity.length()
	plane.g_load = 0.0
	plane.skimming = false
	strikes = 0
	_righting = 0.0
	_flick = 0.0
	_clear_under = 0.0
	_enter(JUMP)

## A jump is part of the drive. The prop can build speed, and a gust
## can lift it. The body turns freely through it (`_tumble`), keeping
## the turn it left the wheels with.
func _jump(delta: float, input: Dictionary, floor_at: Callable, blocked: Callable, out: Dictionary) -> void:
	var boost := clampf(float(input.get("boost",0.0)),0.0,1.0)
	throttle = boost if boost > 0.0 else -1.0
	var speed := _v.length()
	var top := minf(load_top,BUSH_TOP)
	# On the frame of a drop the engine already pushed in _roll.
	if time > 0.0 and speed < top:
		speed = minf(top,speed+BUSH_PUSH*(1.0-load_roll)*boost*delta)
		_v = _way*speed
	var at := Vector2(plane.position.x,plane.position.z)
	var to := at+_v*delta
	var y := float(plane.position.y)+(jump_y-0.5*FlightWeight.G*delta)*delta
	jump_y -= FlightWeight.G*delta
	var land := float(floor_at.call(to))
	var wall := is_finite(land) and land > y+speed*delta*DROP_GRADE
	if speed > 0.0 and (wall or (blocked.is_valid() and _blocks(blocked,at,to))):
		if wall: _slide_hit(speed,out,_wall_normal(floor_at,to))
		else: _slide_hit(speed,out,_obstacle_normal(blocked))
		to = at
		land = float(floor_at.call(to))
		speed = _v.length()
	var body := _tumble(delta,input,boost)
	# It turns about the middle of the plane as drawn, not the flight's own
	# point down by the wheels.
	var shift := _attitude()*_middle()-body*_middle()
	_pose(body)
	to += Vector2(shift.x,shift.z)
	y += shift.y
	var moving := Vector3(_v.x,jump_y,_v.y)
	plane.carry(Vector3(to.x,y,to.y),moving,moving.length())
	if not last_touch.is_empty(): roll_metres += _v.length()*delta
	var water := is_nan(land)
	var gap := y-(float(plane.water)+SkyPlane.SKIM if water else land+PlaneStrip.contact(TAIL_NOSE))
	_clear_under = gap
	var grade_xy := Vector2.ZERO if water else _gradient(floor_at,to).limit_length(DROP_GRADE)
	var normal := Vector3(-grade_xy.x,1.0,-grade_xy.y).normalized()
	var tilt := body.y.angle_to(normal)
	if gap < STRIKE_REACH and (tilt > WHEELS_TILT and strikes < STRIKES_MOST):
		# Not on its wheels: whatever is lowest hits and kicks it round.
		if _strike(body,normal,float(plane.water) if water else land,grade_xy,out): return
	# Use the same wheel probes as the ground run, including on a slope.
	elif not water and gap < 0.4 and y <= _wheel_rest(land,floor_at).w+PlaneStrip.contact(plane.pitch):
		# Touch down on the same run. Feed the impact back through the
		# suspension, without recording a landing or losing the slide.
		var rise := _v.dot(grade_xy)
		var sink := maxf(0.0,rise-jump_y)
		_v = _v.move_toward(Vector2.ZERO,THUMP_SCRUB*maxf(0.0,sink-2.0))
		if sink > 2.0: out["thump"] = {"k":clampf((sink-2.0)/THUMP_SINK,0.0,1.0)}
		_upright_angles(body)
		_touch_pitch = plane.pitch
		_since_touch = 0.0
		_travel = 0.0
		_enter(ROLL)
		_place_on(land,floor_at,0.0)
		plane.g_load = 1.0
		plane.carry(plane.position,Vector3(_v.x,jump_y,_v.y),_v.length())
		jump_y = NAN
		return
	# Hand shallow water contact to the ordinary water skim. Everywhere
	# else the wings need room, time off the wheels and enough airspeed, and
	# the plane more or less upright with its nose into the wind.
	var skim := water and gap <= 0.0
	if not skim:
		if time < WING_DELAY or gap < WING_CLEAR or plane.speed < CATCH_SPEED+load_dip: return
		if _righting > 0.0 or body.y.y < CATCH_UP or (-body.z).dot(moving.normalized()) < CATCH_NOSE: return
		# Rolling under a held lean, not till it is round on that side: the
		# wings' own knife edge would snap it across.
		if float(input.get("lean",0.0))*float(plane.bank) < -0.1: return
		if _flick != 0.0 and absf(_flick) < TAU: return
	_upright_angles(body)
	if skim:
		plane.position.y = float(plane.water)+SkyPlane.SKIM
		moving.y = 0.0
	var nose := float(plane.pitch)
	var lean := float(plane.bank)
	var rates := turning
	var sideways := angle_difference(atan2(-_v.x,-_v.y),float(plane.heading)) if _v.length() > 0.3 else 0.0
	_lift(speed,nose,false)
	plane.slip = -sideways
	plane.take_path(moving)
	plane.take_turn(nose,lean,rates)
	_grace = 0.0
	# A launch up a slope carries through the crest. Over a drop it
	# takes longer to break the fall, especially off a short run.
	var ready := maxf(smoothstep(23.0,38.0,speed),smoothstep(-2.0,4.0,moving.y))
	_wing_load = lerpf(WING_LOAD.x,WING_LOAD.y,ready)
	_wing_share = 1.0 if skim else 0.0
	jump_y = NAN
	if _edge or water:
		stats.off_edge += 1
		out["off_edge"] = {"speed":speed}
	else:
		stats.lift_offs += 1
		out["lifted"] = {"speed":speed,"crest":true}
	if not skim: out["wings"] = {"speed":plane.speed}

## The body's attitude this step of a jump. `turning` (rad/s about its own
## axes: x nose up, y nose left, z left wing down) is turned by torques: the
## elevator and rudder, with more bite the more air and prop wash run over
## them; a lean on the ailerons, and the roll button's flick; the tail
## swinging the nose into the wind; the wings' dihedral levelling it; and
## the air's drag. Nothing limits the angles.
func _tumble(delta: float, input: Dictionary, boost: float) -> Basis:
	var body := _attitude()
	if delta <= 0.0: return body
	var look: Vector2 = input.get("look",Vector2.ZERO)
	var pitch := clampf(float(input.get("pitch",0.0)),-1.0,1.0)
	var turn := clampf(float(input.get("turn",0.0)),-1.0,1.0)
	var lean := clampf(float(input.get("lean",0.0)),-1.0,1.0)
	var moving := Vector3(_v.x,jump_y,_v.y)
	var wind := clampf(moving.length_squared()/(AIR_FULL*AIR_FULL),0.0,1.4)
	var bite := lerpf(BITE_LEAST,1.0,clampf(wind*0.7+boost*0.5,0.0,1.0))
	if _righting > 0.0: bite *= 0.3
	var torque := Vector3(pitch*AIR_PITCH,-turn*AIR_YAW,-lean*AIR_ROLL)*bite
	# The tail: the nose comes round to the path, a little over it going down.
	if moving.length() > 1.0:
		var path := Vector3(moving.x,moving.y*PATH_NOSE,moving.z).normalized()
		var off := (body.inverse()*path).cross(Vector3.FORWARD)*-VANE*wind
		torque.x += off.x*(1.0-0.6*absf(pitch))
		torque.y += off.y*(1.0-0.6*absf(turn))
	# The dihedral, and the stick's lean into a turn against it.
	var up := body.inverse()*Vector3.UP
	torque.z += (-up.x-turn*TURN_LEAN)*LEVEL*(1.0-absf(lean))
	var drag := AIR_DRAG
	if _righting > 0.0:
		# Knocked over: it comes back wheels down whatever the stick says.
		_righting = maxf(0.0,_righting-delta)
		var axis := Vector3.UP.cross(up)
		axis = axis.normalized() if axis.length() > 0.02 else Vector3.BACK
		torque += axis*Vector3.UP.angle_to(up)*RIGHTING
		drag = AIR_DRAG*2.2
	turning += torque*delta
	turning += Vector3(look.y,-look.x,0.0)*AIR_LOOK
	# The flick waits for room to swing a wing under it, then full aileron
	# takes it round once and catches it level.
	if float(input.get("roll",0.0)) != 0.0 and _flick == 0.0: _flick = signf(float(input.roll))*TAU
	if _flick != 0.0 and _righting <= 0.0 and (absf(_flick) < TAU or _clear_under > WorldScale.span*0.5):
		var fast := minf(ROLL_FLICK,sqrt(2.0*FLICK_STOP*absf(_flick)))
		turning.z = move_toward(turning.z,-signf(_flick)*fast,FLICK_BITE*delta)
		_flick = move_toward(_flick,0.0,maxf(0.0,-turning.z*signf(_flick))*delta)
		if absf(_flick) < 0.06: _flick = 0.0
	turning *= Vector3(exp(-drag.x*delta),exp(-drag.y*delta),exp(-drag.z*delta))
	var rate := turning.length()
	if rate < 0.0001: return body
	return (body*Basis(turning/rate,rate*delta)).orthonormalized()

## Whether some part of the plane other than its wheels has met the land
## (`land` high under it, sloping by `grade_xy`): then the hit there stops
## the fall, scrubs the speed and turns the body about its middle.
func _strike(body: Basis, normal: Vector3, land: float, grade_xy: Vector2, out: Dictionary) -> bool:
	var origin: Vector3 = plane.position+Vector3.DOWN*PlaneStrip.FIGURE_DROP
	var deep := 0.0
	var arm := Vector3.ZERO
	for p: Vector3 in HULL:
		var r := body*(AXLE+(p-AXLE)*WorldScale.plane)
		var under := land+grade_xy.dot(Vector2(r.x,r.z))-origin.y-r.y
		if under > deep:
			deep = under
			arm = r
	if deep <= 0.0: return false
	arm -= body*_middle()
	plane.position.y += deep
	var v := Vector3(_v.x,jump_y,_v.y)
	var spin := body*turning
	var hit := v+spin.cross(arm)
	var into := -hit.dot(normal)
	if into > 0.0:
		var lever := arm.cross(normal)
		var push := (1.0+STRIKE_GIVE)*into/(1.0+lever.length_squared()/INERTIA)
		var along := hit.slide(normal)
		var kick := normal*push-along.limit_length(minf(STRIKE_RUB*push,along.length()*0.5))
		v += kick
		spin += arm.cross(kick)/INERTIA
	# Always enough of a hop to come round in.
	v += normal*maxf(0.0,STRIKE_HOP-v.dot(normal))
	turning = (body.inverse()*spin).limit_length(STRIKE_SPIN)
	var flat := Vector2(v.x,v.z)
	# It never bounces back the way it came.
	_v = flat*STRIKE_KEEP if flat.dot(_v) > 0.0 else Vector2.ZERO
	if _v.length() > 0.1: _way = _v.normalized()
	jump_y = v.y
	_flick = 0.0
	_righting = RIGHTING_TIME
	strikes += 1
	sliding = false
	power = false
	drift_load = 0.0
	plane.carry(plane.position,Vector3(_v.x,jump_y,_v.y),Vector3(_v.x,jump_y,_v.y).length())
	out["thump"] = {"k":clampf(into/THUMP_SINK,0.3,1.0)}
	return true

## The plane's attitude as a basis, as it is drawn (PlaneFigure `pose`).
func _attitude() -> Basis:
	return Basis.from_euler(Vector3(float(plane.pitch),float(plane.heading),-float(plane.bank)))

## Sets the plane's angles from `body`. One attitude can be written two ways
## (over the top: pitched past vertical, or turned about and upside down):
## the one nearer the angles now, so a flip runs through smoothly.
func _pose(body: Basis) -> void:
	var e := body.get_euler()
	var was := Vector3(float(plane.pitch),float(plane.heading),-float(plane.bank))
	var other := Vector3(PI-e.x,e.y+PI,e.z+PI)
	if _angles_off(other,was) < _angles_off(e,was): e = other
	plane.pitch = wrapf(e.x,-PI,PI)
	plane.heading = was.y+angle_difference(was.y,e.y)
	plane.bank = -wrapf(e.z,-PI,PI)

static func _angles_off(a: Vector3, b: Vector3) -> float:
	return absf(angle_difference(a.x,b.x))+absf(angle_difference(a.y,b.y))+absf(angle_difference(a.z,b.z))

## The same attitude with the pitch between straight down and straight up,
## for the wheels and the wings to take over from.
func _upright_angles(body: Basis) -> void:
	var e := body.get_euler()
	plane.pitch = e.x
	plane.heading = float(plane.heading)+angle_difference(float(plane.heading),e.y)
	plane.bank = -e.z

## The middle of the plane as drawn, from the figure's origin in its frame.
static func _middle() -> Vector3:
	return AXLE*(1.0-WorldScale.plane)

## How far a jump's turning has carried the plane's middle off the point the
## camera follows, eased in and out with the wheels leaving and landing.
func middle_swing(delta: float) -> Vector3:
	var want := Vector3.ZERO
	if jumping(): want = _attitude()*_middle()-Basis(Vector3.UP,atan2(-_way.x,-_way.y))*_middle()
	_swing = _swing.lerp(want,1.0-exp(-delta/0.1))
	return _swing

## Read both sides of a steep step, even when the wheels are still on
## flat ground. A glancing hit can then slide along a cliff like a wall.
func _wall_normal(floor_at: Callable, at: Vector2) -> Vector2:
	const REACH := 0.8
	var n := Vector2.ZERO
	for axis: Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
		var a := float(floor_at.call(at-axis*REACH))
		var b := float(floor_at.call(at+axis*REACH))
		if is_finite(a) and is_finite(b): n += axis*((a-b)/(2.0*REACH))
	return n

func _obstacle_normal(blocked: Callable) -> Vector2:
	var normal := Vector2.ZERO
	for i in 12:
		var d := Vector2.from_angle(TAU*i/12.0)
		if blocked.call(plane.position+Vector3(d.x,0.0,d.y)*1.2): normal -= d
	return normal

## Keep the tree impact in the wheels' velocity, without the airborne
## speed floor or vertical kick. A brush can deflect the track a little.
func clip_tree(keep: float, yaw: float) -> void:
	var deflection := clampf(yaw,-0.14,0.14)
	_v = _v.rotated(-deflection)*keep
	_way = _v.normalized()
	plane.heading += deflection
	plane.carry(plane.position,Vector3(_v.x,plane.velocity.y,_v.y),_v.length())

## Lose the velocity into the obstacle. Keep the tangential motion on a
## glancing hit and leave the heading alone when stopped head-on.
func _slide_hit(speed: float, out: Dictionary, normal: Vector2) -> void:
	if normal.length() > 0.1 and normal.dot(_way) < 0.0:
		_v = _v.slide(normal.normalized())*0.85
	else: _v = Vector2.ZERO
	# Do not snap the nose sideways as the prop presses a stationary
	# plane against an uneven face. At low speed the pilot steers.
	if _v.length() > maxf(speed*0.2,1.0):
		_way = _v.normalized()
		plane.heading = atan2(-_way.x,-_way.y)
	elif bush and phase == ROLL and speed > 3.0:
		# A small recoil, below the speed that would turn a reverse
		# motion into a drift. Leave steering and the throttle live.
		_v = -_way*minf(1.8,speed*0.16)
	else: _v = Vector2.ZERO
	plane.carry(plane.position,Vector3(_v.x,0.0,_v.y),_v.length())
	sliding = false
	power = false
	_in_power = false
	slip = 0.0
	drift_load = 0.0
	carve = 0.0
	out["hit"] = {"speed":speed}

## Whether the move from `at` to `to` (global XZ) runs into what `blocked`
## finds: in the way there and clear here; or, already in it (a swing of
## the nose, a pivot), going further in: not clear ESCAPE_REACH m on, and
## clear as far back. Deep in either way, it goes, so it never sticks.
func _blocks(blocked: Callable, at: Vector2, to: Vector2) -> bool:
	var y := float(plane.position.y)
	if not bool(blocked.call(Vector3(to.x,y,to.y))): return false
	if not bool(blocked.call(Vector3(at.x,y,at.y))): return true
	var way := (to-at).normalized()
	var on := at+way*ESCAPE_REACH
	if not bool(blocked.call(Vector3(on.x,y,on.y))): return false
	var back := at-way*ESCAPE_REACH
	return not bool(blocked.call(Vector3(back.x,y,back.y)))

## The plane's drift strength (SkyPlane `drift_strength`, `--drift`; 1 for
## a plane without one).
func _drift_strength() -> float:
	var strength: Variant = plane.get("drift_strength")
	return 1.0 if strength == null else float(strength)

## How far on from `at` along `way` the land goes before its edge (m, up to
## MARGIN_REACH).
static func edge_margin(floor_at: Callable, at: Vector2, way: Vector2, drops := false) -> float:
	var d := 0.0
	var prev := float(floor_at.call(at)) if drops else NAN
	while d < MARGIN_REACH:
		var h := float(floor_at.call(at+way*(d+0.25)))
		if is_nan(h) or (drops and prev-h > DROP_GRADE*0.25): return d
		prev = h
		d += 0.25
	return MARGIN_REACH

## The land's rise (m per m) along x and z under `at`.
static func _gradient(floor_at: Callable, at: Vector2) -> Vector2:
	var here := float(floor_at.call(at))
	if is_nan(here): return Vector2.ZERO
	var g := Vector2.ZERO
	var x := float(floor_at.call(at+Vector2(0.5,0.0)))
	var z := float(floor_at.call(at+Vector2(0.0,0.5)))
	if not is_nan(x): g.x = (x-here)/0.5
	if not is_nan(z): g.y = (z-here)/0.5
	return g

func _wheel_rest(land: float, floor_at: Callable) -> Vector4:
	var at := Vector2(plane.position.x,plane.position.z)
	return PlaneStrip.rest(func(p: Vector2) -> float:
		var h := float(floor_at.call(p))
		if is_nan(h) or (bush and absf(h-land) > at.distance_to(p)*DROP_GRADE): return land
		return h,at,float(plane.heading))

## Settle the tail from the touchdown attitude onto the slope. Returns
## the ground pitch so the tail can come up at speed.
func _place_on(land: float, floor_at: Callable, settle: float) -> float:
	var rest := _wheel_rest(land,floor_at)
	var pitch := lerpf(_touch_pitch,rest.y,settle)
	_support = rest.w
	var hops := 0.0 if bush else _hops(_since_touch)
	plane.pitch = pitch-hops*0.6
	plane.bank = lerpf(float(plane.bank),rest.z*settle+(0.0 if bush else SLIDE_LEAN*slip),0.2)
	plane.position.y = rest.w+PlaneStrip.contact(pitch)+hops
	return rest.y-PlaneStrip.REST_PITCH

## The touch's give, `t` s after it: a greaser's two small hops, or a hard
## one's squash and the little hop after (by its hit), then the settle's.
func _hops(t: float) -> float:
	if _thump_k > 0.0:
		if t < SQUASH_TIME: return -SQUASH*_thump_k*sin(PI*t/SQUASH_TIME)
		t -= SQUASH_TIME
		if t < HOP_TIME: return HOP*_thump_k*sin(PI*t/HOP_TIME)
		t -= HOP_TIME
	if t < SETTLE_TIME.x: return SETTLE.x*sin(PI*t/SETTLE_TIME.x)
	t -= SETTLE_TIME.x
	if t < SETTLE_TIME.y: return SETTLE.y*sin(PI*t/SETTLE_TIME.y)
	return 0.0

## Stood still where it is, on its wheels and tail skid.
func _hold(floor_at: Callable) -> void:
	_travel = 0.0
	_v = Vector2.ZERO
	plane.set_pace(0.0)
	slip = 0.0
	var at := Vector2(plane.position.x,plane.position.z)
	var land := float(floor_at.call(at))
	if is_nan(land): return
	_since_touch = INF
	_place_on(land,floor_at,1.0)

## Just off the wheels, heavy: the climb held back and let out, the speed
## slow to build, the nose slow to answer (the unstick's constants). Never
## held under the land (`floor_at`): with the nose kept down (over the
## ceiling) it runs on along it.
func _heavy(delta: float, nose_was: float, floor_at: Callable) -> void:
	_unstick += delta
	var u := clampf(_unstick/(UNSTICK_TIME*load_unstick),0.0,1.0)
	var most := _unstick_nose+UNSTICK_NOSE*_unstick
	if float(plane.pitch) > maxf(most,nose_was): plane.pitch = maxf(most,nose_was)
	plane.speed = minf(float(plane.speed),_unstick_speed+UNSTICK_PUSH/load_unstick*_unstick)
	var share := lerpf(UNSTICK_FLOAT,1.0,smoothstep(0.0,1.0,u))
	var climb := float(plane.speed)*sin(float(plane.pitch))
	plane.velocity.y = climb*share if climb > 0.0 else climb
	_unstick_y += float(plane.velocity.y)*delta
	var land := float(floor_at.call(Vector2(plane.position.x,plane.position.z)))
	if not is_nan(land): _unstick_y = maxf(_unstick_y,land+PlaneStrip.contact(float(plane.pitch)))
	plane.position.y = maxf(_unstick_y,float(plane.position.y)) if u >= 1.0 else _unstick_y
	# Hanging low over the grass, the wheels don't count as a touch.
	_grace = maxf(_grace,0.1)
	if u >= 1.0: _unstick = -1.0

## Off the wheels and flying: at `pace` m/s, the nose at `nose`; off an
## edge (`drop`) it falls a moment before the air catches it.
func _lift(pace: float, nose: float, drop: bool) -> void:
	drift_load = 0.0
	plane.resume(maxf(pace,SkyPlane.SLOW),nose)
	if drop: plane.airborne = 0.0
	_grace = BOUNCE_GRACE
	_tail = 0.0
	_rot = 0.0
	_unstick = -1.0
	_kick = 0.0
	sliding = false
	reversing = false
	drift_side = 0.0
	slip = 0.0
	grit = 0.0
	_in_power = false
	dive = 0.0
	dive_sink = 0.0
	sink_seen = 0.0
	_enter(AIR)

## The land's steepest slope under `at` (m per m), along the way `v` and
## across it.
static func _slope(floor_at: Callable, at: Vector2, v: Vector3) -> float:
	var way := Vector2(v.x,v.z)
	way = way.normalized() if way.length() > 0.01 else Vector2(0.0,-1.0)
	var side := Vector2(-way.y,way.x)
	var here := float(floor_at.call(at))
	if is_nan(here): return 0.0
	var most := 0.0
	for d: Vector2 in [way,-way,side,-side]:
		var h := float(floor_at.call(at+d*0.6))
		if not is_nan(h): most = maxf(most,absf(h-here)/0.6)
	return most

## Where the wheels set down (global), for the rollout.
func touched_at() -> Vector3:
	return _touch_at

## The speed over the ground while rolling (m/s).
func roll_speed() -> float:
	return _v.length()
