extends GdUnitTestSuite

const Mission := preload("res://src/told_of_the_sky_mission.gd")

func test_smooth_centered_landing_scores_higher_than_hard_offset_landing() -> void:
	# Arrange
	var mission = auto_free(Mission.new())
	# Act
	var good: int = mission.score_landing(100.0, 2.0)
	var poor: int = mission.score_landing(650.0, 18.0)
	# Assert
	assert_bool(good > poor).is_true()

func test_landing_score_stays_within_dispatch_grade_range() -> void:
	# Arrange
	var mission = auto_free(Mission.new())
	# Act
	var score: int = mission.score_landing(-1200.0, 500.0)
	# Assert
	assert_int(score).is_equal(0)
