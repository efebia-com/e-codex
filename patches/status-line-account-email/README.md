# Account email in the status line

Select `account-email` in `/statusline` or add it to the list of items in
`config.toml`. For example, to put it after the version, use

```toml
[tui]
status_line = ["codex-version", "account-email"]
```

Both the default and compact styles use the email that the connected server
supplies for the signed-in ChatGPT account. The field updates when the account
changes. It is omitted for API keys and while the email is unavailable.
The address is visible to anyone who can see the terminal.

Run `cargo test -p codex-tui status_line` from `codex-rs`.
