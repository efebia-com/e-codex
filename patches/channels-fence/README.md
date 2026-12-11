# channels-fence: input barrier for channel servers

Builds on [`channels-inject`](../channels-inject/README.md).

A host can stop channel input before it captures a thread, with the app-server requests
`thread/channels/fence`, `thread/channels/read` and `thread/channels/release` (experimental).
While the barrier is closed nothing reaches the model; user turns, steering and thread reads
work as usual.

Closing asks every channel server that declares the `channel/fence` experimental capability to
stop accepting input. The server answers the `channel/fence` request `{closed, token}` after it
has emitted every input it accepted before, followed by a marker: a channel notification with
empty content and `meta.fence` set to the token. A marker is never shown to the model. Every
`initialize` carries the current state as `experimental["channel/fence"] = {closed, token}`,
so a server that restarts while the barrier is closed starts closed.

Input that reaches the thread while the barrier is closed is held in order, with a sequence
number. Input already handed to a turn stays in flight until recorded; if the turn does not
record it, it is held too. A read reports the held and in-flight input, each server's
connection and fence state, what still blocks the drain and what may have been lost:
a connection that ended before its marker, input after a marker, or drops since closing.
The barrier is drained when it is closed and nothing blocks it. The host then keeps the held
input and releases it up to a sequence number, or opens the barrier: opening drops the held
input it lists as discarded and delivers the rest in order. Opening an open barrier succeeds,
with no effect, only as a retry of its last opening, so a host whose fence was lost, for
example by a restart, gets an error.

Held input lives in memory: it is lost if the process exits or the thread stops first.

Tests: the `channels-fence` lines of [`patches/tests`](../tests).
