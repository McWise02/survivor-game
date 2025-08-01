extends Node

class_name IslandMapGenerator

# Constants for terrain types
const WATER = 0
const BEACH = 1
const DIRT = 2
const GRASS = 3

# Adjustable map size
@export var island_width: int = 50
@export var island_height: int = 50

# Controls how "round" or "square" the island is
@export var island_radius_factor: float = 0.5

# Controls how much randomness there is
@export var noise_strength: float = 0.3

# Minimum block size for patches
@export var block_width: int = 2
@export var block_height: int = 2

# The generated grid (2D array)
var island_grid: Array = []

func _ready():
	generate_island()
	print_island_grid()  # For testing

func generate_island():
	island_grid.clear()

	# Initialize empty grid
	for y in range(island_height):
		var row = []
		for x in range(island_width):
			row.append(WATER)
		island_grid.append(row)

	# Center of the island
	var center_x = island_width / 2.0
	var center_y = island_height / 2.0
	var max_distance = min(center_x, center_y) * island_radius_factor

	# Loop through grid positions in blocks
	var y = 0
	while y < island_height:
		var x = 0
		while x < island_width:
			# Determine the base tile for this block
			var dx = (x + block_width / 2.0) - center_x
			var dy = (y + block_height / 2.0) - center_y
			var distance = sqrt(dx * dx + dy * dy)

			var tile = WATER
			var noise_offset = randf_range(-noise_strength, noise_strength) * max_distance
			var adjusted_distance = distance + noise_offset

			if adjusted_distance < max_distance * 0.6:
				tile = GRASS
			elif adjusted_distance < max_distance * 0.8:
				tile = DIRT
			elif adjusted_distance < max_distance:
				tile = BEACH
			else:
				tile = WATER

			# Fill block area with the same tile
			for by in range(y, min(y + block_height, island_height)):
				for bx in range(x, min(x + block_width, island_width)):
					island_grid[by][bx] = tile

			x += block_width  # Skip to next block horizontally
		y += block_height  # Skip to next block vertically

func print_island_grid():
	# Debug print: show grid as text
	for row in island_grid:
		var row_str = ""
		for tile in row:
			row_str += str(tile) + " "
		print(row_str)
