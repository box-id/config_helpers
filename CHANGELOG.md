# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.2.0] - Unreleased

### Added

- Types `as: :pos_integer` and `as: :non_neg_integer`, which work like `:integer` but raise an `ArgumentError` for
  values below 1 or 0, respectively. Default values are validated, too.

### Fixed

- `nil` is no longer cast. Previously, `get_env` crashed with a `FunctionClauseError` if a cast to integer or boolean
  was configured or inferred and the variable was disabled using `DISABLED_<key>` or its default was `nil`.

## [1.1.0] - 2025-05-14

### Added

- Setting `DISABLED_<key>` to a truthy value makes `get_env` return `nil` for `<key>`, even if the variable is set or
  would otherwise be required.

## [1.0.0] - 2023-03-14

Initial release.

### Added

- `get_env` to read environment variables in `runtime.exs`, with defaults for all or individual environments
  (including `:non_prod` for `:dev` and `:test`). Raises `ConfigHelpers.EnvError` if a variable is not set and has no
  default for the current environment.
- Casting to `:integer` and `:boolean`, either using `as:` or inferred from the type of the default value.
- `allow_empty:` option to accept empty environment variables, which count as not set by default.

[1.2.0]: https://github.com/box-id/config_helpers/compare/e350f52...main
[1.1.0]: https://hex.pm/packages/config_helpers/1.1.0
[1.0.0]: https://hex.pm/packages/config_helpers/1.0.0
