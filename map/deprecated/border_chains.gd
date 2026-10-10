extends RefCounted
class_name BorderChains

# Traced boundary polylines for every ribbon layer, in map-pixel lattice coordinates.
# Built by MapTextureGenerator.build_border_chain_sets on a worker thread, consumed by the
# MapBorderRibbon nodes on the main thread. Layers are hierarchical, Paradox style: a crack
# only appears in the highest layer that changes across it, and chains flanked by a water
# province go to the sea_* sets so they can use the sea brushes.


# One layer's chains plus, parallel to them, the packed-RGB identity colors of the two
# provinces each chain separates. Flanks are sampled from the raw trace, so they stay valid
# after simplify/smooth and let the selection highlight reuse the exact same polylines.
class ChainSet:
	var chains: Array[PackedVector2Array] = []
	var flanks: Array[Vector2i] = []

	func append(chain: PackedVector2Array, flank: Vector2i) -> void:
		chains.append(chain)
		flanks.append(flank)


var country: ChainSet = ChainSet.new()
# Country-level chains flanked by water: coastlines and lake shores. Kept separate so the
# country ribbon can hide them, while selection outlines still trace the full perimeter.
var coast: ChainSet = ChainSet.new()
var territory: ChainSet = ChainSet.new()
var province: ChainSet = ChainSet.new()
var sea_territory: ChainSet = ChainSet.new()
var sea_province: ChainSet = ChainSet.new()


static func color_key(color: Color) -> int:
	return (roundi(color.r * 255.0) << 16) | (roundi(color.g * 255.0) << 8) | roundi(color.b * 255.0)


# Every chain outlining the given provinces (keys from color_key), across all layers.
# Exactly one flank must be selected, so borders between two selected provinces stay out —
# a multi-selection is outlined as one region.
func chains_flanking(selected_keys: Dictionary[int, bool]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for chain_set: ChainSet in [country, coast, territory, province, sea_territory, sea_province]:
		for i in range(chain_set.chains.size()):
			var flank: Vector2i = chain_set.flanks[i]
			if selected_keys.has(flank.x) != selected_keys.has(flank.y):
				out.append(chain_set.chains[i])
	return out
