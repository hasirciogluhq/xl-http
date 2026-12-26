# xl-http

HTTP types and HTTP/1.1 connections for [xlang](https://github.com/hasirciogluhq/xlang), over any byte stream. The package
opens no socket and needs only the standard library. HTTP/2 and HTTP/3 are not implemented yet.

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
