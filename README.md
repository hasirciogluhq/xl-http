# xl-http

HTTP types and HTTP/1.1, HTTP/2 and HTTP/3 connections for [xlang](https://github.com/hasirciogluhq/xlang). The package
opens no socket and needs only the standard library. HTTP/1.1 and HTTP/2 run over any byte stream; HTTP/3 runs over a QUIC
connection that you provide.

```
xl pkg install github.com/hasirciogluhq/xl-http
```

## The stream

You give a connection something that reads and writes:

```xl
export interface ByteStream {
    fn read(self, into: *String, max: usize) -> Result<usize, i32>     // Ok(0): the end
    fn write(self, data: str) -> Result<usize, i32>                    // may take less than all
}
```

The `Err` is your own code, such as a timeout; it comes back as `HttpError.Io(code)`. Timeouts belong to the stream.
The connection borrows the stream, so the stream must live at least as long.

## Client

```xl
local client = ClientConnection(stream)
local request = Request(Method.Post, "/items")
request.headers.add("Host", "example.com")
local response = client.send(&request, "hello")?
local body = client.readAll(65536)?
```

For a body in pieces: `start(&request, size)`, `write`, `finish`, `readResponse`, then `read` until it gives 0.

## Server

```xl
local server = ServerConnection(stream)
while server.isReusable() {
    local next = server.readRequest()?
    if next.isNone() { break }
    local body = server.readAll(65536)?
    server.respond(&Response(200), &body)?
}
```

For a body in pieces: `read`, then `start(&response, size)`, `write`, `finish`. When a request cannot be read, `refuse`
sends the status that fits the error.

## Upgrade

A server grants an upgrade by answering 101 with an `Upgrade` field; any other answer refuses and the connection goes on.
On both ends `upgrade()` then gives an `Upgraded` stream once. It first returns the bytes that were already received, then
reads and writes the raw stream. The same holds after a 2xx answer to `CONNECT`.

## HTTP/2

The caller decides that HTTP/2 is spoken (ALPN `h2`, or prior knowledge without TLS) and gives the connection the stream. One
connection carries many streams: `next` reads and gives events, the other calls send.

```xl
local server = Http2Connection(stream, Http2Role.Server)
while true {
    local event = server.next()?
    if event.isNone() { break }
    switch event.unwrap() {
        case H2Event.Request(id) { local request = server.takeRequest(id).unwrap() }
        case H2Event.Body(id) { while server.read(id, &body, 16384)? > 0 { } }
        case H2Event.End(id) {
            server.respond(id, &Response(200), false)?
            server.send(id, "done", true)?
        }
        default { }
    }
}
```

A client calls `request(&request, end)` for a stream number, then `send`, and reads the same events with `takeResponse`.
`shutdown` stops new streams and lets the open ones finish. Set `limits` before the first call.

### Extended CONNECT (RFC 8441)

This is how WebSocket runs on HTTP/2. The server sets `limits.connectProtocol` and reads the protocol in
`request.protocol`. The client sends a request with `Method.Connect` and `request.protocol` set, once
`allowsConnectProtocol()` is true. After a 2xx answer, `h2Tunnel(&connection, id)` gives both ends a `ByteStream`, as
`Upgraded` does in HTTP/1.1. A server calls `respond(id, &response, false)` first; a client calls `takeResponse(id)` first.

`Url.parse` takes `http` and `https` only. A WebSocket client maps `ws` to `http` and `wss` to `https` before parsing, then
sets the protocol:

```xl
local url = Url.parse("https://example.com/chat")?          // for wss://example.com/chat
local request = Request.forUrl(Method.Connect, &url)
request.protocol.append("websocket")
request.headers.add("sec-websocket-version", "13")
local id = client.request(&request, false)?
```

## HTTP/3

xl-http has no QUIC. Implement `QuicConnection` over one (ALPN `h3`):

```xl
export interface QuicConnection {
    fn next(self) -> Result<Option<QuicEvent>, i32>                          // Readable, Writable, Reset, Stopped, Closed
    fn open(self, bidirectional: bool) -> Result<u64, i32>
    fn read(self, stream: u64, into: *String, max: usize) -> Result<QuicRead, i32>     // a count and `fin`
    fn write(self, stream: u64, data: str, fin: bool) -> Result<usize, i32>   // may take less
    fn reset(self, stream: u64, code: u64) -> Result<bool, i32>               // RESET_STREAM
    fn stopSending(self, stream: u64, code: u64) -> Result<bool, i32>
    fn close(self, code: u64, reason: str) -> Result<bool, i32>
}
```

`Http3Connection` is then used like `Http2Connection`: `next` gives events, `request` or `takeRequest`, `respond`, `send`,
`read`. Stream numbers are `u64`. Body bytes stay in QUIC until `read`, so call it until it gives 0 after a `Body` event.
`h3Tunnel` is the `ByteStream` of an extended CONNECT (RFC 9220).

## Helpers

Byte ranges, conditional requests, content negotiation, `Cache-Control`, HTTP dates and URLs.

## Modules

Import from the package root only; `src/index.xl` is the facade.

| Path in `src` | Holds |
| --- | --- |
| `method`, `status`, `headers`, `message`, `url`, `date`, `error` | types shared by all versions |
| `text` | the grammar of tokens, values, lists and numbers |
| `stream` | `ByteStream`, the receive buffer and `Upgraded` |
| `h1/parse`, `h1/framing`, `h1/write` | HTTP/1.1 reading and writing of heads, without I/O |
| `h1/read`, `h1/send` | heads and bodies from and to a stream |
| `h1/client`, `h1/server` | the two connections |
| `fields` | messages as the field lists of HTTP/2 and HTTP/3 |
| `coding/` | integers, the Huffman code and the field table that header compression shares |
| `h2/frame`, `h2/hpack/`, `h3/frame`, `h3/qpack/` | frames, HPACK and QPACK, without I/O |
| `h2/connection`, `h2/state`, `h2/tunnel` | the HTTP/2 connection, its streams, and one stream as a `ByteStream` |
| `h3/quic`, `h3/connection`, `h3/state`, `h3/tunnel` | what HTTP/3 needs from QUIC, and the same three for HTTP/3 |
| `semantics/` | range, conditional, negotiation, cache |

## More

- [Examples](examples/): a server and a client over blocking sockets
- [Security](docs/security.md)
- [Conformance](docs/conformance.md)

## Development

`test/run.sh` runs the tests at `-O0`, `-O2` and `-O3`, builds a program that depends on the package and builds the
examples. `xl run -O3 bench/h1.xl` measures the hot paths.

## License

See [LICENSE](LICENSE).
