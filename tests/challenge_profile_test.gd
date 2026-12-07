extends "res://tests/test_base.gd"

func run() -> void:
	var save = root.get_node("Save")
	var campaign_save := {"unlocked": 20, "cleared": range(1, 20), "win_streak": 70, "loss_streak": 2}
	save._restore(campaign_save)
	var base: Dictionary = Levels.get_level(20)
	check(save.campaign_level(20).moves == base.moves, "an existing campaign gets the standard opening budget")
	var rating: int = save.data.challenge_rating
	for repeat in 8:
		save.record_win(1, 3, 9000, 10, 12)
		save.record_exhaustion(1)
	save.record_loss()  # Quitting during play still contributes to story stress.
	check(save.data.challenge_rating == rating and save.frontier_losses(20) == 0, "replays and ordinary quits cannot train challenge or retry assistance")
	save.data.challenge_rating = 6
	var harder: Dictionary = save.campaign_level(20)
	check(harder.moves == base.moves - 3, "an efficient player starts a tighter board")
	for key in ["goals", "mask", "seed", "stars", "stuck"]:
		check(harder[key] == base[key], "pressure keeps the authored " + key)
	save.record_exhaustion(20)
	check(save.campaign_level(20).moves == base.moves + 3, "a real first failure immediately releases pressure")
	for i in 5:
		save.record_exhaustion(20)
	check(save.campaign_level(20).moves == base.moves + 12, "repeated failures add bounded recovery")
	var persisted := JSON.stringify(save.data)
	save._restore(JSON.parse_string(persisted))
	check(save.frontier_losses(20) == 4 and save.campaign_level(20).moves == base.moves + 12, "retry help survives a restart")
	rating = int(save.data.challenge_rating)
	save.record_win(20, 3, 9000, 12, base.moves + 12)
	check(save.data.challenge_rating == rating and save.frontier_losses(21) == 0, "a supported win cannot train pressure and resets local retries")
	check(save.campaign_level(21).moves == Levels.get_level(21).moves + 4, "a struggling player receives breathing room on the next new board")
	check(save.campaign_level(20).moves == base.moves, "past clears can be revisited at their authored budget")

	save.data = save.defaults()
	save.data.unlocked = 20
	save.record_exhaustion(20)
	check(save.campaign_level(20).moves == base.moves + 3, "a neutral frontier gets three more moves on its first retry")
	save.data = save.defaults()
	save.data.unlocked = 20
	save.data.challenge_rating = -4
	var supported: int = save.campaign_level(20).moves
	save.record_exhaustion(20)
	check(supported == base.moves + 4 and save.campaign_level(20).moves == supported + 3, "retry adds moves on top of help already shown at the start")

	save.data = save.defaults()
	for n in range(1, 4):
		check(save.campaign_level(n).moves == Levels.get_level(n).moves, "tutorial budgets stay welcoming")
		save.record_win(n, 3, 5000, 8, 12)
	check(save.campaign_level(4).moves == Levels.get_level(4).moves - 1, "early efficient clears affect the first non-tutorial board gently")
	rating = save.data.challenge_rating
	save.record_win(4, 3, 9000)  # Assisted wins omit their margin.
	check(save.data.challenge_rating == rating, "a booster or continued win can skip training")
	save.record_win(5, 1, 1500, 0, 15)
	check(save.data.challenge_rating < rating, "a tight frontier clear eases pressure")
	for n in [Levels.OVERDRAFT, 26, Levels.COUNT]:
		save.data.unlocked = n
		save.record_exhaustion(n)
		check(save.campaign_level(n).moves == Levels.get_level(n).moves and save.frontier_losses(n) == 0, "scripted board %d keeps its move rules" % n)
