# Security

What xl-http does against known attacks on HTTP/1.1, and the test that shows it. The list holds the attacks that were looked
up; it does not cover every advisory. HTTP/2 and HTTP/3 are not implemented yet.

The package opens no socket and keeps no time. A slow or silent peer is stopped by the stream of the caller: give reads and
writes a timeout and return it as `Err`.

## HTTP/1.1

| Attack or advisory | Applies | Defence | Test (file in `src`) |
| --- | --- | --- | --- |
| CL.TE and TE.CL smuggling | yes | a request with both is refused and the connection closed | `contentLengthWithTransferEncodingIsRefused` (h1/framing), `smugglingRequestsAreAnsweredOnceAndClosed` (h1/server) |
| TE.TE and obfuscated `Transfer-Encoding` (CVE-2019-18277) | yes | `chunked` must be the last and only coding, spelled exactly | `aTransferEncodingThatIsNotPlainChunkedIsRefused` (h1/framing) |
| Two or unreadable lengths, `+` sign, empty value (CVE-2021-32715, CVE-2023-40225) | yes | every value must be the same run of digits, without overflow | `lengthsThatDifferOrAreNoDigitsAreRefused` (h1/framing) |
| Bare LF or CR ends a line (CVE-2023-30589, CVE-2025-22871, CVE-2025-23167) | yes | only CRLF ends a line; a bare CR is a control byte and refused | `brokenChunkingIsRefused` (h1/read), `smugglingRequestsAreAnsweredOnceAndClosed` (h1/server) |
| Line breaks inside chunk extensions (CVE-2021-22960, CVE-2026-114216, CVE-2026-19203) | yes | a chunk line ends in CRLF and its extension holds no control byte | `aChunkThatHidesARequestIsRefused` (h1/server), `aChunkLineIsHexWithAnOptionalExtension` (h1/parse) |
| Blank before the colon, folded lines (CVE-2021-22959, CVE-2025-32094) | yes | refused | `aFieldNameTouchesItsColon` (h1/parse) |
| Empty field name (CVE-2023-25725) | yes | refused, the rest of the head is not dropped | `aFieldNameTouchesItsColon` (h1/parse) |
| Chunk size overflow (CVE-2021-32714) | yes | checked before each digit is added | `aChunkLineIsHexWithAnOptionalExtension` (h1/parse) |
| Chunk extension overhead (CVE-2023-39326) | yes | the bytes of chunk lines beyond what the data justifies are limited by `maxHead` | `longExtensionsOnSmallChunksEnd` (h1/read) |
| Response splitting by CR, LF or NUL in a written value | yes | the writers check every method, target, name, value and reason | `aRequestThatWouldInjectIsRefused`, `aResponseThatWouldSplitIsRefused` (h1/write) |
| A trailer that changes framing or routing | yes | such fields are not written; received trailers are kept apart from the head | `aTrailerCannotChangeTheMessage` (h1/write), `trailersAreKeptApart` (h1/read) |
| Missing, repeated or ambiguous `Host` | yes | 400 | `oneHostAndOnlyOne`, `aHostThatCouldMeanTwoThingsIsRefused` (h1/parse) |
| A `Host` or `CONNECT` target that two readers split differently | yes | one parser: name, IPv4 or bracketed IPv6, port up to 65535; an empty `Host` is refused | `anAuthorityHasOneReading` (text) |
| "100 Continue" written into a response under way | yes | none is sent once a final response started; the body is given up | `noContinueAfterTheFinalResponseStarted` (h1/server), `theWaitForContinueEndsOnce` (h1/client) |
| A huge allocation from an announced `Content-Length` | yes | `readAll` makes room for 64 KiB at first and grows with the bytes | `anAnnouncedLengthDoesNotReserveItsSize` (h1/read) |
| Unread body read as the next message | yes | drained up to `maxDrain`, else the connection closes | `anUnreadBodyIsDrainedOrTheConnectionCloses` (h1/server) |
| Tunnel bytes read as a request after a refused CONNECT | yes | the connection closes | `bytesSentAheadOfARefusedTunnelAreNoRequest` (h1/server) |
| Bytes nobody asked for, read as the next response | yes | the connection is not used again | `bytesThatNoRequestAskedForEndTheConnection` (h1/client) |
| 101 that was not asked for | yes | error | `aSwitchThatWasNotAskedForIsRefused` (h1/client) |
| Endless interim responses | yes | at most 16 | `interimResponsesArePassedOver` (h1/client) |
| Huge heads, many fields, endless lines | yes | `maxLine`, `maxHeaders`, `maxHead` | `eachLimitOfAHeadHolds`, `aLineWithoutEndDoesNotFillTheMemory` (h1/read) |
| Huge bodies | yes | `maxBody` (1 MiB on a server) and the `max` of `readAll` | `aBodyStaysWithinItsLimit`, `readAllStopsAtItsMaximum` (h1/read) |
| Hop-by-hop fields removed by a proxy (CVE-2022-31813) | no | xl-http is not a proxy | |

## Semantics helpers

| Attack or advisory | Applies | Defence | Test |
| --- | --- | --- | --- |
| Many or overlapping ranges (CVE-2011-3192) | to a server that serves ranges | the caller sets the most ranges to accept; overlapping ranges are joined | `aBrokenOrGreedyRangeIsIgnored`, `overlappingRangesAreJoined` (semantics/range) |
| Long `Accept`, `Cache-Control` and tag lists | yes | only the first 64 or 256 members are read | `aListSplitsOutsideQuotesOnly` (text) shows the bound |
