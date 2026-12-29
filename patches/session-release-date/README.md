# Upstream release date in the session header

Enable the date in `config.toml` with

```toml
[tui]
show_release_date = true
```

The session header appends the upstream publication day to the version,
for example `>_ OpenAI Codex (v1.2.3) (09/03/2026)`. When space is tight,
the header drops the date first. The default is off.

Release builds take the UTC date from the upstream GitHub release's
`published_at` and set `CODEX_UPSTREAM_RELEASE_DATE` in `DD/MM/YYYY` format
at compile time. Rebuilds of the same upstream tag keep its original date.
The TUI makes no network requests for the date. Builds without this value
keep the original header.

Run these checks from `codex-rs`.

```sh
cargo test -p codex-tui --lib session_release_date
cargo test -p codex-config --lib session_release_date
cargo test -p codex-core --lib config::schema::tests
```
