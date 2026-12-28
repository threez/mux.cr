# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-12-28

### Added

- `HTTP::Request#route_pattern` returns the path of the matched route as it was
  registered, e.g. `/users/:id`, or `nil` if no route matched. Handlers in front
  of the router can use it to label metrics, logs and traces.

## [0.1.4] - 2026-12-27

### Security

- A request such as `GE t/admin HTTP/1.1` was routed to the handler of
  `GET /admin`, although its path is `t/admin`. That could bypass handlers in front
  of the router which check the path. Paths without a leading slash (other than
  `*`) are no longer matched.

## [0.1.1] - 2026-10-11

### Changed

- Upgraded `ameba` dev dependency from `~> 1.0.0` to `~> 1.7.0` and fixed all
  resulting lint violations.
- Standardized CI: split `.github/workflows/ci.yml` into separate `lint` and
  `test` jobs, bumped `actions/checkout` to `v4`, and added shard caching.
- Updated `.github/workflows/pages.yml` to `actions/upload-pages-artifact@v3`
  and `actions/deploy-pages@v4`.
- Added `version`, `tag`, `fmtcheck`, and `clean` targets to the `Makefile` to
  support the standard release process.
