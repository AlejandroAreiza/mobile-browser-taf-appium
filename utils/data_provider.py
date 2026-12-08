from typing import Any, Dict
import yaml


def _load_yaml(path: str) -> Dict[str, Any]:
    with open(path, "r", encoding="utf-8") as f:
        data = yaml.safe_load(f) or {}
    if not isinstance(data, dict):
        raise RuntimeError("Invalid or empty YAML at: " + path)
    return data


def get_data(config_file: str) -> Dict[str, Any]:
    return _load_yaml(config_file)
