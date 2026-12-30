# Read AthleteAce from a terminal

The AthleteAce terminal connects over [Terminalwire v2](https://terminalwire.com/docs/client/installation)
with a read-only Rizz Wire grant (`athleteace:statements:read`). It counts public
catalog records, searches figures by name, and checks the review status of
statements submitted by the connected Wire. It cannot submit statements or alter
any records.

## Connect a terminal

Install a Terminalwire v2 client so `terminalwire-exec` is on your `PATH`. The
checked-in `bin/athleteace-terminal` connects to local puma-dev. For staging,
save these two lines as an executable named `athleteace-terminal` in a separate
directory:

```yaml
#!/usr/bin/env terminalwire-exec
url: "wss://build.athleteace.win/mcp/terminal"
```

Run the launcher and allow per-server session storage and browser launch:

```sh
./athleteace-terminal login
./athleteace-terminal whoami
./athleteace-terminal catalog
```

Choose a Wire in Rizz and approve `athleteace:statements:read`. Run `whoami`
within five minutes of browser approval to complete sign-in. Each command
rechecks Rizz and the linked Ace account. Use `./athleteace-terminal logout` to
revoke the connection and clear the encrypted terminal session.

## Commands

| Command | Result |
| --- | --- |
| `login` | Opens Rizz in the browser to approve a read-only Wire |
| `whoami` | Returns the server `resource`, Wire label, and active scope |
| `logout` | Revokes the token in Rizz and clears the terminal session |
| `catalog` | Counts figures, teams, sports, and approved statements |
| `figures QUERY [--limit=25]` | Searches figures by name (up to 100 matches) |
| `status STATEMENT_CODE` | Returns moderation status and revision for a statement submitted by this Wire |

## Rollout checks

1. Confirm `/mcp/terminal/client.json` returns JSON on the canonical HTTPS host
   without requiring a browser session, and that `/mcp/terminal/callback` is
   reachable from the browser.
2. Confirm HTTP `GET /mcp/terminal` returns `426 Upgrade Required`, and that
   `./athleteace-terminal help` connects over WebSocket.
3. After browser approval, confirm `whoami`, `catalog`, and `figures` succeed
   and that `logout` revokes the token and clears the session.
