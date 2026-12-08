from config.driver.base_driver import BaseDriver
from screenplay.tasks.task import Task


class Actor:
    def __init__(self, name: str) -> None:
        self.name = name
        self.driver: "BaseDriver" = None

    def with_ability_to_use(self, driver: "BaseDriver") -> "Actor":
        self.driver = driver
        return self

    def attempts_to(self, *tasks: "Task") -> None:
        for task in tasks:
            task.perform_as(self)
