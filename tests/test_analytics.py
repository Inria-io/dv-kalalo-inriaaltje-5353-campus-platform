from unittest.mock import Mock

import clickhouse_connect

from app.analytics import Analytics


def test_clickhouse_decodes_dsn_password(monkeypatch):
    get_client = Mock()
    monkeypatch.setattr(clickhouse_connect, "get_client", get_client)
    dsn = "clickhouse://analytics:example%21%40%25@clickhouse:8123/campus"

    analytics = Analytics(dsn, "Club Budgets")

    assert analytics.enabled
    get_client.assert_called_once_with(dsn=dsn, username="analytics", password="example!@%")
