extends GdUnitTestSuite

func test_gdunit_runner_is_wired() -> void:
	assert_int(1 + 1).is_equal(2)
