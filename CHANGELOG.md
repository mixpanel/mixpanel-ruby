# Changelog

## [v3.6.0](https://github.com/mixpanel/mixpanel-ruby/tree/v3.6.0) (2026-12-01)

### Features
- hierarchical groups support ([#176](https://github.com/mixpanel/mixpanel-ruby/pull/176))

[Full Changelog](https://github.com/mixpanel/mixpanel-ruby/compare/v3.5.0...v3.6.0)

## [v3.5.0](https://github.com/mixpanel/mixpanel-ruby/tree/v3.5.0) (2026-11-23)

### Features
- tag OpenFeature exposures with $openfeature_provider (SDK-448) ([#181](https://github.com/mixpanel/mixpanel-ruby/pull/181))

### Fixes
- surface failed imports instead of failing silently (SDK-395) ([#177](https://github.com/mixpanel/mixpanel-ruby/pull/177))
- bump json-logic-rb minimum to 0.3 ([#175](https://github.com/mixpanel/mixpanel-ruby/pull/175))

### Chores
- explain which credential import needs (SDK-388) ([#179](https://github.com/mixpanel/mixpanel-ruby/pull/179))

[Full Changelog](https://github.com/mixpanel/mixpanel-ruby/compare/v3.4.0...v3.5.0)

## [v3.4.0](https://github.com/mixpanel/mixpanel-ruby/tree/v3.4.0) (2026-09-01)

### Features
- Implement semver and date custom ops for flags runtime props ([#171](https://github.com/mixpanel/mixpanel-ruby/pull/171))

[Full Changelog](https://github.com/mixpanel/mixpanel-ruby/compare/v3.3.0...v3.4.0)

## [v3.3.0](https://github.com/mixpanel/mixpanel-ruby/tree/v3.3.0) (2026-07-24)

### Fixes
- allow capability to offload reportExposure to async thread (SDK-80) ([#157](https://github.com/mixpanel/mixpanel-ruby/pull/157))
- surface dropped exposure when distinct_id missing from context ([#154](https://github.com/mixpanel/mixpanel-ruby/pull/154))
- distinguish fallback reasons + forward backend error message (SDK-79, SDK-83) ([#153](https://github.com/mixpanel/mixpanel-ruby/pull/153))

[Full Changelog](https://github.com/mixpanel/mixpanel-ruby/compare/v3.2.0...v3.3.0)

## [v3.2.0](https://github.com/mixpanel/mixpanel-ruby/tree/v3.2.0) (2026-07-10)

### Features
- add service account support ([#152](https://github.com/mixpanel/mixpanel-ruby/pull/152))

### Fixes
- Make local-flags polling loop shutdown promptly ([#149](https://github.com/mixpanel/mixpanel-ruby/pull/149))

[Full Changelog](https://github.com/mixpanel/mixpanel-ruby/compare/v3.1.0...v3.2.0)

## [Unreleased]

### Added

- Service account authentication support via `ServiceAccountCredentials` class
- `Tracker.new()`, `Events.new()`, `Consumer.new()`, and `BufferedConsumer.new()` now accept `credentials:` parameter
- Credentials are passed to feature flags providers (local and remote) for authenticated API access
- Authentication validation: `import()` now raises `ArgumentError` when called without either `api_key` or `credentials`
- Comprehensive test coverage for credential handling and security in `spec/mixpanel-ruby/credentials_spec.rb` and `spec/mixpanel-ruby/credentials_security_spec.rb`

### Changed

- When using service account credentials, pass `nil` as the first parameter to `import()`: `tracker.import(nil, distinct_id, event, properties)` instead of passing an API key
- Credentials are stored as instance variables and used only for HTTP Basic Auth headers, never serialized to JSON payloads

## [v3.1.0](https://github.com/mixpanel/mixpanel-ruby/tree/v3.1.0) (2026-05-13)

Initial entry for the standardized release process. See `Readme.rdoc` for prior version history.
