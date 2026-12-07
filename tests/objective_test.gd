extends "res://tests/test_base.gd"
## The floor and goal counters follow resolved waves, including direct blasts,
## undo and the autonomous cascades used in the late campaign.

func run() -> void:
	_wisp_follows_runes_between_waves()
	_outside_match_signs_the_leaf()
	var p := Vector2i(2, 3)
	var q := Vector2i(3, 3)
	var def := Levels.get_level(1)
	def.goals = [
		{"type": "wax", "cells": [p, q], "count": 2},
		{"type": "runes", "cells": [p, q], "count": 2},
		{"type": "fire", "count": 2},
		{"type": "craft", "count": 1},
		{"type": "cascade", "count": 1},
	]
	var session := LevelSession.new(def)
	for cell in [p, q]:
		var orb := session.board.tile_at(cell)
		orb.special = Board.Special.ORB
		orb.kind = -1
	var marks := session.goal_marks()
	var result := session.try_swap(p, q, true)
	check(result.ok, "two power-ups with no natural match resolve")
	var first: Dictionary = result.steps.front()
	check(first.goal_values.slice(0, 3) == [2, 1, 2], "whole-board blast melts both spots, traces only the active rune and fires both devices")
	check(first.goal_marks == {q: "rune"}, "the next rune appears on the following wave")
	session.undo_last()
	check(session.goal_marks() == marks and session.goal_value(def.goals[2]) == 0, "rewind restores marks and the activation counter")
	check(session.board.wisp_priorities.has(p), "a wisp can target the restored mark")

	# A tile promoted to a new special also matched the floor beneath it.
	var wave := {"score": 80, "combo": 1, "groups": [{}], "created": [{"pos": p}], "cleared": [],
		"activations": [], "cleared_by_kind": [4, 0, 0, 0, 0, 0]}
	var refill: Dictionary = wave.duplicate(true)
	refill.combo = 2
	refill.created = []
	refill.cleared = [{"pos": q}]
	session.apply_bonus_steps({"steps": [wave, refill]})
	check(wave.goal_values == [1, 1, 0, 1, 0], "a created power clears the floor and advances crafting on that wave")
	check(refill.goal_values == [2, 2, 0, 1, 1] and refill.goal_marks.is_empty(), "a refill match advances the next rune and cascade objective")
	check(wave.goal_marks == {q: "rune"}, "a later wave cannot change an earlier snapshot")
	check(session.state == "playing" and session.moves_made == 0, "autonomous scoring spends no move and cannot claim a win by itself")

	for n in Levels.COUNT:
		var level := Levels.get_level(n + 1)
		var mask := Levels.mask_rows(level.mask)
		for goal in level.goals:
			check(not Levels.goal_text(goal).is_empty() and Levels.goal_target(goal) > 0, "level %d has a readable objective" % [n + 1])
			if goal.has("cells"):
				check(goal.count == goal.cells.size(), "every spatial goal can finish")
				var distinct := {}
				for cell in goal.cells:
					check(mask[cell.x][cell.y], "marked floor exists on the authored board")
					distinct[cell] = true
				check(distinct.size() == goal.count, "every mark occupies a different floor tile")


func _wisp_follows_runes_between_waves() -> void:
	var first := Vector2i(1, 3)
	var next := Vector2i(1, 6)
	var lantern := Vector2i(6, 3)
	var def := Levels.get_level(1)
	def.goals = [{"type": "runes", "count": 2, "cells": [first, next]}]
	var session := LevelSession.new(def)
	var board := session.board
	for p in board.cells():
		board.set_tile(p, (p.x + 2 * p.y) % Board.KINDS)
	# The lantern clears row 3 and its rune. Two eyes above the gap then
	# land against a third eye below it, firing their Wisp on the next wave.
	board.set_tile(Vector2i(3, 0), Board.BAT)
	board.set_tile(Vector2i(3, 1), Board.EYE, Board.Special.WISP)
	board.set_tile(Vector2i(3, 2), Board.EYE)
	board.set_tile(Vector2i(3, 3), Board.MOON)
	board.set_tile(Vector2i(3, 4), Board.EYE)
	board.set_tile(Vector2i(4, 3), Board.CANDLE)
	board.set_tile(lantern, Board.CANDLE, Board.Special.LINE_H)
	var turn := session.try_swap(lantern, lantern, true)
	check(turn.steps[1].activations[0].targets == [next] and session.goals_met(), "a refill Wisp flies to the newly lit rune")
	session.undo_last()
	# The ghost recolours (5,3) into a candle, matching the same lantern.
	board.rng.seed = 11
	var ghost := board.force_cascade()
	session.apply_bonus_steps(ghost)
	check(ghost.steps[1].activations[0].targets == [next] and session.goals_met(), "the ghost uses the restored rune path across its own cascade")

func _outside_match_signs_the_leaf() -> void:
	var def := Levels.get_level(1)
	def.goals = [{"type": "fire", "count": 1}]
	var s := LevelSession.new(def)
	var board := s.board
	for p in board.cells():
		board.set_tile(p, (p.x + 2 * p.y) % Board.KINDS)
	var lamp := Vector2i(0, 0)
	board.set_tile(lamp, Board.CANDLE, Board.Special.LINE_H)
	board.rng.seed = 2
	var blast := s.try_swap(lamp, lamp, true)
	check(blast.ok and s.goals_met() and not s.player_matched and s.state == "playing",
			"a straight blast can meet the goals without matching three, so the leaf waits for a signature")
	s.undo_last()
	s.moves_left = 1
	s.try_swap(lamp, lamp, true)
	check(s.goals_met() and not s.player_matched and s.state == "failed" and s.moves_left == 0,
			"a finite board cannot overdraw its last move to get a missing signature")
	s.undo_last()
	s.moves_left = 10
	s.try_swap(lamp, lamp)
	var pair := Vector2i(3, 4)
	var third := pair + Vector2i.DOWN
	board.set_tile(pair, Board.MOON)
	board.set_tile(pair + Vector2i.LEFT, Board.CANDLE)
	board.set_tile(pair + Vector2i.LEFT * 2, Board.CANDLE)
	board.set_tile(third, Board.CANDLE)
	s.try_swap(third, pair, true)
	check(s.player_matched and s.state == "won", "a player's actual match qualifies the leaf")
	s.undo_last()
	check(not s.player_matched and s.state == "playing", "reversing the only player match reverses its signature")
