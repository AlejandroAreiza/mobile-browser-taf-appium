from assertpy import assert_that
from pages import SearchResultsPage
from screenplay.actors import Actor
from screenplay.tasks.task import Task
from typing import List


class Verify:
    @staticmethod
    def that_results_contain(expected_text: str) -> "VerifyResultsContain":
        return VerifyResultsContain(expected_text)


class VerifyResultsContain(Task):
    def __init__(self, expected_text: str) -> None:
        self.expected_text = expected_text

    def perform_as(self, actor: "Actor") -> None:
        results_page = SearchResultsPage(actor.driver)
        result_titles: List[str] = results_page.get_result_titles()
        contains_text = any(
            self.expected_text.lower() in title.lower() for title in result_titles
        )
        assert_that(result_titles).is_not_empty().described_as(
            "Search results should not be empty"
        )
        assert_that(contains_text).is_true().described_as(
            f"Expected text '{self.expected_text}' not found in search results"
        )
