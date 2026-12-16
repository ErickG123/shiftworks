class_name LevelScoring
extends RefCounted

static func stars(level: Dictionary, state: Dictionary) -> int:
	if str(state.mode) != "RESULT":
		return 0
	var metrics: Dictionary = state.metrics
	if int(state.tick) < int(level.threeStarMaxTicks) and int(metrics.piecesUsed) <= int(level.threeStarMaxPieces) and int(metrics.rejectedCount) == 0:
		return 3
	if int(state.tick) < int(level.twoStarMaxTicks):
		return 2
	return 1
