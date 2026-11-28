class_name Graphics
extends RefCounted
## Applique les réglages graphiques du joueur (Paramètres › Graphismes) à la fenêtre, au soleil et au brouillard.


static func apply(vp: Viewport, sky: SkyLight = null) -> void:
	var cfg := DataRegistry.get_table("graphics")
	var scale := clampf(float(Settings.get_value("render_scale")), 0.4, 1.0) * res_factor()
	vp.scaling_3d_scale = clampf(scale, 0.25, 1.0)
	match str(Settings.get_value("aa")):
		"fxaa":
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		"msaa2":
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	Engine.max_fps = int(Settings.get_value("fps_cap"))
	if sky == null:
		return
	var sh := str(Settings.get_value("shadows"))
	sky.sun.shadow_enabled = sh != "off"
	if sh != "off":
		RenderingServer.directional_shadow_atlas_set_size(int(cfg.get("shadow_sizes", {}).get(sh, 2048)), true)
		sky.sun.directional_shadow_max_distance = float(cfg.get("shadow_distance", {}).get(sh, 100))
	sky.env.fog_enabled = bool(Settings.get_value("fog"))


static func view_distance() -> float:
	return float(Settings.get_value("view_distance"))


## Taille de l'écran de l'appareil (grand côté, petit côté) ; 1600 × 720 si inconnue (tests sans écran).
static func native() -> Vector2i:
	var s := DisplayServer.screen_get_size()
	if mini(s.x, s.y) <= 0:
		return Vector2i(1600, 720)
	return Vector2i(maxi(s.x, s.y), mini(s.x, s.y))


## Résolutions proposées : celles que l'écran atteint (du petit téléphone à la grande tablette), puis l'écran
## lui-même en dernier (le maximum). [[grand côté, petit côté, nom], …]
static func resolutions(screen: Vector2i = Vector2i.ZERO) -> Array:
	var n := native() if screen == Vector2i.ZERO else screen
	var out := []
	for r: Array in DataRegistry.get_table("graphics").get("resolutions", []):
		if int(r[1]) < n.y and int(r[0]) <= n.x:
			out.append([int(r[0]), int(r[1]), str(r[2])])
	out.append([n.x, n.y, "Écran de l'appareil"])
	return out


## Part de la résolution de l'écran choisie (1 = écran natif).
static func res_factor() -> float:
	var h := int(Settings.get_value("resolution"))
	if h <= 0:
		return 1.0
	return clampf(float(h) / float(native().y), 0.1, 1.0)
