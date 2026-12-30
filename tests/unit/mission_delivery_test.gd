extends GdUnitTestSuite

const MissionScript := preload("res://src/mission.gd")

func test_delivery_phases_include_valley_approach_and_complete() -> void:
	# Arrange — delivery mission exposes the ordered flight phases.
	var mission = auto_free(MissionScript.new())
	# Act / Assert
	assert_int(mission.Phase.TAXI).is_equal(0)
	assert_int(mission.Phase.TAKEOFF).is_equal(1)
	assert_int(mission.Phase.EN_ROUTE).is_equal(2)
	assert_int(mission.Phase.APPROACH).is_equal(3)
	assert_int(mission.Phase.TOUCHDOWN).is_equal(4)
	assert_int(mission.Phase.COMPLETE).is_equal(5)

func test_landing_score_rewards_smooth_centerline_touchdown() -> void:
	# Arrange — score helper should favor low descent rate and centered touchdown.
	var mission = auto_free(MissionScript.new())
	# Act
	var smooth_centered: float = mission.landing_score(120.0, 2.0)
	var hard_offset: float = mission.landing_score(650.0, 18.0)
	# Assert
	assert_bool(smooth_centered > hard_offset).is_true()
