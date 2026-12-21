extends SceneTree
## Verifica os recursos gerados. Execute com --headless --script.

func _initialize() -> void:
	var errors := 0
	var directions := [
		TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
		TileSet.CELL_NEIGHBOR_RIGHT_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
		TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
		TileSet.CELL_NEIGHBOR_LEFT_SIDE, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER
	]
	for region in ["ardor", "ludegreens", "piratobas", "tarabajira"]:
		var folder: String = "res://assets/tilesets/" + region + "/"
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder + "manifest.json"))
		var tiles: TileSet = load(folder + "terrenos.tres")
		if tiles == null:
			errors += 1
			continue
		for terrain_id in range(5):
			var source: TileSetAtlasSource = tiles.get_source(terrain_id)
			for j in range(manifest.masks.size()):
				var coords := Vector2i(0, j) if terrain_id == 2 else Vector2i(j % 8, j / 8)
				if not source.has_tile(coords):
					errors += 1
					continue
				var data := source.get_tile_data(coords, 0)
				if data.terrain_set != 0 or data.terrain != terrain_id:
					errors += 1
				for bit in range(8):
					var expected := terrain_id if int(manifest.masks[j]) & (1 << bit) else -1
					if data.get_terrain_peering_bit(directions[bit]) != expected:
						errors += 1
				if terrain_id == 2 and source.get_tile_animation_frames_count(coords) != 4:
					errors += 1
	print("Verificação dos terrenos: ", errors, " falhas")
	quit(0 if errors == 0 else 1)
