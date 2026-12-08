from abc import ABC, abstractmethod
from typing import Any, Dict, Optional, List
from appium.webdriver.webdriver import WebDriver
from selenium.webdriver.remote.webelement import WebElement


class BaseDriver(ABC):

    def __init__(self):
        self._driver: Optional[WebDriver] = None

    @abstractmethod
    def create_driver(self, config: Dict[str, Any]) -> None:
        pass

    @property
    @abstractmethod
    def driver(self) -> WebDriver:
        pass

    @abstractmethod
    def quit(self) -> None:
        pass

    @abstractmethod
    def navigate_to(self, url: str) -> None:
        pass

    @abstractmethod
    def find_element(self, locator) -> WebElement:
        pass

    @abstractmethod
    def find_elements(self, locator) -> List[WebElement]:
        pass

    @abstractmethod
    def is_element_displayed(
        self, locator, timeouts: Optional[Dict[str, float]] = None
    ) -> bool:
        pass

    @abstractmethod
    def click(self, locator) -> None:
        pass

    @abstractmethod
    def click_in_shadow_root(
        self, host_locator, inner_locator, timeout: Optional[float] = None
    ) -> None:
        pass

    @abstractmethod
    def type_text(self, locator, text: str) -> None:
        pass

    @abstractmethod
    def get_text(self, locator) -> str:
        pass

    @abstractmethod
    def wait_until_page_load(self, page_title: str) -> None:
        pass
