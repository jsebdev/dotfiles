---
name: python-testing
description: Use this skill when writing or reviewing Python tests. Provides pytest best practices for test structure, fixtures, mocking, parametrization, and test organization. Triggers when: (1) Writing new test files, (2) Modifying existing tests, (3) Reviewing test code, (4) Debugging test failures, or (5) Any other Python testing tasks.
---

# Python Testing

Use pytest over unittest. Follow these guidelines for clean, maintainable tests.

> Also apply the `sc-workflow:general-testing-guidelines` skill — it covers language-agnostic naming, structure, and organization rules that govern all test code.

## Core Principles

- Test file pattern: `test_*.py`, `*_tests.py`
- Test function pattern: `def test_*`
- Wrap test functions inside a class when grouping makes sense.
- Imports should always be at the top level of the file unless strictly required.

## Fixtures

Check existing fixtures before creating new ones. Use appropriate scope:

- `function` (default): New instance per test
- `class`: Shared across test class
- `module`: Shared across file
- `session`: Shared across entire test suite

```python
@pytest.fixture(scope="module")
def db_connection():
    conn = create_connection()
    yield conn
    conn.close()
```

## Mocking

Use the mocking tool the project's tests already use, and never add a dependency for it. Patch the name where the code under test looks it up, and let a fixture undo the patch instead of a decorator or a `with` block.

```python
@pytest.fixture
def fetch_forecast(monkeypatch):
    fetch_forecast = Mock(return_value={"temperature": 25})
    monkeypatch.setattr("app.weather.fetch_forecast", fetch_forecast)
    return fetch_forecast

def test_returns_the_forecast_temperature(fetch_forecast):
    assert get_temperature("London") == 25
    fetch_forecast.assert_called_once_with("London")
```

## External Services

Never call external services (APIs, databases, networks). Always mock external dependencies and assert correct calls:

```python
def test_sends_one_email(monkeypatch):
    smtp = Mock()
    monkeypatch.setattr("app.notifications.SMTP", smtp)
    send_notification("user@example.com")
    smtp.return_value.send_message.assert_called_once()
```

## Parametrization

Use `@pytest.mark.parametrize` for multiple test cases:

```python
@pytest.mark.parametrize("input,expected", [
    (0, 0),
    (1, 1),
    (5, 120),
    (-1, ValueError),
])
def test_factorial(input, expected):
    if expected == ValueError:
        with pytest.raises(ValueError):
            factorial(input)
    else:
        assert factorial(input) == expected
```

## Checklist

- [ ] Using pytest
- [ ] Checked for existing reusable fixtures
- [ ] Fixtures have appropriate scope
- [ ] Mocks use the tool the project already has, and no new dependency
- [ ] External services are mocked
- [ ] Mock assertions verify correct calls
- [ ] Parametrized tests for multiple scenarios
- [ ] Test functions are clean and focused

## Example Structure

```python
from unittest.mock import Mock

import pytest

@pytest.fixture
def api_client(monkeypatch):
    api_client = Mock()
    monkeypatch.setattr("app.api.client", api_client)
    return api_client

@pytest.mark.parametrize("status_code,expected", [
    (200, "success"),
    (404, "not_found"),
    (500, "error"),
])
def test_handle_response(api_client, status_code, expected):
    api_client.get.return_value.status_code = status_code

    result = handle_api_response()

    assert result == expected
    api_client.get.assert_called_once()
```
