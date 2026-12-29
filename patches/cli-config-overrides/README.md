# cli-config-overrides: extension keys in `-c` overrides

Since `rust-v0.177.0`, `codex -c key=value` (and `--config`) accepts only the keys in a frozen list
of legacy configuration fields and stops with "unknown configuration field" for any other key. That
list does not know the keys the extensions add, so they could be set only in `config.toml`.

This patch adds them to the list, so each one can still be set for a single run:

- `mcp_servers.<name>.channel` ([`channels`](../channels/README.md));
- `mcp_servers.<name>.channel_during_turn` ([`channels-inject`](../channels-inject/README.md));
- `mcp_servers.<name>.restart_on_exit` ([`mcp-restart`](../mcp-restart/README.md));
- `tui.show_release_date` ([`session-release-date`](../session-release-date/README.md))
- `tui.status_line_file` ([`status-line-file`](../status-line-file/README.md));
- `tui.status_line_style` ([`status-line-compact`](../status-line-compact/README.md)).

Nothing else changes: the keys keep their meaning and their defaults, and every other key is checked
as upstream does.

Tests: `cargo test -p codex-utils-cli --lib extension_keys_are_accepted_as_overrides`.
