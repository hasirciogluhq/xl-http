# xl-http

HTTP types and HTTP/1.1, HTTP/2 and HTTP/3 connections for [xlang](https://github.com/hasirciogluhq/xlang). The package
opens no socket and needs only the standard library and [xl-compress](https://github.com/hasirciogluhq/xl-compress).
HTTP/1.1 and HTTP/2 run over any byte stream; HTTP/3 runs over a QUIC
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

A response gets a `Date` field unless it has one or `sendDate` is false; the clock is read for it. A server that keeps the
time itself gives its own string, which it keeps current: `server.useDate(&date)`, with `date = httpDate(seconds)`.
HTTP/2 and HTTP/3 connections write no `Date`.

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

### Limits of a server

- `limits.maxUnread` bounds the received and unread bytes of all streams together (at least 65535). Each stream gets a small
  share at once, `maxUnread / (2 * maxStreams)`, and more, up to `limits.window`, while it is read, so streams nobody reads
  do not block the others. It takes the place of `limits.connectionWindow`, which is the bound without it. A share under
  16 KiB makes uploads slow, and a peer that sends without looking at the window is reset: 4 MiB suits 100 streams.
- A request you turn away because your own handlers are busy is `refuse(id)`, not `reset`: it counts toward `maxResets`.
- `queued(id)` is what `send` has not been able to put out, and `sendRoom(id)` what it still takes.

### One stream as a `ByteStream`

| Program | Use |
| --- | --- |
| The tunnel is the only thing going on: one thread, one stream at a time | `h2Tunnel`: its `read` and `write` drive the connection |
| A server or client with many streams at once, one task per stream | `h2Channel`: it reads nothing and waits for the task that owns the connection |

The owner of a connection with channels runs this loop, and `StreamWait.wait` of a channel returns after the next turn:

```xl
while connection.step()? {                  // one frame
    while true {
        local event = connection.poll()     // Option<H2Event>, nothing is read
        if event.isNone() { break }
        handle(event.unwrap())
    }
    wakeTheChannels()                       // after every frame: a window opens without an event
}
```

All of it runs on the thread of the connection, and the `write` of its `ByteStream` must only queue the bytes.

### Extended CONNECT (RFC 8441)

This is how WebSocket runs on HTTP/2. The server sets `limits.connectProtocol` and reads the protocol in
`request.protocol`. The client sends a request with `Method.Connect` and `request.protocol` set, once
`allowsConnectProtocol()` is true. After a 2xx answer, `h2Tunnel(&connection, id)` (or `h2Channel`) gives a `ByteStream`, as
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

**HTTP/3 needs a QUIC transport that you bring; xl-http has none. It has only run against the in-memory fake of its own
tests, never against a QUIC library or another HTTP/3 implementation, and the `QuicConnection` interface may still change.**

Implement `QuicConnection` over your QUIC (ALPN `h3`). Reporting `Readable` once for new data is enough:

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
`h3Tunnel` is the `ByteStream` of an extended CONNECT (RFC 9220). One call reads a bounded amount from each stream; when more
waits and QUIC has no event, `next` gives `H3Event.Busy`, and calling it again goes on.

## Content coding (gzip, deflate)

The connections give bodies as they were sent. Decoding and coding are calls of their own, the same for every HTTP version,
on [xl-compress](https://github.com/hasirciogluhq/xl-compress).

Receiving, after the head (`decodeRequest(&request)` on a server):

```xl
local decoder = decodeResponse(&request.method, &response)?        // Option<ContentDecoder>
// for each piece of the body that was read:
decoder.push(&piece)?
while decoder.read(&out, 16384)? > 0 { use(&out)  out.clear() }
// when the body has ended:
decoder.finish()?                                                  // a body cut short is an error
```

- `gzip`, `x-gzip` and `deflate` (with or without the zlib frame) are undone, up to three of them, the last applied first.
  A coding that is not known stays in `Content-Encoding`, with those applied before it, and the bytes stay coded.
- As in reqwest, a body that is decoded loses `Content-Encoding` and `Content-Length`: they described the coded bytes.
- HEAD, 204, 304, 206 and CONNECT are not decoded. A body of no bytes is an empty body.
- The decoded size is limited, to 64 MiB unless you name a limit: `DecodedTooLarge`. Corrupt or cut data, and coded input
  that goes on without output, are `BadContent`. `decoder.maxCoded` bounds the coded bytes; set it to your body limit.

Sending from a server:

```xl
local coding = encodingFor(&request, &response, Option.Some(length))    // changes the fields of `response`
// Some: make or reset a ContentEncoder, then write, flush and finish; send what they append. None: send the body as it is.
```

`encodingFor` follows `Accept-Encoding` with q-values, `*` and `identity`, sets `Content-Encoding` and `Vary`, removes
`Content-Length`, weakens a strong `ETag`, and leaves alone HEAD, 1xx, 204, 206, 304, bodies under 1 KiB, coded bodies and
`Cache-Control: no-transform`. `flush` puts out what was written, as server-sent events need. An encoder takes about
400 KiB: keep it and `reset` it. A client asks with `Accept-Encoding: ACCEPT_ENCODING`. Which media types to code, and
whether a response may be coded at all (see BREACH in [docs/security.md](docs/security.md)), are yours to decide.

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
| `content/` | `Content-Encoding`: the decoder, the choice and the encoder, for every version |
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
examples. `xl run -O3 bench/h1.xl` measures the hot paths and `xl run -O2 bench/alloc.xl` counts the allocations of a
request.

## License

See [LICENSE](LICENSE).
