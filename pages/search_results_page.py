from selenium.webdriver.common.by import By
from typing import List
from config import BaseDriver


class SearchResultsPage:

    TITLE = "Results for your search"
    RESULT_TITLES = (By.CSS_SELECTOR, "[data-test-id='activity-card-full-size-modern-title']")

    def __init__(self, driver: "BaseDriver") -> None:
        self.driver = driver
        self.driver.wait_until_page_load(self.TITLE)

    def get_result_titles(self) -> List[str]:
        titles = [
            element.text for element in self.driver.find_elements(self.RESULT_TITLES)
        ]
        return titles
