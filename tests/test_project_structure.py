import subprocess
from datetime import UTC, datetime
from pathlib import Path

from copier import run_copy


def test_defaults(root_path: str, tmp_path: Path, common_data: dict[str, str]) -> None:
    """Generating with defaults yields the expected files and settings."""
    destination_path = tmp_path / "generated_project"
    run_copy(
        root_path,
        destination_path,
        data=common_data,
        vcs_ref="HEAD",
        defaults=True,
        skip_tasks=True,
        unsafe=True,
    )
    assert (destination_path / "pyproject.toml").exists()
    assert (destination_path / "README.md").exists()
    assert (destination_path / "test_project").exists()
    assert (destination_path / "test_project" / "__init__.py").exists()
    assert (destination_path / ".pre-commit-config.yaml").exists()
    license_text = (destination_path / "LICENSE").read_text()
    assert license_text.startswith("MIT License")
    assert f"Copyright (c) {datetime.now(tz=UTC).year} Gotofritz" in license_text
    assert (destination_path / "tests").exists()

    # assert settings.py exists
    assert (destination_path / "test_project" / "config" / "app_config.py").exists()

    # Check pyproject.toml content for default dependencies
    content = (destination_path / "pyproject.toml").read_text()
    assert "pydantic>=" in content
    assert "pydantic-settings>=" in content

    # Check that CLI dependencies are NOT present by default
    assert "click>=" in content
    assert "rich>=" in content

    # Check that conventional commits dependencies ARE present by default
    assert "commitizen>=" in content

    # Check that strict development dependencies are NOT present by default
    assert "safety>=" in content

    # Check that project scripts section is NOT present by default
    assert "[project.scripts]" in content

    # Check that commitizen config IS present by default
    assert "[tool.commitizen]" in content
    assert "bump_message = " in content
    assert "tag_format = " in content
    assert "update_changelog_on_bump = true" in content
    assert 'version_provider = "pep621"' in content

    # Check that ty is configured
    assert "[tool.ty.environment]" in content
    assert "mypy" not in content

    # Check that changelog URL IS present by default
    assert "changelog = " in content

    # Check that strict pytest options are NOT present by default
    assert "--strict-config" not in content
    assert "--strict-markers" not in content
    assert "--typeguard-packages=" not in content


def test_without_conventional_commits(
    root_path: str, tmp_path: Path, common_data: dict[str, str]
) -> None:
    """Disabling conventional commits drops commitizen config."""
    destination_path = tmp_path / "generated_project"
    data = {
        **common_data,
        "with_conventional_commits": False,
    }
    run_copy(
        root_path,
        destination_path,
        data=data,
        vcs_ref="HEAD",
        defaults=True,
        skip_tasks=True,
        unsafe=True,
    )

    # Check pyproject.toml content for conventional commits disabled
    pyproject_content = (destination_path / "pyproject.toml").read_text()
    assert "commitizen>=" not in pyproject_content
    assert "[tool.commitizen]" not in pyproject_content
    assert "bump_message = " not in pyproject_content
    assert "tag_format = " not in pyproject_content
    assert "update_changelog_on_bump = true" not in pyproject_content
    assert 'version_provider = "pep621"' not in pyproject_content

    # Check that changelog URL is NOT present
    assert "changelog = " not in pyproject_content


def test_with_cli(root_path: str, tmp_path: Path, common_data: dict[str, str]) -> None:
    """Enabling the CLI generates the CLI package and scripts entry."""
    destination_path = tmp_path / "generated_project"
    data = {
        **common_data,
        "cli": True,
    }
    run_copy(
        root_path,
        destination_path,
        data=data,
        vcs_ref="HEAD",
        defaults=True,
        skip_tasks=True,
        unsafe=True,
    )

    assert (destination_path / "pyproject.toml").exists()
    content = (destination_path / "pyproject.toml").read_text()
    assert 'test-project = "test_project.cli.__main__:cli"' in content

    assert (destination_path / "test_project" / "cli").exists()
    assert (destination_path / "test_project" / "cli" / "__main__.py").exists()

    assert (destination_path / "tests" / "cli").exists()

    # Check for CLI dependencies
    assert "click>=" in content
    assert "rich>=" in content

    # Check for project scripts section
    assert "[project.scripts]" in content


def test_makefiles(root_path: str, tmp_path: Path, common_data: dict[str, str]) -> None:
    """A generated project runs its checks through the shared makefiles."""
    destination_path = tmp_path / "generated_project"
    run_copy(
        root_path,
        destination_path,
        data=common_data,
        vcs_ref="HEAD",
        defaults=True,
        skip_tasks=True,
        unsafe=True,
    )

    # The shared makefiles arrive as plain files, the same as this repository's own
    for name in ("common.mk", "python.mk"):
        generated = destination_path / "mk" / name
        assert generated.is_file()
        assert not generated.is_symlink()
        assert not generated.parent.is_symlink()
        assert generated.read_text() == (Path(root_path) / "mk" / name).read_text()

    # make qa checks the package and its tests
    dry_run = subprocess.run(
        ["make", "--dry-run", "qa"],
        cwd=destination_path,
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    assert "ruff check test_project tests" in dry_run
    assert "ruff format --check test_project tests" in dry_run
    assert "ty check test_project tests" in dry_run
    assert "--cov=test_project " in dry_run
    assert "--cov-fail-under=95" in dry_run

    assert "pre-commit run --all-files" in dry_run

    # poethepoet is gone
    assert not (destination_path / ".poe.toml").exists()
    for path in destination_path.rglob("*"):
        if path.is_file():
            assert "poe" not in path.read_text(), path


def test_update_keeps_makefiles(
    root_path: str, tmp_path: Path, common_data: dict[str, str]
) -> None:
    """Copying again leaves the shared makefiles alone: frip updates them."""
    destination_path = tmp_path / "generated_project"
    for _ in range(2):
        run_copy(
            root_path,
            destination_path,
            data=common_data,
            vcs_ref="HEAD",
            defaults=True,
            skip_tasks=True,
            unsafe=True,
            overwrite=True,
        )
        with (destination_path / "mk" / "python.mk").open("a") as makefile:
            makefile.write("# newer version\n")
    assert (destination_path / "mk" / "python.mk").read_text().count("# newer version\n") == 2


def test_shared_github_files(root_path: str, tmp_path: Path, common_data: dict[str, str]) -> None:
    """A new project has the shared CI and template, and copying again keeps its own."""
    destination_path = tmp_path / "generated_project"
    names = (".github/workflows/ci-python.yml", ".github/PULL_REQUEST_TEMPLATE.md")
    for copy in range(2):
        run_copy(
            root_path,
            destination_path,
            data=common_data,
            vcs_ref="HEAD",
            defaults=True,
            skip_tasks=True,
            unsafe=True,
            overwrite=True,
        )
        for name in names:
            generated = destination_path / name
            assert generated.is_file()
            assert not generated.is_symlink()
            expected = (Path(root_path) / name).read_text() + "# newer version\n" * copy
            assert generated.read_text() == expected
            with generated.open("a") as file:
                file.write("# newer version\n")

    # The badges show that workflow, and the coverage the Makefile asks for
    readme = (destination_path / "README.md").read_text()
    assert "actions/workflows/ci-python.yml/badge.svg" in readme
    assert "gotofritz%2Ftest-project%2Fmain%2FMakefile" in readme
    assert "COVERAGE_MIN := 95" in (destination_path / "Makefile").read_text()
