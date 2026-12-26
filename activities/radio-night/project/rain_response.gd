extends Resource
## Scene-independent tuning. Call with local shelter coverage (0 = open, 1 = covered).
## Position, rain input, terrain, textures, audio clips and NodePaths belong to the host.

@export_range(0.05,10.0) var rain_change_rate := 1.8
@export_range(0.05,20.0) var shelter_response := 6.0
@export_range(0.0,1.0) var outside_gain := 0.64
@export_range(0.0,1.0) var covered_gain := 0.65
@export_range(0.01,2.0) var wet_rate := 0.24
@export_range(0.01,2.0) var collect_rate := 0.11
@export_range(0.0,2.0) var seep_rate := 0.021
@export_range(0.01,2.0) var pool_drain := 0.088
@export_range(0.01,2.0) var film_drain := 0.055

func rain_step(rain: float, goal: float, dt: float) -> float:
	return move_toward(rain,clampf(goal,0.0,1.0),dt*rain_change_rate)

func shelter_step(current: float, exposure_change: float, dt: float) -> float:
	return lerpf(current,clampf(exposure_change,0.0,1.0),1.0-exp(-dt*shelter_response))

func gain_open(rain: float, covered: float) -> float:
	return rain*outside_gain*cos(covered*PI*0.5)

func gain_covered(rain: float, covered: float) -> float:
	return rain*covered_gain*sin(covered*PI*0.5)

## Advance film first, using last tick's pool; then pass the new film to pool_step.
func film_step(film: float, pool: float, rain: float, dt: float) -> float:
	if rain > 0.001: return minf(1.0,film+dt*rain*wet_rate)
	if pool > 0.0: return film
	return move_toward(film,0.0,dt*film_drain)

func pool_step(pool: float, film: float, rain: float, dt: float) -> float:
	if rain > 0.001: return clampf(pool+dt*(rain*film*collect_rate-seep_rate),0.0,1.0)
	return move_toward(pool,0.0,dt*pool_drain)
