# Changelog

All notable changes to Repo Health Score will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.0.0] - 2026-11-25

### Added

- Initial release of the Repo Health Score GitHub Action
- Five scoring dimensions: Testing, Documentation, Dependencies, Security, CI/CD
- Visual scorecard in GitHub Actions step summary with progress bars
- Shields.io badge URL generation
- Configurable check selection via `checks` input
- Composite action using bash scripts for portability
- ShellCheck CI for script linting
- Smoke test workflow validating the action runs end-to-end
- Unit tests for `score-docs.sh` scoring script
- Dependabot configuration for GitHub Actions updates
- Issue templates for bug reports and feature requests
- CONTRIBUTING, SECURITY, and LICENSE documentation
