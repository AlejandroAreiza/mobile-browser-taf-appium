import pytest
from typing import Dict, Any
from utils.data_provider import get_data
from config import DriverManager, BaseDriver
from utils.logger import setup_logger

ENV_FILE = "config/configurations.yml"
TEST_DATA_FILE = "tests/test_data/search_test_data.yml"

logger = None


@pytest.fixture(scope="session", autouse=True)
def setup_logging() -> None:
    """Initialize logging for entire test session."""
    global logger
    logger = setup_logger("TestFramework")
    logger.info("Starting test session")
    logger.info("=" * 50)
    yield
    logger.info("Test session completed")
    logger.info("=" * 50)



@pytest.fixture(scope="session")
def config() -> Dict[str, Any]:
    return get_data(ENV_FILE)


@pytest.fixture(scope="session")
def base_url(config) -> str:
    url = config.get("web", {}).get("base_url")
    if not url:
        logger.error("Missing 'web.base_url' in config/configurations.yml")
        raise RuntimeError("Missing 'web.base_url' in config/configurations.yml")
    return url


@pytest.fixture(scope="session")
def driver(config: Dict[str, Any]) -> BaseDriver:
    mobile_driver = DriverManager().get_driver(config)
    yield mobile_driver
    mobile_driver.quit()


@pytest.fixture(params=get_data(TEST_DATA_FILE).get("destinations", []))
def destination(request):
    return request.param
