import logging
import os
from datetime import datetime


def setup_logger(name: str = "automation", level: str = "INFO") -> logging.Logger:

    os.makedirs("logs", exist_ok=True)
    logger = logging.getLogger(name)
    logger.setLevel(getattr(logging, level.upper()))

    if logger.handlers:
        return logger

    detailed_formatter = logging.Formatter(
        "%(asctime)s | %(levelname)-8s | %(name)-15s | %(funcName)-20s:%(lineno)-3d | %(message)s"
    )
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    file_handler = logging.FileHandler(f"logs/test_execution_{timestamp}.log")
    file_handler.setLevel(logging.DEBUG)
    file_handler.setFormatter(detailed_formatter)

    console_handler = logging.StreamHandler()
    console_handler.setLevel(logging.INFO)
    console_formatter = logging.Formatter("%(levelname)-8s | %(message)s")
    console_handler.setFormatter(console_formatter)

    logger.addHandler(file_handler)
    logger.addHandler(console_handler)
    return logger
