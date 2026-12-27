class_name MapPoolrooms
extends MapBase
## Map 7: "Basseyn" (Liminal Soviet Indoor Swimming Pool Complex — 3 INTERCONNECTED FLOORS)
## Massive 76m x 64m x 15.5m (x: -38..+38, z: -32..+32) liminal poolrooms bathhouse
## with Soviet Olympic municipal architecture across 3 playable levels (~9,500 m^2 total):
##   - Floor 1 (y = 0.0): Flooded Olympic Basin Atrium, ankle-deep glowing turquoise water,
##     white-tiled liminal archways, submerged cover islands & Soviet shower/locker vaults.
##   - Floor 2 (y = 4.5): Main Pool Deck Promenades, shallow side lap pools, tiled colonnade
##     galleries, lifeguard towers & Soviet sports locker alcoves.
##   - Floor 3 (y = 9.0): Upper Spectator Balconies, Diving Mezzanine & Cross-Atrium Skybridges
##     underneath glowing frosted-cyan skylights.
## Features 10 broad tiled staircases connecting all 3 floors (6 between F1<->F2, 4 between F2<->F3)
## plus open central & side lightwells for vertical combat.

const F2_Y: float = 4.5
const F3_Y: float = 9.0
const CEIL_Y: float = 15.5

# Gentle pulsing skylight/water shimmer lights for eerie liminal atmosphere
var _pool_lights: Array[Dictionary] = []
var _shimmer_t: float = 0.0


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.28, 0.44, 0.46)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.80, 0.82)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.46, 0.68, 0.70)
	env.fog_density = 0.0145

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _process(delta: float) -> void:
	if _pool_lights.is_empty():
		return
	_shimmer_t += delta
	for entry: Dictionary in _pool_lights:
		var lamp: OmniLight3D = entry["lamp"]
		var phase: float = entry["phase"]
		var base_e: float = entry["base_energy"]
		if is_instance_valid(lamp):
			lamp.light_energy = base_e * (0.90 + 0.10 * sin(_shimmer_t * 2.1 + phase))


func _build_map_geometry() -> void:
	# 1. Outer Enclosure Shell & Coffered Ceiling with Glowing Frosted Skylights (76m x 64m x 15.5m)
	add_box(Vector3(0.0, -0.25, 0.0), Vector3(77.2, 0.5, 65.2), "pool_tile_mosaic", Vector3(0.28, 0.28, 0.28), true)
	add_box(Vector3(0.0, CEIL_Y + 0.25, 0.0), Vector3(77.2, 0.5, 65.2), "pool_ceiling", Vector3(0.16, 0.16, 0.16), true)

	# Perimeter Walls (lower teal Soviet ceramic dado + upper gleaming white liminal tile)
	_build_outer_wall(Vector3(0.0, 0.0, -32.2), Vector3(76.8, CEIL_Y, 0.5))
	_build_outer_wall(Vector3(0.0, 0.0, 32.2), Vector3(76.8, CEIL_Y, 0.5))
	_build_outer_wall(Vector3(-38.2, 0.0, 0.0), Vector3(0.5, CEIL_Y, 64.8))
	_build_outer_wall(Vector3(38.2, 0.0, 0.0), Vector3(0.5, CEIL_Y, 64.8))

	# Soviet Olympic Banners & Enamel Pool Signs mounted high on the perimeter walls
	for bx: float in [-24.0, 0.0, 24.0]:
		add_box(Vector3(bx, 12.2, -31.85), Vector3(4.6, 5.2, 0.14), "soviet_banner", Vector3.ONE, false)
		add_box(Vector3(bx, 12.2, 31.85), Vector3(4.6, 5.2, 0.14), "soviet_banner", Vector3.ONE, false)
	for bz: float in [-18.0, 0.0, 18.0]:
		add_box(Vector3(-37.85, 11.8, bz), Vector3(0.14, 3.4, 5.2), "soviet_pool_sign", Vector3.ONE, false)
		add_box(Vector3(37.85, 11.8, bz), Vector3(0.14, 3.4, 5.2), "soviet_pool_sign", Vector3.ONE, false)

	# Glowing Frosted-Cyan Liminal Skylights embedded in the Ceiling
	for sx: float in [-24.0, -8.0, 8.0, 24.0]:
		for sz: float in [-22.0, 0.0, 22.0]:
			add_box(Vector3(sx, CEIL_Y - 0.05, sz), Vector3(9.0, 0.12, 8.0), "pool_skylight", Vector3.ONE, false)
	# Exposed Concrete Soviet Roof Beams spanning across the vast pool hall
	for tx: float in [-30.0, -16.0, 0.0, 16.0, 30.0]:
		add_box(Vector3(tx, CEIL_Y - 0.45, 0.0), Vector3(0.75, 0.90, 64.0), "pool_tile_white", Vector3(0.25, 0.25, 0.25), false)

	# 2. FLOOR 1 (y = 0.0): Flooded Liminal Basin, Shimmering Shallow Water & Tiled Arch Halls!
	_build_floor_1_geometry()

	# 3. FLOOR 2 (y = 4.5): Main Pool Deck, Side Lap Pools, Balustrades & 6 F1<->F2 Staircases!
	_build_floor_2_geometry()

	# 4. FLOOR 3 (y = 9.0): Spectator Balconies, Cross-Atrium Skybridges & 4 F2<->F3 Staircases!
	_build_floor_3_geometry()

	# 5. Tall Structural Soviet Mosaic Columns rising continuously through all 3 Floors
	for cx: float in [-16.0, 16.0]:
		for cz: float in [-12.0, 0.0, 12.0]:
			add_box(Vector3(cx, CEIL_Y * 0.5, cz), Vector3(1.35, CEIL_Y, 1.35), "pool_tile_teal", Vector3(0.35, 0.35, 0.35), true)
	for cx2: float in [-28.0, 28.0]:
		for cz2: float in [-20.0, 20.0]:
			add_box(Vector3(cx2, CEIL_Y * 0.5, cz2), Vector3(1.30, CEIL_Y, 1.30), "pool_tile_white", Vector3(0.35, 0.35, 0.35), true)

	# 6. Multi-Floor Liminal Lighting (bright overhead cyan skylights + eerie turquoise water-glow)
	_build_lighting()


func _build_outer_wall(center: Vector3, size: Vector3) -> void:
	# Lower Soviet seafoam tile band (0..3.6m) + upper crisp white liminal tiles (3.6..15.5m)
	add_box(Vector3(center.x, 1.8, center.z), Vector3(size.x, 3.6, size.z), "pool_tile_teal", Vector3(0.26, 0.26, 0.26), true)
	var upper_h := size.y - 3.6
	add_box(Vector3(center.x, 3.6 + upper_h * 0.5, center.z), Vector3(size.x, upper_h, size.z), "pool_tile_white", Vector3(0.24, 0.24, 0.24), true)


func _build_floor_1_geometry() -> void:
	# Ankle-deep translucent turquoise chlorinated water spanning the entire lower basin (non-colliding!)
	add_box(Vector3(0.0, 0.34, 0.0), Vector3(76.0, 0.06, 64.0), "pool_water", Vector3(0.18, 0.18, 0.18), false)

	# Central Flooded Olympic Basin (x: -16..+16, z: -12..+12):
	# Floating Soviet red-and-white swim lane dividers + tiled wading cover islands!
	var red_buoy := TextureFactory.get_material("playground_red")
	var white_buoy := TextureFactory.get_material("pool_tile_white")
	for lx: float in [-4.5, 4.5]:
		for iz: int in range(-9, 10, 3):
			add_box_mat(Vector3(lx, 0.36, float(iz)), Vector3(0.26, 0.22, 1.2), red_buoy if iz % 2 == 0 else white_buoy, false)

	# Central Tiled Pool Island Cover Blocks (crouch & stand cover in the heart of the flooded basin)
	add_box(Vector3(0.0, 0.85, 0.0), Vector3(3.6, 1.70, 3.6), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(0.0, 1.82, 0.0), Vector3(3.9, 0.24, 3.9), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), false)
	add_box(Vector3(-4.5, 0.68, -6.5), Vector3(2.4, 1.36, 0.65), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(4.5, 0.68, 6.5), Vector3(2.4, 1.36, 0.65), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)

	# Classic Liminal Poolrooms Arched Partition Walls on Floor 1 (West, East, North & South galleries!)
	# West Flooded Arch Galleries (x: -38..-16)
	_build_pool_arch_wall(Vector3(-23.0, 0.0, -24.0), Vector3(-23.0, 0.0, -12.0), 4.1, 3.8, 3.2, "pool_tile_white")
	_build_pool_arch_wall(Vector3(-23.0, 0.0, 12.0), Vector3(-23.0, 0.0, 24.0), 4.1, 3.8, 3.2, "pool_tile_white")
	_build_pool_arch_wall(Vector3(-23.0, 0.0, -12.0), Vector3(-23.0, 0.0, 12.0), 4.1, 4.4, 3.2, "pool_tile_white")
	_build_pool_arch_wall(Vector3(-31.0, 0.0, -14.0), Vector3(-16.0, 0.0, -14.0), 4.1, 4.2, 3.2, "pool_tile_teal")
	_build_pool_arch_wall(Vector3(-31.0, 0.0, 14.0), Vector3(-16.0, 0.0, 14.0), 4.1, 4.2, 3.2, "pool_tile_teal")

	# East Soviet Bathhouse & Shower Arch Galleries (x: +16..+38)
	_build_pool_arch_wall(Vector3(23.0, 0.0, -24.0), Vector3(23.0, 0.0, -12.0), 4.1, 3.8, 3.2, "pool_tile_teal")
	_build_pool_arch_wall(Vector3(23.0, 0.0, 12.0), Vector3(23.0, 0.0, 24.0), 4.1, 3.8, 3.2, "pool_tile_teal")
	_build_pool_arch_wall(Vector3(23.0, 0.0, -12.0), Vector3(23.0, 0.0, 12.0), 4.1, 4.4, 3.2, "pool_tile_white")
	_build_pool_arch_wall(Vector3(16.0, 0.0, -14.0), Vector3(31.0, 0.0, -14.0), 4.1, 4.2, 3.2, "pool_tile_teal")
	_build_pool_arch_wall(Vector3(16.0, 0.0, 14.0), Vector3(31.0, 0.0, 14.0), 4.1, 4.2, 3.2, "pool_tile_teal")

	# North & South Under-Deck Flooded Colonnade Pillars + Tiled Half-Wall Cover
	for px: float in [-12.0, 0.0, 12.0]:
		add_box(Vector3(px, 2.05, -22.0), Vector3(1.4, 4.1, 1.4), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(px, 2.05, 22.0), Vector3(1.4, 4.1, 1.4), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-6.0, 0.72, -22.0), Vector3(3.4, 1.44, 0.55), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(6.0, 0.72, -22.0), Vector3(3.4, 1.44, 0.55), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-6.0, 0.72, 22.0), Vector3(3.4, 1.44, 0.55), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(6.0, 0.72, 22.0), Vector3(3.4, 1.44, 0.55), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)

	# Tiled Shower/Changing Cover Blocks on Floor 1 outer wings
	for tz: float in [-22.0, -5.0, 18.0]:
		add_box(Vector3(-30.0, 0.75, tz), Vector3(2.8, 1.50, 0.65), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(30.0, 0.75, -tz), Vector3(2.8, 1.50, 0.65), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)


func _build_floor_2_geometry() -> void:
	# Exact non-overlapping Floor 2 deck slabs (top surface at y = F2_Y = 4.5, thickness 0.4)
	var fy := F2_Y - 0.2
	# North & South Full Promenade Decks (z: -32..-12 and +12..+32)
	add_box(Vector3(0.0, fy, -22.0), Vector3(76.0, 0.4, 20.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(0.0, fy, 22.0), Vector3(76.0, 0.4, 20.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)

	# West Wing around Far-West Stairwell Cutout (x in [-36, -31], z in [-10, +2])
	add_box(Vector3(-23.5, fy, 0.0), Vector3(15.0, 0.4, 24.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(-37.0, fy, 0.0), Vector3(2.0, 0.4, 24.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(-33.5, fy, -11.0), Vector3(5.0, 0.4, 2.0), "pool_deck_wet", Vector3(0.25, 0.25, 0.25), true)
	add_box(Vector3(-33.5, fy, 7.0), Vector3(5.0, 0.4, 10.0), "pool_deck_wet", Vector3(0.25, 0.25, 0.25), true)

	# East Wing around Far-East Stairwell Cutout (x in [+31, +36], z in [-2, +10])
	add_box(Vector3(23.5, fy, 0.0), Vector3(15.0, 0.4, 24.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(37.0, fy, 0.0), Vector3(2.0, 0.4, 24.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(33.5, fy, 11.0), Vector3(5.0, 0.4, 2.0), "pool_deck_wet", Vector3(0.25, 0.25, 0.25), true)
	add_box(Vector3(33.5, fy, -7.0), Vector3(5.0, 0.4, 10.0), "pool_deck_wet", Vector3(0.25, 0.25, 0.25), true)

	# Decorative Shallow Wading Pool Patches on Floor 2 North & South Wings (liminal glistening reflections!)
	add_box(Vector3(0.0, F2_Y + 0.03, -26.0), Vector3(22.0, 0.06, 6.5), "pool_water", Vector3(0.25, 0.25, 0.25), false)
	add_box(Vector3(0.0, F2_Y + 0.03, 26.0), Vector3(22.0, 0.06, 6.5), "pool_water", Vector3(0.25, 0.25, 0.25), false)
	# Low tiled curbs around the Floor 2 wading pools (with wide open entrances)
	add_box(Vector3(-5.5, F2_Y + 0.45, -22.5), Vector3(7.0, 0.90, 0.45), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(5.5, F2_Y + 0.45, -22.5), Vector3(7.0, 0.90, 0.45), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-5.5, F2_Y + 0.45, 22.5), Vector3(7.0, 0.90, 0.45), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(5.5, F2_Y + 0.45, 22.5), Vector3(7.0, 0.90, 0.45), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)

	# Central Atrium Low Tiled Balustrades on Floor 2 (leaving clean openings for the 4 Atrium stairs!)
	# North rim (z = -12.0): stair arrives at x = -10.0 (w=3.6 -> -11.8..-8.2)
	add_box(Vector3(-14.0, F2_Y + 0.55, -12.15), Vector3(3.6, 1.10, 0.35), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(4.0, F2_Y + 0.55, -12.15), Vector3(22.4, 1.10, 0.35), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	# South rim (z = +12.0): stair arrives at x = +10.0 (w=3.6 -> +8.2..+11.8)
	add_box(Vector3(14.0, F2_Y + 0.55, 12.15), Vector3(3.6, 1.10, 0.35), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-4.0, F2_Y + 0.55, 12.15), Vector3(22.4, 1.10, 0.35), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	# West rim (x = -16.0): stair arrives at z = +7.0 (w=3.4 -> +5.3..+8.7)
	add_box(Vector3(-16.15, F2_Y + 0.55, -3.5), Vector3(0.35, 1.10, 16.4), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-16.15, F2_Y + 0.55, 10.4), Vector3(0.35, 1.10, 2.8), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	# East rim (x = +16.0): stair arrives at z = -7.0 (w=3.4 -> -8.7..-5.3)
	add_box(Vector3(16.15, F2_Y + 0.55, 3.5), Vector3(0.35, 1.10, 16.4), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(16.15, F2_Y + 0.55, -10.4), Vector3(0.35, 1.10, 2.8), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)

	# Safety curbs beside the 2 outer perimeter stairwells
	add_box(Vector3(-30.9, F2_Y + 0.55, -4.0), Vector3(0.30, 1.10, 12.2), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-33.5, F2_Y + 0.55, 2.1), Vector3(5.2, 1.10, 0.30), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(30.9, F2_Y + 0.55, 4.0), Vector3(0.30, 1.10, 12.2), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(33.5, F2_Y + 0.55, -2.1), Vector3(5.2, 1.10, 0.30), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)

	# === 6 BROAD TILED STAIRCASES CONNECTING FLOOR 1 (y=0.0) <-> FLOOR 2 (y=4.5) ===
	# 1-4: Four Grand Atrium Staircases rising from the flooded basin up onto all 4 sides of Floor 2!
	add_staircase(Vector3(-10.0, 0.0, -2.0), Vector3(-10.0, F2_Y, -12.0), 3.6, "pool_tile_white", 16, true, "pool_tile_teal")
	add_staircase(Vector3(10.0, 0.0, 2.0), Vector3(10.0, F2_Y, 12.0), 3.6, "pool_tile_white", 16, true, "pool_tile_teal")
	add_staircase(Vector3(-6.0, 0.0, 7.0), Vector3(-16.0, F2_Y, 7.0), 3.4, "pool_tile_white", 16, true, "pool_tile_teal")
	add_staircase(Vector3(6.0, 0.0, -7.0), Vector3(16.0, F2_Y, -7.0), 3.4, "pool_tile_white", 16, true, "pool_tile_teal")
	# 5-6: Two Outer Flank Stairwells connecting Floor 1 <-> Floor 2 away from the open Atrium!
	add_staircase(Vector3(-33.5, 0.0, 0.0), Vector3(-33.5, F2_Y, -10.0), 4.2, "pool_tile_teal", 16, true, "pool_tile_white")
	add_staircase(Vector3(33.5, 0.0, 0.0), Vector3(33.5, F2_Y, 10.0), 4.2, "pool_tile_teal", 16, true, "pool_tile_white")

	# Floor 2 Liminal Soviet Bathhouse Architecture, Archways & Tactical Cover!
	_build_pool_arch_wall(Vector3(-24.0, F2_Y, -11.0), Vector3(-24.0, F2_Y, 11.0), 4.1, 4.6, 3.2, "pool_tile_white")
	_build_pool_arch_wall(Vector3(24.0, F2_Y, -11.0), Vector3(24.0, F2_Y, 11.0), 4.1, 4.6, 3.2, "pool_tile_teal")
	# Soviet Locker Room Cubicle Islands & Tiled Bench Dividers on Floor 2
	for x_side: float in [-20.0, 20.0]:
		add_box(Vector3(x_side, F2_Y + 0.85, -4.5), Vector3(2.8, 1.70, 0.65), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(x_side, F2_Y + 0.85, 4.5), Vector3(2.8, 1.70, 0.65), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	for x_s2: float in [-28.0, 28.0]:
		add_box(Vector3(x_s2, F2_Y + 0.72, -26.0), Vector3(0.65, 1.44, 4.2), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(x_s2, F2_Y + 0.72, 26.0), Vector3(0.65, 1.44, 4.2), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	# Soviet Lifeguard Stands / Tiled Viewing Pedestals on Floor 2 North & South Promenades
	add_box(Vector3(0.0, F2_Y + 0.75, -15.2), Vector3(3.2, 1.50, 1.4), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(0.0, F2_Y + 0.75, 15.2), Vector3(3.2, 1.50, 1.4), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	# Benches along outer walls
	add_bench(Vector3(-18.0, F2_Y, -30.5), 0.0)
	add_bench(Vector3(18.0, F2_Y, -30.5), 0.0)
	add_bench(Vector3(-18.0, F2_Y, 30.5), 180.0)
	add_bench(Vector3(18.0, F2_Y, 30.5), 180.0)


func _build_floor_3_geometry() -> void:
	# Exact non-overlapping Floor 3 slabs (top surface at y = F3_Y = 9.0, thickness 0.4)
	var fy := F3_Y - 0.2
	# North & South Spectator Balconies (z: -32..-20 and +20..+32)
	add_box(Vector3(0.0, fy, -26.0), Vector3(76.0, 0.4, 12.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(0.0, fy, 26.0), Vector3(76.0, 0.4, 12.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)

	# West & East Upper Galleries (x: -38..-28 and +28..+38, z: -20..+20)
	add_box(Vector3(-33.0, fy, 0.0), Vector3(10.0, 0.4, 40.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)
	add_box(Vector3(33.0, fy, 0.0), Vector3(10.0, 0.4, 40.0), "pool_deck_wet", Vector3(0.22, 0.22, 0.22), true)

	# 4 Upper Stair Landing Tabs connecting the 4 F2->F3 stairs cleanly into the corner balconies
	add_box(Vector3(-25.0, fy, -17.5), Vector3(6.0, 0.4, 5.0), "pool_tile_white", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(25.0, fy, -17.5), Vector3(6.0, 0.4, 5.0), "pool_tile_white", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(-25.0, fy, 17.5), Vector3(6.0, 0.4, 5.0), "pool_tile_white", Vector3(0.3, 0.3, 0.3), true)
	add_box(Vector3(25.0, fy, 17.5), Vector3(6.0, 0.4, 5.0), "pool_tile_white", Vector3(0.3, 0.3, 0.3), true)

	# Iconic Cross-Atrium Skybridges (spanning right across the 3-story flooded Olympic pool!)
	add_box(Vector3(0.0, fy, 0.0), Vector3(5.2, 0.4, 40.0), "pool_tile_white", Vector3(0.28, 0.28, 0.28), true)
	add_box(Vector3(-15.3, fy, 0.0), Vector3(25.4, 0.4, 4.8), "pool_tile_white", Vector3(0.28, 0.28, 0.28), true)
	add_box(Vector3(15.3, fy, 0.0), Vector3(25.4, 0.4, 4.8), "pool_tile_white", Vector3(0.28, 0.28, 0.28), true)

	# === 4 WIDE STAIRCASES CONNECTING FLOOR 2 (y=4.5) <-> FLOOR 3 (y=9.0) ===
	add_staircase(Vector3(-12.0, F2_Y, -17.5), Vector3(-22.0, F3_Y, -17.5), 3.6, "pool_tile_white", 16, true, "pool_tile_teal")
	add_staircase(Vector3(12.0, F2_Y, -17.5), Vector3(22.0, F3_Y, -17.5), 3.6, "pool_tile_white", 16, true, "pool_tile_teal")
	add_staircase(Vector3(-12.0, F2_Y, 17.5), Vector3(-22.0, F3_Y, 17.5), 3.6, "pool_tile_white", 16, true, "pool_tile_teal")
	add_staircase(Vector3(12.0, F2_Y, 17.5), Vector3(22.0, F3_Y, 17.5), 3.6, "pool_tile_white", 16, true, "pool_tile_teal")

	# Floor 3 Protective Balustrades & Low Parapet Cover (preserving clean openings at bridges & stairs!)
	# North & South Balcony Inner Rails (z = ±20.0, gaps at x = -2.6..+2.6 for N-S bridge and x = ±28..±22 for tabs)
	add_box(Vector3(-12.5, F3_Y + 0.55, -20.15), Vector3(18.5, 1.10, 0.32), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(12.5, F3_Y + 0.55, -20.15), Vector3(18.5, 1.10, 0.32), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-12.5, F3_Y + 0.55, 20.15), Vector3(18.5, 1.10, 0.32), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(12.5, F3_Y + 0.55, 20.15), Vector3(18.5, 1.10, 0.32), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	# West & East Gallery Inner Rails (x = ±28.0, gaps at z = -2.4..+2.4 for E-W bridge and z = ±20..±15 for tabs)
	add_box(Vector3(-28.15, F3_Y + 0.55, -8.8), Vector3(0.32, 1.10, 12.2), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(-28.15, F3_Y + 0.55, 8.8), Vector3(0.32, 1.10, 12.2), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(28.15, F3_Y + 0.55, -8.8), Vector3(0.32, 1.10, 12.2), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	add_box(Vector3(28.15, F3_Y + 0.55, 8.8), Vector3(0.32, 1.10, 12.2), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)

	# Skybridge Low Cover Parapets + Central Cross-Hub Tiled Pillar Cover
	add_box(Vector3(0.0, F3_Y + 0.90, 0.0), Vector3(1.9, 1.80, 1.9), "pool_tile_teal", Vector3(0.4, 0.4, 0.4), true)
	for bz: float in [-10.0, 10.0]:
		add_box(Vector3(-2.45, F3_Y + 0.52, bz), Vector3(0.28, 1.04, 7.5), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(2.45, F3_Y + 0.52, bz), Vector3(0.28, 1.04, 7.5), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
	for bx: float in [-14.0, 14.0]:
		add_box(Vector3(bx, F3_Y + 0.52, -2.25), Vector3(9.0, 1.04, 0.28), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(bx, F3_Y + 0.52, 2.25), Vector3(9.0, 1.04, 0.28), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)

	# Stepped Soviet Concrete Spectator Bleachers & Tiled Partitions on Floor 3
	for sx: float in [-18.0, 18.0]:
		add_box(Vector3(sx, F3_Y + 0.40, -29.8), Vector3(14.0, 0.80, 3.2), "pool_tile_white", Vector3(0.35, 0.35, 0.35), true)
		add_box(Vector3(sx, F3_Y + 0.95, -30.8), Vector3(14.0, 0.70, 1.6), "pool_tile_teal", Vector3(0.35, 0.35, 0.35), true)
		add_box(Vector3(sx, F3_Y + 0.40, 29.8), Vector3(14.0, 0.80, 3.2), "pool_tile_white", Vector3(0.35, 0.35, 0.35), true)
		add_box(Vector3(sx, F3_Y + 0.95, 30.8), Vector3(14.0, 0.70, 1.6), "pool_tile_teal", Vector3(0.35, 0.35, 0.35), true)
	# Tiled cover partitions along Floor 3 West & East Galleries
	for gz: float in [-11.0, 11.0]:
		add_box(Vector3(-33.0, F3_Y + 0.80, gz), Vector3(3.2, 1.60, 0.65), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)
		add_box(Vector3(33.0, F3_Y + 0.80, gz), Vector3(3.2, 1.60, 0.65), "pool_tile_white", Vector3(0.4, 0.4, 0.4), true)


func _build_pool_arch_wall(start: Vector3, end: Vector3, height: float, arch_w: float, arch_h: float, mat_name: String) -> void:
	# Wide liminal tiled pass-through archway (no wooden door trim — pure glossy ceramic tiles!)
	var delta_v := end - start
	var length := Vector2(delta_v.x, delta_v.z).length()
	if length < 0.3:
		return
	var dir := Vector3(delta_v.x, 0.0, delta_v.z).normalized()
	var yaw := atan2(dir.x, dir.z)
	var mat := TextureFactory.get_material(mat_name, Vector3(0.32, 0.32, 0.32))
	var thick := 0.55

	var side_len := maxf(0.25, (length - arch_w) * 0.5)
	var lintel_h := maxf(0.2, height - arch_h)

	var parent := Node3D.new()
	parent.position = start
	parent.rotation.y = yaw
	_geo_root.add_child(parent)

	_add_local_box(parent, Vector3(0.0, height * 0.5, side_len * 0.5), Vector3(thick, height, side_len), mat, true)
	_add_local_box(parent, Vector3(0.0, height * 0.5, length - side_len * 0.5), Vector3(thick, height, side_len), mat, true)
	_add_local_box(parent, Vector3(0.0, arch_h + lintel_h * 0.5, length * 0.5), Vector3(thick, lintel_h, arch_w + 0.06), mat, true)


func _build_lighting() -> void:
	_pool_lights.clear()
	var idx := 0

	# Floor 1 (y = 3.6): Eerie turquoise underwater-bounce lighting under the overhangs
	for lx: float in [-28.0, -10.0, 10.0, 28.0]:
		for lz: float in [-22.0, 0.0, 22.0]:
			var l1 := add_omni_lamp(Vector3(lx, 3.5, lz), Color(0.54, 0.90, 0.94), 1.85, 22.0, Vector3(1.6, 0.10, 0.55))
			_pool_lights.append({"lamp": l1, "phase": float(idx) * 0.9, "base_energy": 1.85})
			idx += 1

	# Floor 2 (y = 8.1): Crisp pale-white institutional fluorescent pool deck lights
	for lx2: float in [-28.0, 0.0, 28.0]:
		for lz2: float in [-24.0, 24.0]:
			add_omni_lamp(Vector3(lx2, 8.1, lz2), Color(0.84, 0.96, 0.96), 2.1, 24.0, Vector3(2.0, 0.10, 0.45))

	# Floor 3 / Ceiling Skylight Wash (y = 14.5): Soft overcast-cyan skylight glow bathing all 3 stories!
	for sx: float in [-24.0, 0.0, 24.0]:
		for sz: float in [-20.0, 0.0, 20.0]:
			add_omni_lamp(Vector3(sx, CEIL_Y - 1.0, sz), Color(0.76, 0.94, 0.96), 2.4, 30.0, Vector3.ZERO)


func _define_spawns_and_nav() -> void:
	# TDM: Cops deploy on North Decks (split across F2 & F3); Gopniks deploy on South Decks (split across F2 & F3)
	cop_spawns = [
		make_spawn(Vector3(-18.0, F2_Y + 0.2, -26.0), Vector3(0.0, F2_Y + 0.2, 0.0)),
		make_spawn(Vector3(18.0, F2_Y + 0.2, -26.0), Vector3(0.0, F2_Y + 0.2, 0.0)),
		make_spawn(Vector3(-12.0, F3_Y + 0.2, -25.0), Vector3(0.0, F3_Y + 0.2, 0.0)),
		make_spawn(Vector3(12.0, F3_Y + 0.2, -25.0), Vector3(0.0, F3_Y + 0.2, 0.0)),
	]
	gopnik_spawns = [
		make_spawn(Vector3(-18.0, F2_Y + 0.2, 26.0), Vector3(0.0, F2_Y + 0.2, 0.0)),
		make_spawn(Vector3(18.0, F2_Y + 0.2, 26.0), Vector3(0.0, F2_Y + 0.2, 0.0)),
		make_spawn(Vector3(-12.0, F3_Y + 0.2, 25.0), Vector3(0.0, F3_Y + 0.2, 0.0)),
		make_spawn(Vector3(12.0, F3_Y + 0.2, 25.0), Vector3(0.0, F3_Y + 0.2, 0.0)),
	]

	# FFA Spawns distributed evenly across ALL 3 FLOORS!
	ffa_spawns = [
		# Floor 1 (Flooded Basin & Galleries)
		make_spawn(Vector3(-32.0, 0.2, -26.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(32.0, 0.2, 26.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(32.0, 0.2, -24.0), Vector3(0.0, 0.2, 0.0)),
		make_spawn(Vector3(-32.0, 0.2, 24.0), Vector3(0.0, 0.2, 0.0)),
		# Floor 2 (Main Pool Deck)
		make_spawn(Vector3(-20.0, F2_Y + 0.2, -24.0), Vector3(0.0, F2_Y + 0.2, 0.0)),
		make_spawn(Vector3(20.0, F2_Y + 0.2, 24.0), Vector3(0.0, F2_Y + 0.2, 0.0)),
		make_spawn(Vector3(-20.0, F2_Y + 0.2, 0.0), Vector3(0.0, F2_Y + 0.2, 0.0)),
		make_spawn(Vector3(20.0, F2_Y + 0.2, 0.0), Vector3(0.0, F2_Y + 0.2, 0.0)),
		# Floor 3 (Upper Balconies & Galleries)
		make_spawn(Vector3(0.0, F3_Y + 0.2, -25.0), Vector3(0.0, F3_Y + 0.2, 0.0)),
		make_spawn(Vector3(0.0, F3_Y + 0.2, 25.0), Vector3(0.0, F3_Y + 0.2, 0.0)),
		make_spawn(Vector3(-33.0, F3_Y + 0.2, 0.0), Vector3(0.0, F3_Y + 0.2, 0.0)),
		make_spawn(Vector3(33.0, F3_Y + 0.2, 0.0), Vector3(0.0, F3_Y + 0.2, 0.0)),
	]

	# 15 Weapon Pickups across all 3 floors (rewards vertical map control!)
	weapon_spawn_points = [
		# Floor 1 (Flooded Pool & Under-Decks)
		Vector3(0.0, 0.2, -5.0),
		Vector3(0.0, 0.2, 5.0),
		Vector3(-28.0, 0.2, 0.0),
		Vector3(28.0, 0.2, 0.0),
		Vector3(0.0, 0.2, -26.0),
		# Floor 2 (Main Pool Deck)
		Vector3(0.0, F2_Y + 0.2, -18.5),
		Vector3(0.0, F2_Y + 0.2, 18.5),
		Vector3(-20.0, F2_Y + 0.2, -8.0),
		Vector3(20.0, F2_Y + 0.2, 8.0),
		Vector3(-28.0, F2_Y + 0.2, 16.0),
		Vector3(28.0, F2_Y + 0.2, -16.0),
		# Floor 3 (Skybridge Hub & Spectator Balconies)
		Vector3(0.0, F3_Y + 0.2, -4.0),
		Vector3(0.0, F3_Y + 0.2, 4.0),
		Vector3(-33.0, F3_Y + 0.2, -17.5),
		Vector3(33.0, F3_Y + 0.2, 17.5),
	]

	# 10 Consumable Pickups (Vodka & Cigarettes across all 3 levels)
	consumable_spawn_points = [
		Vector3(-18.0, 0.2, -19.0),
		Vector3(18.0, 0.2, 19.0),
		Vector3(0.0, 0.2, 26.0),
		Vector3(-28.0, F2_Y + 0.2, -17.5),
		Vector3(28.0, F2_Y + 0.2, 17.5),
		Vector3(-20.0, F2_Y + 0.2, 0.0),
		Vector3(20.0, F2_Y + 0.2, 0.0),
		Vector3(-14.0, F3_Y + 0.2, 0.0),
		Vector3(14.0, F3_Y + 0.2, 0.0),
		Vector3(0.0, F3_Y + 0.2, -24.5),
	]

	# =========================================================================
	# MULTI-FLOOR 3D ASTAR WAYPOINT GRAPH (Floor 1, Floor 2, Floor 3 + ALL 10 STAIRS!)
	# =========================================================================

	# --- FLOOR 1 (y = 0.2) ---
	var f1_nw := add_waypoint(Vector3(-28.0, 0.2, -22.0))
	var f1_n := add_waypoint(Vector3(0.0, 0.2, -26.0))
	var f1_ne := add_waypoint(Vector3(28.0, 0.2, -22.0))
	var f1_w_out := add_waypoint(Vector3(-33.5, 0.2, 2.0))     # Bottom of Far-West F1->F2 stair
	var f1_w := add_waypoint(Vector3(-27.0, 0.2, 0.0))
	var f1_c_nw := add_waypoint(Vector3(-10.0, 0.2, 0.0))      # Bottom of Atrium NW stair
	var f1_c_ws := add_waypoint(Vector3(-4.5, 0.2, 7.0))       # Bottom of Atrium WS stair
	var f1_c_en := add_waypoint(Vector3(4.5, 0.2, -7.0))       # Bottom of Atrium EN stair
	var f1_c_se := add_waypoint(Vector3(10.0, 0.2, 0.0))       # Bottom of Atrium SE stair
	var f1_e := add_waypoint(Vector3(27.0, 0.2, 0.0))
	var f1_e_out := add_waypoint(Vector3(33.5, 0.2, -2.0))     # Bottom of Far-East F1->F2 stair
	var f1_sw := add_waypoint(Vector3(-28.0, 0.2, 22.0))
	var f1_s := add_waypoint(Vector3(0.0, 0.2, 26.0))
	var f1_se := add_waypoint(Vector3(28.0, 0.2, 22.0))

	connect_waypoints(f1_nw, f1_n)
	connect_waypoints(f1_n, f1_ne)
	connect_waypoints(f1_sw, f1_s)
	connect_waypoints(f1_s, f1_se)
	connect_waypoints(f1_nw, f1_w)
	connect_waypoints(f1_w, f1_sw)
	connect_waypoints(f1_w, f1_w_out)
	connect_waypoints(f1_w_out, f1_sw)
	connect_waypoints(f1_ne, f1_e)
	connect_waypoints(f1_e, f1_se)
	connect_waypoints(f1_e, f1_e_out)
	connect_waypoints(f1_e_out, f1_ne)
	# Central flooded basin ring
	connect_waypoints(f1_w, f1_c_nw)
	connect_waypoints(f1_e, f1_c_se)
	connect_waypoints(f1_c_nw, f1_c_en)
	connect_waypoints(f1_c_nw, f1_c_ws)
	connect_waypoints(f1_c_en, f1_c_se)
	connect_waypoints(f1_c_ws, f1_c_se)
	connect_waypoints(f1_n, f1_c_en)
	connect_waypoints(f1_s, f1_c_ws)

	# --- FLOOR 2 (y = 4.7) ---
	var f2y := F2_Y + 0.2
	var f2_nw := add_waypoint(Vector3(-33.5, f2y, -12.0))      # Top of Far-West F1->F2 stair
	var f2_n_w := add_waypoint(Vector3(-10.0, f2y, -14.0))     # Top of Atrium NW stair
	var f2_n_c := add_waypoint(Vector3(0.0, f2y, -19.5))
	var f2_n_e := add_waypoint(Vector3(10.0, f2y, -14.0))
	var f2_ne := add_waypoint(Vector3(33.5, f2y, -14.0))
	var f2_w_n := add_waypoint(Vector3(-20.0, f2y, -8.5))
	var f2_w_s := add_waypoint(Vector3(-18.0, f2y, 7.0))       # Top of Atrium WS stair
	var f2_e_n := add_waypoint(Vector3(18.0, f2y, -7.0))       # Top of Atrium EN stair
	var f2_e_s := add_waypoint(Vector3(20.0, f2y, 8.5))
	var f2_sw := add_waypoint(Vector3(-33.5, f2y, 14.0))
	var f2_s_w := add_waypoint(Vector3(-10.0, f2y, 14.0))
	var f2_s_c := add_waypoint(Vector3(0.0, f2y, 19.5))
	var f2_s_e := add_waypoint(Vector3(10.0, f2y, 14.0))       # Top of Atrium SE stair
	var f2_se := add_waypoint(Vector3(33.5, f2y, 12.0))        # Top of Far-East F1->F2 stair

	# Floor 2 horizontal ring
	connect_waypoints(f2_nw, f2_n_w)
	connect_waypoints(f2_n_w, f2_n_c)
	connect_waypoints(f2_n_c, f2_n_e)
	connect_waypoints(f2_n_e, f2_ne)
	connect_waypoints(f2_nw, f2_w_n)
	connect_waypoints(f2_n_w, f2_w_n)
	connect_waypoints(f2_w_n, f2_w_s)
	connect_waypoints(f2_w_s, f2_sw)
	connect_waypoints(f2_w_s, f2_s_w)
	connect_waypoints(f2_ne, f2_e_n)
	connect_waypoints(f2_n_e, f2_e_n)
	connect_waypoints(f2_e_n, f2_e_s)
	connect_waypoints(f2_e_s, f2_se)
	connect_waypoints(f2_e_s, f2_s_e)
	connect_waypoints(f2_sw, f2_s_w)
	connect_waypoints(f2_s_w, f2_s_c)
	connect_waypoints(f2_s_c, f2_s_e)
	connect_waypoints(f2_s_e, f2_se)

	# Connect ALL 6 Floor 1 <-> Floor 2 Staircases (with clean mid-stair waypoints!)
	var st12_nw := add_waypoint(Vector3(-10.0, F2_Y * 0.5 + 0.2, -7.0))
	connect_waypoints(f1_c_nw, st12_nw)
	connect_waypoints(st12_nw, f2_n_w)

	var st12_se := add_waypoint(Vector3(10.0, F2_Y * 0.5 + 0.2, 7.0))
	connect_waypoints(f1_c_se, st12_se)
	connect_waypoints(st12_se, f2_s_e)

	var st12_ws := add_waypoint(Vector3(-11.0, F2_Y * 0.5 + 0.2, 7.0))
	connect_waypoints(f1_c_ws, st12_ws)
	connect_waypoints(st12_ws, f2_w_s)

	var st12_en := add_waypoint(Vector3(11.0, F2_Y * 0.5 + 0.2, -7.0))
	connect_waypoints(f1_c_en, st12_en)
	connect_waypoints(st12_en, f2_e_n)

	var st12_fw := add_waypoint(Vector3(-33.5, F2_Y * 0.5 + 0.2, -5.0))
	connect_waypoints(f1_w_out, st12_fw)
	connect_waypoints(st12_fw, f2_nw)

	var st12_fe := add_waypoint(Vector3(33.5, F2_Y * 0.5 + 0.2, 5.0))
	connect_waypoints(f1_e_out, st12_fe)
	connect_waypoints(st12_fe, f2_se)

	# --- FLOOR 3 (y = 9.2) ---
	var f3y := F3_Y + 0.2
	var f3_nw := add_waypoint(Vector3(-25.0, f3y, -17.5))      # Top of NW F2->F3 stair
	var f3_nw_n := add_waypoint(Vector3(-25.0, f3y, -23.5))
	var f3_nw_w := add_waypoint(Vector3(-33.0, f3y, -17.5))
	var f3_nw_c := add_waypoint(Vector3(-33.0, f3y, -23.5))
	var f3_n := add_waypoint(Vector3(0.0, f3y, -23.5))
	var f3_ne_n := add_waypoint(Vector3(25.0, f3y, -23.5))
	var f3_ne_e := add_waypoint(Vector3(33.0, f3y, -17.5))
	var f3_ne_c := add_waypoint(Vector3(33.0, f3y, -23.5))
	var f3_ne := add_waypoint(Vector3(25.0, f3y, -17.5))       # Top of NE F2->F3 stair
	var f3_w := add_waypoint(Vector3(-33.0, f3y, 0.0))
	var f3_bw := add_waypoint(Vector3(-14.0, f3y, 0.0))        # West skybridge
	var f3_bn := add_waypoint(Vector3(0.0, f3y, -10.0))        # North skybridge
	var f3_hub_n := add_waypoint(Vector3(0.0, f3y, -3.0))
	var f3_hub_s := add_waypoint(Vector3(0.0, f3y, 3.0))
	var f3_hub_w := add_waypoint(Vector3(-3.0, f3y, 0.0))
	var f3_hub_e := add_waypoint(Vector3(3.0, f3y, 0.0))
	var f3_bs := add_waypoint(Vector3(0.0, f3y, 10.0))         # South skybridge
	var f3_be := add_waypoint(Vector3(14.0, f3y, 0.0))         # East skybridge
	var f3_e := add_waypoint(Vector3(33.0, f3y, 0.0))
	var f3_sw := add_waypoint(Vector3(-25.0, f3y, 17.5))       # Top of SW F2->F3 stair
	var f3_sw_s := add_waypoint(Vector3(-25.0, f3y, 23.5))
	var f3_sw_w := add_waypoint(Vector3(-33.0, f3y, 17.5))
	var f3_sw_c := add_waypoint(Vector3(-33.0, f3y, 23.5))
	var f3_s := add_waypoint(Vector3(0.0, f3y, 23.5))
	var f3_se_s := add_waypoint(Vector3(25.0, f3y, 23.5))
	var f3_se_e := add_waypoint(Vector3(33.0, f3y, 17.5))
	var f3_se_c := add_waypoint(Vector3(33.0, f3y, 23.5))
	var f3_se := add_waypoint(Vector3(25.0, f3y, 17.5))        # Top of SE F2->F3 stair

	# Floor 3 Perimeter Ring + Cross Skybridges (routed cleanly around corner columns!)
	connect_waypoints(f3_nw, f3_nw_n)
	connect_waypoints(f3_nw, f3_nw_w)
	connect_waypoints(f3_nw_n, f3_nw_c)
	connect_waypoints(f3_nw_w, f3_nw_c)
	connect_waypoints(f3_nw_n, f3_n)
	connect_waypoints(f3_n, f3_ne_n)
	connect_waypoints(f3_ne, f3_ne_n)
	connect_waypoints(f3_ne, f3_ne_e)
	connect_waypoints(f3_ne_n, f3_ne_c)
	connect_waypoints(f3_ne_e, f3_ne_c)
	connect_waypoints(f3_nw_w, f3_w)
	connect_waypoints(f3_w, f3_sw_w)
	connect_waypoints(f3_sw, f3_sw_w)
	connect_waypoints(f3_sw, f3_sw_s)
	connect_waypoints(f3_sw_w, f3_sw_c)
	connect_waypoints(f3_sw_s, f3_sw_c)
	connect_waypoints(f3_sw_s, f3_s)
	connect_waypoints(f3_s, f3_se_s)
	connect_waypoints(f3_se, f3_se_s)
	connect_waypoints(f3_se, f3_se_e)
	connect_waypoints(f3_se_s, f3_se_c)
	connect_waypoints(f3_se_e, f3_se_c)
	connect_waypoints(f3_ne_e, f3_e)
	connect_waypoints(f3_e, f3_se_e)
	# Cross Skybridge connections (around central pillar)
	connect_waypoints(f3_n, f3_bn)
	connect_waypoints(f3_bn, f3_hub_n)
	connect_waypoints(f3_s, f3_bs)
	connect_waypoints(f3_bs, f3_hub_s)
	connect_waypoints(f3_w, f3_bw)
	connect_waypoints(f3_bw, f3_hub_w)
	connect_waypoints(f3_e, f3_be)
	connect_waypoints(f3_be, f3_hub_e)
	connect_waypoints(f3_hub_n, f3_hub_w)
	connect_waypoints(f3_hub_n, f3_hub_e)
	connect_waypoints(f3_hub_s, f3_hub_w)
	connect_waypoints(f3_hub_s, f3_hub_e)

	# Connect ALL 4 Floor 2 <-> Floor 3 Staircases (with clean mid-stair waypoints!)
	var st23_y := (F2_Y + F3_Y) * 0.5 + 0.2
	var st23_nw_b := add_waypoint(Vector3(-10.5, f2y, -17.5))
	var st23_nw_m := add_waypoint(Vector3(-17.0, st23_y, -17.5))
	connect_waypoints(f2_n_w, st23_nw_b)
	connect_waypoints(f2_n_c, st23_nw_b)
	connect_waypoints(st23_nw_b, st23_nw_m)
	connect_waypoints(st23_nw_m, f3_nw)

	var st23_ne_b := add_waypoint(Vector3(10.5, f2y, -17.5))
	var st23_ne_m := add_waypoint(Vector3(17.0, st23_y, -17.5))
	connect_waypoints(f2_n_e, st23_ne_b)
	connect_waypoints(f2_n_c, st23_ne_b)
	connect_waypoints(st23_ne_b, st23_ne_m)
	connect_waypoints(st23_ne_m, f3_ne)

	var st23_sw_b := add_waypoint(Vector3(-10.5, f2y, 17.5))
	var st23_sw_m := add_waypoint(Vector3(-17.0, st23_y, 17.5))
	connect_waypoints(f2_s_w, st23_sw_b)
	connect_waypoints(f2_s_c, st23_sw_b)
	connect_waypoints(st23_sw_b, st23_sw_m)
	connect_waypoints(st23_sw_m, f3_sw)

	var st23_se_b := add_waypoint(Vector3(10.5, f2y, 17.5))
	var st23_se_m := add_waypoint(Vector3(17.0, st23_y, 17.5))
	connect_waypoints(f2_s_e, st23_se_b)
	connect_waypoints(f2_s_c, st23_se_b)
	connect_waypoints(st23_se_b, st23_se_m)
	connect_waypoints(st23_se_m, f3_se)
