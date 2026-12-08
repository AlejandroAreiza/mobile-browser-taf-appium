from screenplay.actors import Actor
from screenplay.tasks.task import Task


class Navigate:
    @staticmethod
    def to(url: str) -> "NavigateToHomepage":
        return NavigateToHomepage(url)


class NavigateToHomepage(Task):
    def __init__(self, url: str) -> None:
        self.url = url

    def perform_as(self, actor: "Actor") -> None:
        actor.driver.navigate_to(self.url)
