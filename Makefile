SILENT:
.DEFAULT_GOAL := help
SHELL := /bin/bash
VENV := .venv
PYTHON ?= python3
PIP ?= pip3
NODE ?= node
NPM ?= npm

# ANDROID VARIABLES
ADB ?= adb
ANDROID_HOME ?= $(HOME)/Library/Android/sdk

# VERSION REQUIREMENTS
PYTHON_MIN_VERSION = 3.8
NODE_MIN_VERSION = 20.19.0
NPM_MIN_VERSION = 10.0
APPIUM_MIN_VERSION = 3.0

define ACTIVATE_ENV
source $(VENV)/bin/activate
endef

# VERSION CHECKING FUNCTIONS
define check_python_version
@python_version=$$($(PYTHON) -c "import sys; print('.'.join(map(str, sys.version_info[:2])))"); \
required_version="$(PYTHON_MIN_VERSION)"; \
if [ "$$(printf '%s\n' "$$required_version" "$$python_version" | sort -V | head -n1)" = "$$required_version" ]; then \
	echo "✔ Python version $$python_version meets minimum requirement ($$required_version)"; \
else \
	echo "❌ Python version $$python_version is below minimum requirement ($$required_version)"; \
	exit 1; \
fi
endef

define check_node_version
@node_version=$$($(NODE) --version | sed 's/v//'); \
required_version="$(NODE_MIN_VERSION)"; \
if [ "$$(printf '%s\n' "$$required_version" "$$node_version" | sort -V | head -n1)" = "$$required_version" ]; then \
	echo "✔ Node.js version $$node_version meets minimum requirement ($$required_version)"; \
else \
	echo "❌ Node.js version $$node_version is below minimum requirement ($$required_version)"; \
	exit 1; \
fi
endef

define check_npm_version
@npm_version=$$($(NPM) --version); \
required_version="$(NPM_MIN_VERSION)"; \
if [ "$$(printf '%s\n' "$$required_version" "$$npm_version" | sort -V | head -n1)" = "$$required_version" ]; then \
	echo "✔ NPM version $$npm_version meets minimum requirement ($$required_version)"; \
else \
	echo "❌ NPM version $$npm_version is below minimum requirement ($$required_version)"; \
	exit 1; \
fi
endef

define check_appium_version
@if command -v appium >/dev/null 2>&1; then \
	appium_version=$$(appium --version); \
	required_version="$(APPIUM_MIN_VERSION)"; \
	if [ "$$(printf '%s\n' "$$required_version" "$$appium_version" | sort -V | head -n1)" = "$$required_version" ]; then \
		echo "✔ Appium version $$appium_version meets minimum requirement ($$required_version)"; \
	else \
		echo "❌ Appium version $$appium_version is below minimum requirement ($$required_version)"; \
		exit 1; \
	fi; \
else \
	echo "❌ Appium is not installed"; \
	exit 1; \
fi
endef

.PHONY: help
help: ## Show available commands
	@grep -E '^[a-zA-Z0-9_\-]+:.*## ' Makefile | sed 's/:.*##/##/' | sort | awk 'BEGIN {FS = "## "}; {printf "%-26s %s\n", $$1, $$2}'

.PHONY: venv
venv: ## Create local Python virtual environment
	@if [ -d $(VENV) ]; then \
		echo "✔ Virtual environment already exists at $(VENV)"; \
	else \
		echo "Creating virtual environment..."; \
		$(PYTHON) -m venv $(VENV) && echo "✔ Virtual environment created at $(VENV)" || echo "❌ Failed to create virtual environment"; \
	fi

.PHONY: install
install: venv ## Install all project dependencies
	@echo "Installing project dependencies..."
	@$(ACTIVATE_ENV); $(PIP) install --upgrade pip
	@$(ACTIVATE_ENV); $(PIP) install -e ".[dev]"
	@echo "✔ All dependencies installed"

.PHONY: run-tests
run-tests: verify-emulator-running venv ## Run e2e tests by default, or specific test with TestName. Usage: make run-tests [TestName=test_driver]
	@echo "Running mobile automation tests..."
	@$(ACTIVATE_ENV); python -m pytest $(if $(TestName),-k "$(TestName)",tests/e2e) --html=reports/report.html --self-contained-html

.PHONY: show-test-report
show-test-report: ## Open the latest test results report in browser
	@echo "=== Opening Test Results Report ==="
	@if [ -f "reports/report.html" ]; then \
		echo "📊 Opening test results in your default browser..."; \
		if command -v open >/dev/null 2>&1; then \
			open "reports/report.html"; \
		elif command -v xdg-open >/dev/null 2>&1; then \
			xdg-open "reports/report.html"; \
		elif command -v start >/dev/null 2>&1; then \
			start "reports/report.html"; \
		else \
			echo "❌ Could not detect browser command"; \
			echo "Manually open: $(pwd)/reports/report.html"; \
		fi; \
		echo "✔ Test report opened successfully"; \
		echo "📍 Report location: $(pwd)/reports/report.html"; \
	else \
		echo "❌ No test report found at reports/report.html"; \
		echo "Run tests first: make run-tests"; \
	fi

.PHONY: format
format: venv ## Format code with Black
	@echo "Formatting Python files with Black..."
	@$(ACTIVATE_ENV); black . --exclude="/(\.venv|venv|\.git|__pycache__)/"
	@echo "Code formatting complete"

.PHONY: lint
lint: venv ## Lint code with Ruff (config in pyproject.toml)
	@echo "Linting Python files with Ruff..."
	@$(ACTIVATE_ENV); ruff check .
	@echo "Code linting complete"
	
.PHONY: type-check
type-check: venv ## Run type checking with MyPy
	@echo "Running type checks with MyPy..."
	@$(ACTIVATE_ENV); mypy .
	@echo "✔ Type checking complete"

.PHONY: verify-python
verify-python: ## Verify Python installation and version
	@echo "=== Python Verification ==="
	@echo "Python version: $$($(PYTHON) --version)"
	$(check_python_version)
	@echo "Python location: $$(which $(PYTHON))"
	@$(PYTHON) -c "print('✔ Python executable test: Python is working correctly!')"
	@echo ""

.PHONY: verify-node
verify-node: ## Verify Node.js installation and version
	@echo "=== Node.js Verification ==="
	@echo "Node.js version: $$($(NODE) --version)"
	$(check_node_version)
	@echo "Node.js location: $$(which $(NODE))"
	@$(NODE) -e "console.log('✔ Node.js executable test: Node.js is working correctly!')"
	@$(NODE) -e "const fs = require('fs'); const path = require('path'); console.log('✔ Node.js modules test: Node.js core modules available')"
	@echo ""

.PHONY: verify-npm
verify-npm: ## Verify npm installation and version
	@echo "=== NPM Verification ==="
	@echo "NPM version: $$($(NPM) --version)"
	$(check_npm_version)
	@echo "NPM location: $$(which $(NPM))"
	@echo "NPM configuration (registry): $$($(NPM) config get registry)"
	@echo "NPM global packages location: $$($(NPM) root -g)"
	@$(NPM) view lodash version >/dev/null 2>&1 && echo "✔ NPM package installation test: NPM can access registry" || echo "❌ NPM package installation test: NPM registry access failed"
	@echo ""

.PHONY: verify-node-ecosystem
verify-node-ecosystem: verify-node verify-npm ## Verify complete Node.js ecosystem
	@echo "=== Node.js Ecosystem Test ==="
	@echo "Testing npm package installation capability: $$($(NPM) list -g --depth=0 | head -5 || echo 'No global packages installed yet')"
	@echo "Node.js and NPM PATH verification:"
	@echo "NODE_PATH: $${NODE_PATH:-'Not set (this is OK)'}"
	@echo "NPM prefix: $$($(NPM) config get prefix)"
	@echo "✔ Node.js ecosystem verified"
	@echo ""

.PHONY: install-appium-prereqs
install-appium-prereqs: verify-node-ecosystem ## Install Appium prerequisites (Appium 2.0+, UiAutomator2)
	@echo "=== Installing Appium Prerequisites ==="
	@echo "Installing Appium globally (version 3.0+)..."
	@$(NPM) install -g appium@latest
	@echo "Verifying Appium installation: $$(appium --version)"
	$(check_appium_version)
	@echo "Ensuring UiAutomator2 driver (install or update)..."
	@(appium driver install uiautomator2 || appium driver update uiautomator2 || true)
	@echo "Current installed drivers:"
	@appium driver list --installed
	@echo "✔ Appium prerequisites completed successfully"
	@echo ""

.PHONY: verify-appium
verify-appium: ## Verify Appium installation
	@echo "=== Appium Verification ==="
	@echo "Appium version: $$(appium --version)"
	$(check_appium_version)
	@echo "Appium location: $$(which appium)"
	@echo "Installed Appium drivers: $$(appium driver list --installed)"
	@echo "Appium server test (quick start/stop):"
	@nohup appium --log-level error > /dev/null 2>&1 & \
	sleep 3; \
	if curl -s --connect-timeout 3 http://localhost:4723/status >/dev/null 2>&1; then \
		pkill -f "appium" 2>/dev/null || true; \
		echo "✔ Appium server can start and stop"; \
	else \
		pkill -f "appium" 2>/dev/null || true; \
		echo "❌ Appium server failed to start"; \
		echo "💡 Try starting the server manually: make start-appium"; \
		exit 1; \
	fi
	@echo ""

.PHONY: start-appium
start-appium: ## Start Appium server in background. Usage: make start-appium [AUTODOWNLOAD_CHROME=true]
	@echo "=== Starting Appium Server ==="
	@if curl -s --connect-timeout 2 http://localhost:4723/status >/dev/null 2>&1; then \
		echo "✔ Appium server is already running"; \
	else \
		echo "Starting Appium server in background..."; \
		if [ "$(AUTODOWNLOAD_CHROME)" = "true" ]; then \
			echo "🤖 Auto-download mode enabled - ChromeDriver will be downloaded automatically"; \
			nohup appium --allow-insecure '*:chromedriver_autodownload' > appium.log 2>&1 & \
		else \
			echo "🔒 Standard mode - no auto-download (use AUTODOWNLOAD_CHROME=true to enable)"; \
			nohup appium > appium.log 2>&1 & \
		fi; \
		sleep 5; \
		if curl -s --connect-timeout 2 http://localhost:4723/status >/dev/null 2>&1; then \
			echo "✔ Appium server started successfully"; \
		else \
			echo "❌ Failed to start server. Check: tail appium.log"; \
		fi; \
	fi

.PHONY: stop-appium
stop-appium: ## Stop Appium server
	@echo "=== Stopping Appium Server ==="
	@pkill -f "appium" 2>/dev/null || echo "No appium process found"
	@echo "✔ Appium server stopped"

.PHONY: verify-appium-running  
verify-appium-running: ## Check if Appium server is responding
	@echo "=== Checking Appium Server ==="
	@if curl -s --connect-timeout 3 http://localhost:4723/status >/dev/null 2>&1; then \
		echo "✔ Appium server is up an running"; \
	else \
		echo "❌ Appium server not responding. Start with: make start-appium"; \
	fi

.PHONY: verify-requirements
verify-requirements: ## Show version requirements for this project
	@echo "=== Version Requirements ==="
	@echo "Python: >= $(PYTHON_MIN_VERSION)"
	@echo "Node.js: >= $(NODE_MIN_VERSION)"
	@echo "NPM: >= $(NPM_MIN_VERSION)"
	@echo "Appium: >= $(APPIUM_MIN_VERSION)"
	@echo ""
	@echo "=== Current Installed Versions ==="
	@echo -n "Python: "; $(PYTHON) --version 2>/dev/null || echo "Not installed"
	@echo -n "Node.js: "; $(NODE) --version 2>/dev/null || echo "Not installed"
	@echo -n "NPM: "; $(NPM) --version 2>/dev/null || echo "Not installed"
	@echo -n "Appium: "; appium --version 2>/dev/null || echo "Not installed"
	@echo ""

.PHONY: verify-android-studio
verify-android-studio: ## Verify Android Studio and SDK installation
	@echo "=== Android Studio Verification ==="
	@echo "Android SDK location: $(ANDROID_HOME)"
	@if [ -d "$(ANDROID_HOME)" ]; then \
		echo "✔ Android SDK found"; \
		echo "SDK platforms installed: $(ls "$(ANDROID_HOME)/platforms" 2>/dev/null | wc -l | tr -d ' ') platform(s)"; \
		echo "SDK build-tools installed: $(ls "$(ANDROID_HOME)/build-tools" 2>/dev/null | wc -l | tr -d ' ') version(s)"; \
	else \
		echo "❌ Android SDK not found at $(ANDROID_HOME)"; \
		echo "Please install Android Studio and configure SDK"; \
	fi
	@echo ""

.PHONY: verify-emulator-running
verify-emulator-running: ## Check if Android device is ready for testing
	@echo "=== Device Readiness Check ==="
	@if adb devices | grep -q "device$$"; then \
		echo "✔ Android device ready for testing"; \
		echo ""; \
		echo "Device Details:"; \
		echo "  - Device: $$(adb shell getprop ro.product.device)"; \
		echo "  - API Level: $$(adb shell getprop ro.build.version.sdk)"; \
		echo "  - Model: $$(adb shell getprop ro.product.model)"; \
		echo "  - Architecture: $$(adb shell getprop ro.product.cpu.abi)"; \
		echo "  - Manufacturer: $$(adb shell getprop ro.product.manufacturer)"; \
		width_px=$$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | cut -d'x' -f1); \
		height_px=$$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | cut -d'x' -f2); \
		density=$$(adb shell wm density | grep -o '[0-9]*'); \
		width_dp=$$(($$width_px * 160 / $$density)); \
		height_dp=$$(($$height_px * 160 / $$density)); \
		if [ $$width_dp -ge 600 ]; then \
			device_type="Tablet ($$width_dp x $$height_dp dp)"; \
		else \
			device_type="Phone ($$width_dp x $$height_dp dp)"; \
		fi; \
		echo "  - Form Factor: $$device_type"; \
		echo "  - Screen: $$width_px x $$height_px px ($$density dpi)"; \
	else \
		echo "❌ No Android device connected"; \
		echo "Please start emulator: make start-emulator"; \
		echo "Or connect physical device with USB debugging"; \
	fi

.PHONY: start-emulator
start-emulator: ## Interactive emulator selection with startup verification. Usage: make start-emulator [HEADLESS=true]
	@echo "=== Starting Android Emulator ==="
	@if [ -f "$(ANDROID_HOME)/emulator/emulator" ]; then \
		avds=$$("$(ANDROID_HOME)/emulator/emulator" -list-avds 2>/dev/null); \
		if [ -n "$$avds" ]; then \
			echo "Available AVDs:"; \
			echo "$$avds" | nl; \
			echo ""; \
			if [ "$(HEADLESS)" = "true" ]; then \
				echo "🤖 Headless mode enabled - emulator will run in background"; \
				headless_flags="-no-window -no-boot-anim"; \
				mode_desc="headless mode"; \
			else \
				echo "🖥️  Normal mode - emulator window will be visible. for background mode HEADLESS=true"; \
				headless_flags=""; \
				mode_desc="normal mode"; \
			fi; \
			read -p "Enter AVD name to start: " avd_name; \
			if echo "$$avds" | grep -q "^$$avd_name$$"; then \
				echo "Starting $$avd_name in $$mode_desc..."; \
				nohup emulator -avd "$$avd_name" $$headless_flags > /dev/null 2>&1 & \
				echo "Emulator process started. Waiting for device to be ready..."; \
				echo "This may take 2-5 minutes depending on your system."; \
				echo ""; \
				max_attempts=60; \
				attempt=1; \
				while [ $$attempt -le $$max_attempts ]; do \
					if adb devices | grep -q "device$$"; then \
						echo ""; \
						echo "✔ Emulator is ready! Device connected successfully."; \
						if [ "$(HEADLESS)" = "true" ]; then \
							echo "✔ Running in headless mode - no visible window"; \
						fi; \
						adb devices; \
						break; \
					else \
						printf "\rWaiting for emulator... ($$attempt/$$max_attempts) "; \
						sleep 5; \
						attempt=$$((attempt + 1)); \
					fi; \
				done; \
				if [ $$attempt -gt $$max_attempts ]; then \
					echo ""; \
					echo "Emulator startup took longer than expected (5 minutes)"; \
					echo "Check emulator window or try: adb devices"; \
				fi; \
			else \
				echo "AVD '$$avd_name' not found"; \
			fi; \
		else \
			echo "No AVDs found - create one in Android Studio first"; \
		fi; \
	else \
		echo "Android emulator not found"; \
	fi

.PHONY: stop-emulator
stop-emulator: ## Helper: Stop Android emulator and verify shutdown
	@echo "=== Stopping Android Emulator ==="
	@if adb devices | grep -q "emulator"; then \
		echo "Found running emulator, stopping..."; \
		adb emu kill 2>/dev/null || echo "Kill command sent"; \
		echo "Waiting for emulator to shut down..."; \
		max_attempts=20; \
		attempt=1; \
		while [ $$attempt -le $$max_attempts ]; do \
			if adb devices | grep -q "emulator"; then \
				printf "\rWaiting for shutdown... ($$attempt/$$max_attempts) "; \
				sleep 2; \
				attempt=$$((attempt + 1)); \
			else \
				echo ""; \
				echo "✔ Emulator stopped successfully"; \
				break; \
			fi; \
		done; \
		if [ $$attempt -gt $$max_attempts ]; then \
			echo ""; \
			echo "⚠️  Emulator shutdown timeout (40 seconds)"; \
			echo "You may need to force kill: pkill -f emulator"; \
		fi; \
	else \
		echo "ℹ️  No emulator currently running"; \
	fi
	@echo "Current connected devices:"
	@adb devices
	@echo ""

.PHONY: create-avd
create-avd: ## Create a tablet AVD optimized for current platform
	@echo "=== Creating Tablet AVD ==="
	@AVD_NAME="TestTablet"; \
	API_LEVEL="35"; \
	DEVICE_TYPE="pixel_c"; \
	if [ "$$(uname)" = "Darwin" ] && [ "$$(uname -m)" = "arm64" ]; then \
		ARCH="arm64-v8a"; \
		echo "🍎 Detected Apple Silicon Mac - using ARM64 architecture"; \
	elif [ "$$(uname)" = "Darwin" ]; then \
		ARCH="x86_64"; \
		echo "🍎 Detected Intel Mac - using x86_64 architecture"; \
	elif [ "$$(uname)" = "Linux" ]; then \
		ARCH="x86_64"; \
		echo "🐧 Detected Linux - using x86_64 architecture"; \
	else \
		ARCH="x86_64"; \
		echo "🪟 Detected Windows/Other - using x86_64 architecture"; \
	fi; \
	echo "Creating AVD: $$AVD_NAME"; \
	echo "API Level: $$API_LEVEL"; \
	echo "Architecture: $$ARCH"; \
	echo "Device: $$DEVICE_TYPE (tablet)"; \
	echo ""; \
	if avdmanager create avd \
		--name "$$AVD_NAME" \
		--package "system-images;android-$$API_LEVEL;google_apis_playstore;$$ARCH" \
		--device "$$DEVICE_TYPE" \
		--force; then \
		echo "✔ Tablet AVD created successfully"; \
		echo "Start with: make start-emulator"; \
	else \
		echo "❌ Failed to create AVD"; \
		echo "Install system image: sdkmanager 'system-images;android-$$API_LEVEL;google_apis_playstore;$$ARCH'"; \
	fi

.PHONY: verify-all
verify-all: ## Run all verification checks
	@echo "=== Running All Verifications ==="
	@echo ""
	@failed=0; \
	for target in verify-python verify-node-ecosystem verify-android-studio verify-appium verify-appium-running verify-emulator-running; do \
		if $(MAKE) $$target; then \
			echo "✔ $$target passed"; \
		else \
			echo "❌ $$target failed"; \
			failed=$$((failed + 1)); \
		fi; \
		echo ""; \
	done; \
	echo "=== Verification Summary ===";

.PHONY: clean
clean: ## Clean up generated files and virtual environment
	@echo "Cleaning up..."
	@rm -rf $(VENV)
	@rm -rf .pytest_cache
	@rm -rf __pycache__
	@rm -rf *.egg-info
	@find . -name "*.pyc" -delete
	@find . -name "__pycache__" -delete
	@echo "✔ Cleanup complete"