from screenplay import Actor, Navigate, Search, Verify
from config import BaseDriver


class TestSearchFunctionality:

    def test_search_for_destination(
        self, driver: BaseDriver, base_url: str, destination: str
    ):
        # Arrange
        user = Actor("Tester").with_ability_to_use(driver)

        # Act & Assert
        user.attempts_to(
            Navigate.to(base_url),
            Search.by_term(destination),
            Verify.that_results_contain(destination),
        )
