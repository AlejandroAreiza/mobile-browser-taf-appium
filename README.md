# Mobile Browser Test Automation Framework

`mobile-browser-taf-appium`: end-to-end testing of websites in real Chrome on Android, built with **Python and Appium**, with **Screenplay-style** tests on top of page objects.

Tests drive a real Chrome browser on an Android emulator and read like user stories:

```python
user = Actor("Tester").with_ability_to_use(driver)
user.attempts_to(
    Navigate.to(base_url),
    Search.by_term(destination),
    Verify.that_results_contain(destination),
)
```

The included suite targets the destination search of [TUI Musement](https://www.tuimusement.com/uk/), a real-world site with the usual mobile-web obstacles: cookie banners rendered in shadow DOM, location permission prompts, responsive layouts that hide desktop elements, and lazy-loaded results.

---

## Highlights

- **Screenplay pattern.** Actors perform business-level tasks, and page objects hold the UI details. Tests stay short and readable.
- **No first-run noise.** Chrome launches through chromedriver with `--disable-fre`/`--no-first-run`, so tests start directly on the page, with no sign-in or onboarding screens.
- **Permission handling without popups.** Geolocation is pre-granted for the site through Chrome DevTools (`Browser.grantPermissions`), so the "Allow location?" prompt never appears.
- **Shadow DOM support.** `click_in_shadow_root()` reaches into web components such as the cookie banner.
- **Visibility-aware fluent waits.** Element lookups poll for the *first visible* match, which avoids hidden duplicates that responsive layouts leave in the DOM.
- **Data-driven tests.** Search terms come from YAML and are parametrized automatically.
- **Pre-flight checks.** The Appium server and device connectivity are verified before a session starts, with clear guidance when something is missing.
- **One-command workflow.** A `Makefile` covers setup, emulator/AVD management, Appium, tests, reports and code quality.
- **Reporting.** Self-contained HTML reports, plus timestamped log files per run.

## Tech Stack

| Area | Tools |
| --- | --- |
| Language | Python 3.8+ |
| Test runner | pytest, pytest-html, pytest-sugar |
| Automation | Appium 3 (UiAutomator2), Selenium 4, chromedriver |
| Assertions | assertpy |
| Config & data | YAML |
| Code quality | Black, Ruff, MyPy |

## Architecture

### Layers

```mermaid
flowchart LR
    T["Tests<br/>(pytest)"] --> A["Actor"]
    A --> TK["Tasks<br/>Navigate · Search · Verify"]
    TK --> PO["Page Objects<br/>HomePage · SearchResultsPage"]
    PO --> BD["BaseDriver<br/>(abstract contract)"]
    AD["AndroidDriver"] -. implements .-> BD
    DM["DriverManager"] -->|creates| AD
    CF["conftest.py<br/>fixtures"] -->|config + test data| T
    CF --> DM
    AD -->|W3C WebDriver| AP["Appium server<br/>UiAutomator2"]
    AP --> CD["chromedriver"]
    CD --> CH["Chrome on<br/>Android emulator"]
```

| Layer | Responsibility |
| --- | --- |
| **Tests** | Describe *what* the user does and expects |
| **Screenplay** | `Actor` performs `Task`s, which are reusable, business-meaningful steps |
| **Page Objects** | Locators and page-specific interactions (`HomePage`, `SearchResultsPage`) |
| **Driver** | `BaseDriver` contract, with `AndroidDriver` as the implementation and `DriverManager` creating it |

### Search Flow

```mermaid
sequenceDiagram
    autonumber
    participant Test
    participant User as Actor
    participant Driver as AndroidDriver
    participant Chrome as Chrome (Android)

    Test->>User: attempts_to(Navigate, Search, Verify)
    User->>Driver: navigate_to(base_url)
    Driver->>Chrome: Browser.grantPermissions(geolocation)
    Driver->>Chrome: GET base_url, wait for readyState complete
    User->>Driver: HomePage: accept cookies (shadow DOM)
    User->>Driver: tap search bar, type term + Enter
    Driver->>Chrome: interact with visible elements
    Chrome-->>Driver: results page
    User->>Driver: SearchResultsPage.get_result_titles()
    Driver-->>User: titles
    User->>User: assert titles contain term
```

Adding a platform, such as iOS Safari, means implementing `BaseDriver`. Tests and tasks stay unchanged.

### Project Structure

```text
.
├── config/
│   ├── configurations.yml        # Appium capabilities, base URL, timeouts
│   └── driver/
│       ├── base_driver.py        # Abstract driver contract
│       ├── android_driver.py     # Android / Chrome implementation
│       └── driver_manager.py     # Driver factory & lifecycle
├── pages/
│   ├── home_page.py
│   └── search_results_page.py
├── screenplay/
│   ├── actors.py
│   └── tasks/                    # navigate.py, search.py, verify.py, task.py
├── tests/
│   ├── e2e/
│   │   └── test_search_functionality.py
│   ├── test_driver.py            # Smoke test for the driver/session
│   └── test_data/
│       └── search_test_data.yml
├── utils/
│   ├── data_provider.py          # YAML loader
│   └── logger.py                 # Console + file logging
├── conftest.py                   # Fixtures: config, driver, test data
├── Makefile
└── pyproject.toml
```

## Getting Started

### Prerequisites

- **Python** 3.8+
- **Node.js** `^20.19.0 || ^22.12.0 || >=24.0.0` (required by [Appium 3](https://appium.io/docs/en/3.0/quickstart/requirements/))
- **Java JDK** 8+
- **Android Studio** with the Android SDK and emulator
- **Make**

> **Why Make?** Make isn't required: the tests are plain pytest (`pytest tests/e2e`) and only need a running Appium server and a connected device. The `Makefile` turns the setup into one-line commands. It checks tool versions, picks the right emulator image for your CPU (ARM64 on Apple Silicon), starts Appium and the emulator in the background, and checks that the device is ready before running tests.

### Quick Start

```bash
# omit if already cloned
git clone https://github.com/AlejandroAreiza/mobile-browser-taf-appium.git
cd mobile-browser-taf-appium
```

```bash
# Verify all requirements are installed (shows required versions, then runs every environment check):
make verify-requirements
make verify-all

# Install project dependencies (.venv):
make install

# Install Appium + UiAutomator2 driver:
make install-appium-prereqs

# Create Android emulator (Pixel C, API 35):
make create-avd

# Start Appium (with chromedriver auto-download) and the emulator (add HEADLESS=true for background mode):
make start-appium AUTODOWNLOAD_CHROME=true
make start-emulator

# Run tests
make run-tests

# Get Test Results (HTML report)
make show-test-report
```

> Use **API 35 or newer**. On API 34, Appium selectors have been observed to hang during element lookup.

### More Run Options

Run a single test, or several with a `-k` expression:

```bash
make run-tests TestName=test_verify_driver
make run-tests TestName="test_verify_driver or test_search"
```

Shut down afterwards:

```bash
make stop-emulator
make stop-appium
```

Run `make help` to list every available command.

## Configuration

`config/configurations.yml`:

```yaml
appium:
  server_url: "http://localhost:4723"
  capabilities:
    platformName: "Android"
    automationName: "UiAutomator2"
    browserName: "Chrome"            # chromedriver launches Chrome directly in the web context
    deviceName: "TestTablet"         # see: adb devices
    chromedriverAutodownload: true   # needs: make start-appium AUTODOWNLOAD_CHROME=true
    autoGrantPermissions: true
    newCommandTimeout: 120
    "goog:chromeOptions":
      args:
        - "--disable-fre"
        - "--no-first-run"
        - "--no-default-browser-check"
        - "--disable-notifications"

web:
  base_url: "https://www.tuimusement.com/uk/"

timeouts:
  implicit: 0      # keep 0, because the framework uses explicit/fluent waits only
  explicit: 10
  page_load: 30
```

### Test Data

Search terms live in `tests/test_data/search_test_data.yml`. Each entry becomes its own test case:

```yaml
destinations:
  - "Colosseum"
```

## Reports & Logs

| Output | Location |
| --- | --- |
| HTML report | `reports/report.html` |
| Run logs | `logs/test_execution_<timestamp>.log` |
| Console | live progress via pytest-sugar |

## Code Quality

```bash
make format       # Black
make lint         # Ruff
make type-check   # MyPy
```


## Future Improvements

Ideas to enhance the test automation framework:

### 1. iOS Safari Driver

- Implement `IOSDriver` against the `BaseDriver` contract (XCUITest + Safari)
- Platform-specific capabilities in `configurations.yml`, with an unchanged Screenplay and page-object layer

### 2. Failure Screenshots in Reports

- Capture a screenshot (and page source) automatically when a test fails
- Embed them in the HTML report next to the failing test for faster triage

### 3. CI Pipeline

- Run the suite on every push with a headless emulator (`make start-emulator HEADLESS=true`)
- Publish the HTML report and run logs as build artifacts

### 4. Parallel Execution

- Run tests across several emulators/devices at once (e.g. `pytest-xdist` with one device per worker)
- Assign devices and Appium ports per worker to keep sessions isolated

### 5. Cloud Device Execution

- Add a BrowserStack (or similar) target to run on real devices and other Chrome versions
- Select local or cloud execution with a single flag, keeping credentials in a `.env` file

### 6. Docker Integration

- Containerize Appium, the Android emulator and dependencies with Docker Compose
- Enable consistent, reproducible execution locally and in CI

## Author

**Alejandro Areiza**
Senior SDET

🌌 Code Explorer | 🚀 Tech Innovator | 🧠 Problem Solver. I'm Alex, a passionate Engineer on a mission to turn dreams into reality through code.

[https://github.com/AlejandroAreiza](https://github.com/AlejandroAreiza)