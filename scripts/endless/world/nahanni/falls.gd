extends RefCounted
## The broad, fly-through curtains share a spray pattern. The narrower
## meadow ribbon and short drop in the gorge have smaller impact pools.
const CURTAIN := {"chute_x":-0.15,"thread_spacing":3.6,"threads":0.82,
	"thickness":3.3,"veil_fade":0.84,"plume_round":3.1,"breakup":0.64,
	"surge_spacing":17.0,"fall_speed":14.5,"fall_accel":2.2,
	"lip_glass":7.2,"aeration":0.72,"streaks":0.92,"flicker":0.24,
	"mist":0.40,"base_mist":1.86,"base_mist_height":15.0,
	"base_mist_reach":19.0,"churn_height":3.6,"churn_reach":4.2,
	"glass_color":Color(0.12,0.42,0.45),"shade_color":Color(0.34,0.57,0.64),
	"world_gain":0.91}
const POOL := {"drift":2.5,"reach":14.0,"coverage":0.46,"ripples":0.92}

const MEADOW := {
	"wind_spray":true,"spread":2.5,"chute_width":0.34,"thread_gaps":0.36,
	"fall":{"thread_spacing":1.9,"threads":0.77,"thickness":2.4,
		"breakup":0.65,"streaks":0.85,"veil_fade":0.92,"flicker":0.24,
		"fall_speed":12.0,"fall_accel":2.0,"aeration":0.68,
		"mist":0.32,"base_mist":1.5,"base_mist_height":10.0,
		"base_mist_reach":12.0,"world_gain":0.95},
	"pool_foam":{"drift":2.0,"reach":10.0,"coverage":0.38,"ripples":0.77}
}
const GORGE := {
	"wind_spray":true,"spread":2.0,"chute_width":0.49,"thread_gaps":0.16,
	"fall":{"threads":0.73,"thread_spacing":2.0,"thickness":3.1,
		"breakup":0.51,"aeration":0.84,"lip_glass":2.0,"flicker":0.28,
		"streaks":0.84,"surge_spacing":8.0,"fall_speed":12.5,"fall_accel":1.9,
		"mist":0.33,"base_mist":1.3,"base_mist_height":6.0,"base_mist_reach":9.0,
		"churn_height":2.6,"churn_reach":3.6,"world_gain":0.90},
	"pool_foam":{"drift":3.2,"reach":12.0,"coverage":0.58,"ripples":0.87}
}
