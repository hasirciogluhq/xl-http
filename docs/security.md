# Security

What xl-http does against known attacks on HTTP, and the test that shows it. The list holds the attacks that were looked up;
it does not cover every advisory. Attacks on QUIC itself are for the QUIC transport of the caller.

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

## HTTP/2 and HPACK

| Attack or advisory | Applies | Defence | Test (file in `src`) |
| --- | --- | --- | --- |
| Rapid reset (CVE-2023-44487) | yes | streams that end in a reset are counted; past `maxResets` the connection ends with `ENHANCE_YOUR_CALM` | `rapidResetEndsTheConnection` (h2/connection) |
| MadeYouReset (CVE-2025-8671) | yes | resets this end is made to send count the same way | `resetsTheServerIsMadeToSendEndTheConnection` (h2/connection) |
| CONTINUATION flood (CVE-2024-27316, CVE-2023-45288) | yes | at most 32 CONTINUATION frames and `maxHeaderList` bytes to a block | `anEndlessHeaderBlockEndsTheConnection` (h2/connection) |
| HPACK bomb (CVE-2016-6581) and uncounted cookie bytes (CVE-2026-47774) | yes | every decoded field counts toward `maxHeaderList`, repeated table references included, before cookies are joined | `aHeaderListOverTheLimitEndsTheConnection` (h2/connection), `aListOverItsLimitStops` (h2/hpack/codec) |
| Refused requests opened again and again | yes | streams over `maxStreams`, and those given to `refuse`, count toward `maxResets` | `refusalsAreCountedByTheConnection` (h2/connection) |
| Uploads that nobody reads filling the memory | yes | unread bytes stay within `connectionWindow`, or within `maxUnread` without one stream starving another | `unreadBytesStayWithinTheBudgetAndNoStreamStarves` (h2/connection) |
| Responses that pile up for a peer that does not take them (CVE-2019-9517) | yes | `maxStreams`, `maxHeaderList` per stream, and `maxQueued` for all streams together | `whatWaitsForClosedWindowsIsBoundedOverAllStreams`, `streamsOverTheLimitAreRefused` (h2/connection) |
| Ping, settings, empty frame and priority floods (CVE-2019-9512, 9515, 9518) | yes | at most `maxIdleFrames` frames in a row that carry nothing; replies are written before the next frame is read | `floodsOfEmptyFramesEndTheConnection` (h2/connection) |
| Empty header names (CVE-2019-9516) | yes | a name must be a token | `aMalformedRequestIsRefused` (fields) |
| Priority tree churn (CVE-2019-9513) | no | there is no priority tree | |
| Data dribble (CVE-2019-9511) | partly | what waits is bounded by `maxQueued`; small windows still cost many small frames | `whatWaitsForClosedWindowsIsBoundedOverAllStreams` (h2/connection) |
| Window overflow | yes | `FLOW_CONTROL_ERROR` | `windowsDoNotOverflow` (h2/connection) |
| Frames against the stream state | yes | connection or stream error; frames for a stream the peer reset are not dropped silently | `framesAgainstTheStreamStateEndTheConnection`, `framesOnAClosedStreamAreNotSilentlyDropped` (h2/connection) |
| Smuggling into HTTP/1.1 by CR, LF, NUL, upper case, connection fields or a second `Host` | yes | the request is malformed and its stream reset | `aMalformedRequestIsRefused` (fields) |
| A body that differs from `content-length` | yes | the stream is reset | `aBodyThatDiffersFromItsLengthResetsTheStream` (h2/connection) |
| Server push | yes | disabled in the settings; a `PUSH_PROMISE` ends the connection; a server sends none | `pushIsRefused` (h2/connection) |
| Secrets learned from header compression | yes | `authorization`, `cookie` and their kin are never put in the table | `aSensitiveFieldEntersNoTable` (h2/hpack/codec) |

A stream that stalls without a frame is not noticed: put a timeout on the stream and `reset` what waits too long.

## HTTP/3 and QPACK

| Attack or advisory | Applies | Defence | Test (file in `src`) |
| --- | --- | --- | --- |
| Unlimited or leaked blocked streams (CVE-2026-48748, CVE-2026-142453) | yes | at most `blockedStreams`, also when it is 0; an abandoned stream frees its place | `moreBlockedStreamsThanAllowedEndTheConnection`, `anAbandonedStreamGivesItsBlockedSlotBack` (h3/connection) |
| Encoder stream that grows the buffer (CVE-2026-100662) | yes | a string longer than the table could hold is refused from its length | `brokenInstructionsAreRefused` (h3/qpack/codec) |
| Endless prefixed integer (CVE-2026-100661) | yes | refused after 11 bytes | `brokenInstructionsAreRefused`, `brokenSectionsAreRefused` (h3/qpack/codec) |
| Field section or trailers that expand (QPACK bomb, CVE-2025-64702, CVE-2026-40898) | yes | heads and trailers count decoded against `maxHeaderList` | `brokenSectionsAreRefused` (h3/qpack/codec), `trailersCountAgainstTheHeadLimit`, `aLargeHeadResetsItsStream` (h3/connection) |
| Huge table capacity asked of the encoder (CVE-2026-147414) | no | the encoder uses no dynamic table | |
| Unbounded unknown or empty frames | yes | at most `maxIdleFrames` in a row; ignored payloads are not kept | `floodsOfIgnoredFramesEndTheConnection` (h3/connection) |
| Many reset requests | yes | past `maxResets` the connection ends with `H3_EXCESSIVE_LOAD` | `manyResetRequestsEndTheConnection` (h3/connection) |
| Second or closed control and QPACK streams | yes | connection error | `eachCriticalStreamComesOnce`, `theControlStreamStartsWithSettingsAndStaysOpen` (h3/connection) |
| Frames on the wrong stream, HTTP/2 frames and settings | yes | connection error | `requestStreamsTakeOnlyTheirFrames`, `badSettingsAreRefused` (h3/connection) |
| Smuggling into HTTP/1.1 by malformed fields | yes | the same checks as HTTP/2 | `aMalformedRequestIsRefused` (fields), `aMalformedOrIncompleteRequestResetsItsStream` (h3/connection) |
| A body that differs from `content-length` | yes | the stream is reset | `aBodyThatDiffersFromItsLengthResetsTheStream` (h3/connection) |
| Bodies piling up for a slow reader | yes | body bytes stay in QUIC until `read` | `aBodyStaysInQuicUntilItIsRead` (h3/connection) |
| Replayed 0-RTT requests | yes, not handled | the caller's QUIC must not accept 0-RTT, or must hand over only requests that are safe to replay | |

## Content coding

Decoding is off until the caller asks for it. The decoder itself is [xl-compress](https://github.com/hasirciogluhq/xl-compress),
which lists its own attacks.

| Attack | Applies | Defence | Test (file in `src/content`) |
| --- | --- | --- | --- |
| Decompression bomb, also through nested codings | yes | each coding decodes to at most the limit, 64 MiB unless the caller names one | `aBombStopsAtTheDecodedLimit` (decode) |
| Many codings on one body | yes | at most three | `onlyAFewCodingsAreUndone` (decode) |
| Endless empty blocks or empty gzip members, which cost time and give nothing | yes | at most 256 KiB of coded input in a row without output, and `maxCoded` in all | `inputThatGivesNoOutputIsCutOff`, `codedInputHasALimitToo` (decode) |
| Cut or changed data taken as whole | yes | `finish` and the checksums | `everyCutAndEveryFlipIsAnError` (decode) |
| Data hidden after the end of the coded body | yes | refused | `bytesAfterTheEndAreRefused` (decode) |
| BREACH (CVE-2013-3587): a secret is guessed from the size of coded responses that also repeat the attacker's input | yes, not handled | a server must not code a response that holds a secret next to text from the request, or must mask the secret or vary it | |

## Semantics helpers

| Attack or advisory | Applies | Defence | Test |
| --- | --- | --- | --- |
| Many or overlapping ranges (CVE-2011-3192) | to a server that serves ranges | the caller sets the most ranges to accept; overlapping ranges are joined | `aBrokenOrGreedyRangeIsIgnored`, `overlappingRangesAreJoined` (semantics/range) |
| Long `Accept`, `Cache-Control` and tag lists | yes | only the first 64 or 256 members are read | `aListSplitsOutsideQuotesOnly` (text) shows the bound |
