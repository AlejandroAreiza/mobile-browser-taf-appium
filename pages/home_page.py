from selenium.webdriver.common.by import By
from selenium.webdriver.common.keys import Keys
from config import BaseDriver


class HomePage:

    TITLE = "Book Tickets for Experiences and Activities Worldwide | TUI Musement"

    # Visible search bar; tapping it opens a modal with the real text input
    SEARCH_BAR = (By.CSS_SELECTOR, "[data-test-id='search-component-search-bar']")
    SEARCH_INPUT = (By.CSS_SELECTOR, ".modal--show input.text-search__input")
    # Cookie banner is a web component: the button lives inside its shadow root
    COOKIE_BANNER = (By.CSS_SELECTOR, "msm-cookie-banner")
    ACCEPT_COOKIES = (
        By.CSS_SELECTOR,
        "button[data-test='cookie-banner__accept-cookies']",
    )

    def __init__(self, driver: "BaseDriver") -> None:
        self.driver = driver
        self.driver.wait_until_page_load(self.TITLE)
        self._accept_cookies_if_shown()

    def _accept_cookies_if_shown(self) -> None:
        try:
            self.driver.click_in_shadow_root(
                self.COOKIE_BANNER, self.ACCEPT_COOKIES, timeout=3
            )
        except RuntimeError:
            pass  # already accepted earlier in this session

    def search_for(self, search_term: str) -> None:
        self.driver.click(self.SEARCH_BAR)
        self.driver.type_text(self.SEARCH_INPUT, search_term + Keys.ENTER)
