from typing import Optional, Dict, Any
from .base_driver import BaseDriver
from .android_driver import AndroidDriver


class DriverManager:
    def __init__(self):
        self._driver: Optional[BaseDriver] = None

    def get_driver(self, config: Dict[str, Any]) -> BaseDriver:
        if self._driver is None:
            platform_name = (
                config.get("appium", {})
                .get("capabilities", {})
                .get("platformName", "")
                .lower()
            )
            if platform_name == "android":
                self._driver = AndroidDriver()
                self._driver.create_driver(config)
            else:
                raise ValueError(f"Unsupported platform: {platform_name}")
        return self._driver

    def quit_driver(self) -> None:
        if self._driver:
            self._driver.quit()
            self._driver = None
