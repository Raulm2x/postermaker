from postermaker.updater.github_backend import select_linux_asset


def test_select_linux_asset_ignores_blood_and_windows_assets() -> None:
    assets = [
        {"name": "postermaker-gui-windows-x86_64.zip", "browser_download_url": "https://example.test/gui-win.zip"},
        {"name": "postermaker-blood-linux-x86_64.tar.zst", "browser_download_url": "https://example.test/blood.tar.zst"},
        {"name": "PosterMaker-0.4.0-x86_64.AppImage", "browser_download_url": "https://example.test/app.AppImage"},
        {"name": "postermaker-gui-linux-x86_64.tar.zst", "browser_download_url": "https://example.test/gui.tar.zst"},
        {"name": "postermaker-linux-x86_64.tar.gz", "browser_download_url": "https://example.test/python.tar.gz"},
    ]
    assert select_linux_asset(assets) == (
        "postermaker-linux-x86_64.tar.gz",
        "https://example.test/python.tar.gz",
    )


def test_select_linux_asset_returns_none_without_python_asset() -> None:
    assets = [
        {"name": "postermaker-gui-windows-x86_64.zip", "browser_download_url": "https://example.test/gui-win.zip"},
        {"name": "postermaker-blood-linux-x86_64.tar.zst", "browser_download_url": "https://example.test/blood.tar.zst"},
    ]
    assert select_linux_asset(assets) is None
