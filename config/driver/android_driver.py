import os
import subprocess
import re
from urllib.parse import urlparse
from typing import Dict, Any, List, Optional
from selenium.webdriver.remote.webelement import WebElement
from appium import webdriver
from appium.options.android import UiAutomator2Options
from appium.webdriver.client_config import AppiumClientConfig
from appium.webdriver.webdriver import WebDriver
import requests
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC
from selenium.common.exceptions import (
    NoSuchElementException,
    StaleElementReferenceException,
    TimeoutException,
)
from config.driver.base_driver import BaseDriver
from utils.logger import setup_logger


class AndroidDriver(BaseDriver):

    def __init__(self):
        super().__init__()
        self.logger = setup_logger("AndroidDriver")
        self.wait = None

    def create_driver(self, config: Dict[str, Any]) -> None:
        self.logger.info("Starting Android driver creation")
        appium = config.get("appium", {})
        capabilities = appium.get("capabilities", {})
        server_url = appium.get("server_url")
        self.timeouts = config.get("timeouts", {})

        self._check_appium_server_is_running(server_url)
        self._check_emulator_is_running()

        options = UiAutomator2Options()
        for name, value in capabilities.items():
            options.set_capability(name, value)

        client_config = AppiumClientConfig(
            remote_server_addr=server_url,
            keep_alive=True,
            timeout=self.timeouts.get("page_load", 30),
        )

        try:
            driver: WebDriver = webdriver.Remote(
                options=options, client_config=client_config
            )
            implicit_timeout = self.timeouts.get("implicit", 2)
            driver.implicitly_wait(
                int(implicit_timeout) if implicit_timeout is not None else 2
            )
            self.logger.info("Driver created successfully")
            self._driver = driver
            self.wait = WebDriverWait(driver, self.timeouts.get("explicit", 10), 1)
        except Exception as e:
            self.logger.error(f"Error creating Appium driver: {e}")
            raise RuntimeError()

    @property
    def driver(self) -> WebDriver:
        if self._driver is None:
            self.logger.error("Driver not found")
            raise RuntimeError()
        return self._driver

    def quit(self) -> None:
        if self._driver:
            self._driver.quit()
            self._driver = None

    def navigate_to(self, url: str) -> None:
        if not url or not re.match(r"^https?://", url):
            self.logger.error(f"Invalid URL format: {url}")
            raise ValueError()
        self._grant_geolocation(url)
        try:
            self._driver.get(url)
            self.logger.info(f"Navigating to: {url}")
        except Exception:
            self.logger.error(f"Error navigating to {url}")
            raise RuntimeError()

        self._wait_until_page_load()

    def wait_until_page_load(self, page_title: str) -> None:
        try:
            self.wait.until(EC.title_contains(page_title))
        except Exception:
            self.logger.error(
                f"Page with title containing '{page_title}' did not load within timeout"
            )
            raise RuntimeError()
        self.logger.info(
            f"Page with title containing '{page_title}' loaded successfully"
        )

    @staticmethod
    def _first_visible(locator):
        """Wait condition: first matching element that is displayed (skips hidden duplicates)."""

        def condition(driver):
            for element in driver.find_elements(*locator):
                if element.is_displayed():
                    return element
            return False

        return condition

    def find_element(self, locator) -> WebElement:
        try:
            self.element = self.wait.until(self._first_visible(locator))
            self.logger.info(f"Element found with locator: {locator}")
            return self.element
        except Exception:
            self.logger.error(f"Element {locator} not found within timeout")
            raise NoSuchElementException()

    def find_elements(self, locator) -> List[WebElement]:
        try:
            elements = self.wait.until(EC.visibility_of_all_elements_located(locator))
            self.logger.info(f"Found {len(elements)} elements with locator: {locator}")
            return elements
        except Exception:
            self.logger.info(f"No elements {locator} found within timeout")
            return []

    def is_element_displayed(
        self, locator, timeouts: Optional[Dict[str, float]] = None
    ) -> bool:
        timeouts = timeouts or {}
        timeout = timeouts.get("explicit", 5)
        fluent_wait = WebDriverWait(
            self.driver,
            timeout,
            poll_frequency=timeouts.get("implicit", 0.5),
            ignored_exceptions=(NoSuchElementException, StaleElementReferenceException),
        )
        try:
            fluent_wait.until(self._first_visible(locator))
            self.logger.info(f"Element {locator} is displayed")
            return True
        except TimeoutException:
            self.logger.info(f"Element {locator} is not displayed within {timeout}s")
            return False

    def click(self, locator) -> None:
        element = self.find_element(locator)
        try:
            element.click()
            self.logger.info(f"Clicked element with locator: {locator}")
        except Exception:
            self.logger.error(f"Element {locator} not clickable")
            raise RuntimeError()

    def click_in_shadow_root(
        self, host_locator, inner_locator, timeout: Optional[float] = None
    ) -> None:
        wait = WebDriverWait(self.driver, timeout) if timeout else self.wait
        try:
            # Custom-element hosts often have no box of their own, so wait for presence
            host = wait.until(EC.presence_of_element_located(host_locator))
            wait.until(
                lambda _: host.shadow_root.find_element(*inner_locator).is_displayed()
            )
            host.shadow_root.find_element(*inner_locator).click()
            self.logger.info(f"Clicked {inner_locator} inside shadow root of {host_locator}")
        except Exception:
            self.logger.error(f"Element {inner_locator} not clickable inside {host_locator}")
            raise RuntimeError()

    def type_text(self, locator, text: str) -> None:
        element = self.find_element(locator)
        try:
            element.send_keys(text)
            self.logger.info(f"Typed '{text}' into element: {locator}")
        except Exception:
            self.logger.error(f"Element {locator} unable for typing")
            raise RuntimeError()

    def get_text(self, locator) -> str:
        element = self.find_element(locator)
        try:
            text = element.text
            self.logger.info(f"Got text '{text}' from element: {locator}")
            return text
        except Exception:
            self.logger.error(f"Error retrieving text from element: {locator}")
            raise RuntimeError()

    # Private helper methods
    def _check_appium_server_is_running(self, server_url: str) -> None:
        self.logger.debug(f"Checking Appium server at {server_url}")
        try:
            response = requests.get(f"{server_url}/status", timeout=5)
            if response.status_code == 200:
                self.logger.debug("Appium server is running")
            else:
                self.logger.error(
                    "Appium server not running. Executed Make start-appium"
                )
        except requests.exceptions.RequestException as e:
            self.logger.error(
                f"Failed to connect to Appium server: {e} Ensure Appium server is running. Execute Make start-appium"
            )
            raise ConnectionError()

    def _check_emulator_is_running(self) -> None:
        self.logger.debug("Checking Android device connectivity")
        try:
            result = subprocess.run(
                ["adb", "devices"], capture_output=True, text=True, timeout=10
            )
            if result.returncode != 0:
                self.logger.error("ADB command failed. Check Android SDK installation.")
                raise RuntimeError()
            lines = result.stdout.strip().split("\n")[1:]
            connected_devices = [
                line
                for line in lines
                if line.strip() and "device" in line and "offline" not in line
            ]
            if not connected_devices:
                available_avds = self._get_available_avds()
                if available_avds:
                    avd_list = ", ".join(available_avds)
                    self.logger.error(
                        f"No devices connected. Available AVDs: {avd_list}. Start an emulator first. Execute Make start-emulator"
                    )
                    raise RuntimeError()
                else:
                    self.logger.error(
                        "No Android devices connected and no AVDs available. Create an AVD in Android Studio"
                    )
                    raise RuntimeError()
            self.logger.info(f"Connected Android devices: {connected_devices}")
        except subprocess.TimeoutExpired:
            self.logger.error("ADB command timed out. Check Android SDK installation.")
            raise RuntimeError()
        except FileNotFoundError:
            self.logger.error("ADB not found. Check Android SDK installation and PATH.")
            raise RuntimeError()

    def _get_available_avds(self) -> list:
        try:
            result = subprocess.run(
                [
                    f"{os.path.expanduser('~')}/Library/Android/sdk/emulator/emulator",
                    "-list-avds",
                ],
                capture_output=True,
                text=True,
                timeout=10,
            )

            if result.returncode == 0:
                return [
                    line.strip()
                    for line in result.stdout.strip().split("\n")
                    if line.strip()
                ]
            return []
        except (subprocess.TimeoutExpired, FileNotFoundError):
            return []

    def _grant_geolocation(self, url: str) -> None:
        """Pre-grant location to the site via Chrome DevTools so Chrome never prompts."""
        parsed = urlparse(url)
        origin = f"{parsed.scheme}://{parsed.netloc}"
        self.driver.command_executor.add_command(
            "executeCdp", "POST", "/session/$sessionId/goog/cdp/execute"
        )
        self.driver.execute(
            "executeCdp",
            {
                "cmd": "Browser.grantPermissions",
                "params": {"origin": origin, "permissions": ["geolocation"]},
            },
        )
        self.logger.debug(f"Granted geolocation to {origin}")

    def _wait_until_page_load(self) -> None:
        try:
            self.wait.until(
                lambda driver: driver.execute_script("return document.readyState")
                == "complete"
            )
            self.logger.debug("Page loaded successfully")
        except Exception as e:
            self.logger.error(f"Page did not load properly: {e}")
            raise RuntimeError()
