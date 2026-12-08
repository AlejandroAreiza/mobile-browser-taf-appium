from assertpy import assert_that
from config import BaseDriver


class TestDriver:

    def test_verify_driver(self, driver: BaseDriver, base_url: str):
        assert_that(driver).is_not_none()
        assert_that(driver.driver.context).is_equal_to("CHROMIUM")
        driver.navigate_to(base_url)
        assert_that(driver.driver.current_url).starts_with(base_url)
