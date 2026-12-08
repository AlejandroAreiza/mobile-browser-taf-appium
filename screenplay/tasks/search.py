from pages import HomePage, SearchResultsPage
from screenplay.actors import Actor
from screenplay.tasks.task import Task


class Search:
    @staticmethod
    def by_term(search_term: str) -> "SearchFor":
        return SearchFor(search_term)


class SearchFor(Task):
    def __init__(self, search_term: str) -> None:
        self.search_term = search_term

    def perform_as(self, actor: "Actor") -> "SearchResultsPage":
        home_page = HomePage(actor.driver)
        home_page.search_for(self.search_term)
        return SearchResultsPage(actor.driver)
