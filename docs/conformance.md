# Conformance

Status of each part: done, partial or not done. Tests are in `src`, named with their file.

## RFC 9112, HTTP/1.1

| Section | Status | Test |
| --- | --- | --- |
| 2 message format, empty lines before a request | done | `emptyLinesBeforeARequestAreFew` (h1/read) |
| 3 request line and the four target forms | done | `aRequestLineHasThreeParts`, `theOtherTargetFormsNameAnAuthority` (h1/parse) |
| 3.2 `Host` | done; an empty value is refused, as an `http` URI must have a host; an IP literal other than IPv6 is refused | `oneHostAndOnlyOne` (h1/parse), `anAuthorityHasOneReading` (text) |
| 4 status line | done | `aStatusLineNeedsThreeDigits` (h1/parse) |
| 5 field syntax, obs-fold | done, obs-fold is always refused | `aFieldNameTouchesItsColon` (h1/parse) |
| 6 message body length | done | `aRequestBodyEndsWhereItsFieldsSay`, `aResponseBodyDependsOnTheRequestAndTheStatus` (h1/framing) |
| 6.1 transfer codings | partial: `chunked` only, others are answered 501 | `aTransferEncodingThatIsNotPlainChunkedIsRefused` (h1/framing) |
| 7.1 chunked coding and trailers | done, extensions are checked and dropped | `aChunkedBodyArrivesInAnyPieces`, `trailersAreKeptApart` (h1/read) |
| 8 incomplete messages | done | `aResponseThatEndsEarlyIsAnError` (h1/client), `aRequestThatEndsEarlyIsAnError` (h1/server) |
| 9.3 persistence, HTTP/1.0 keep-alive, pipelining | done; the client sends one request at a time | `pipelinedRequestsAreAnsweredInOrder`, `anOldClientGetsKeepAliveOnlyWhenItAsks` (h1/server) |
| 9.6 tear-down | partial: closing the stream is the caller's job | `theServerOrTheRequestCanEndTheConnection` (h1/client) |

## RFC 9110, semantics

| Section | Status | Test |
| --- | --- | --- |
| 5.6.7 dates, all three forms | done | `allThreeFormsNameTheSameTime` (date) |
| 7.8 `Upgrade` and 101 | done | `anUpgradeHandsTheStreamBack` (h1/client), `anUpgradeGivesTheStreamBack` (h1/server) |
| 8.8.3 entity tags | done | `anEntityTagIsQuoted` (semantics/conditional) |
| 9 methods | done: registered and other tokens, safe and idempotent | `aMethodKeepsItsName` (method) |
| 9.3.6 CONNECT | done | `aTunnelIsOpenAfterASuccessfulConnect` (h1/client) |
| 10.1.1 `Expect: 100-continue` | done | `theBodyWaitsForContinue` (h1/client), `continueIsSentWhenTheBodyIsAskedFor` (h1/server) |
| 11 authentication | not done | |
| 12 content negotiation | done for `Accept`, `Accept-Language`, `Accept-Encoding`, `Accept-Charset`; media type parameters other than `q` are ignored; `Vary` is not done | `theHeaviestOfferWins` (semantics/negotiation) |
| 13 conditional requests | done | `ifMatchNeedsTheStrongTag`, `ifNoneMatchSparesTheBodyOfAGet`, `theDatesCountWhenNoTagIsAsked` (semantics/conditional) |
| 14 range requests | partial: `bytes` ranges and `Content-Range`; no `multipart/byteranges` | `theThreeFormsResolveAgainstTheLength`, `contentRangeIsWrittenAndRead` (semantics/range) |
| 15 status codes | done: reason phrases of the registered codes | `aRegisteredStatusHasItsPhrase` (status) |

## Content coding (RFC 9110 sections 8.4 and 12.5.3)

| Part | Status | Test (file in `src/content`) |
| --- | --- | --- |
| `gzip`, `x-gzip`, `deflate`, `identity`, several codings | done | `theCodingsOfRealEncodersAreUndoneAtEverySplit` (decode) |
| `Accept-Encoding` with q-values, `*`, `identity` | done | `theRequestChoosesTheCoding` (encode) |
| `Vary`, weak `ETag`, `no-transform` | done | `theFieldsFollowTheChoice`, `whatMustNotBeCodedIsLeftAlone` (encode) |
| `br`, `zstd`, `compress` | not done: the body is left coded | `whatIsNotDecodedKeepsItsFields` (decode) |
| Coded `Transfer-Encoding` | not done: refused | |

## RFC 9113, HTTP/2

h2spec 2.6.0 against `examples/h2server.xl`, which sets `maxUnread` to 4 MiB, passes 144 of 146 cases. With a budget that
gives a stream under 16 KiB it also fails the case that sends 16 KiB without looking at the window. The two others expect an
error for a stream that depends
on itself, a rule of RFC 7540 that RFC 9113 no longer has. curl with `--http2-prior-knowledge` works against the same server.
These runs are done by hand, not in CI.

| Section | Status | Test (file in `src`) |
| --- | --- | --- |
| 3.2 to 3.4 start by ALPN or prior knowledge, preface | done; ALPN is the caller's; the old `Upgrade: h2c` is not done | `theConnectionStartsWithThePrefaceAndSettings` (h2/connection) |
| 4 and 6 frames | done | `eachTypeHasItsStreamAndSize`, `paddingStaysInsideThePayload` (h2/frame) |
| 5.1 stream states and multiplexing | done | `streamsAreAnsweredInAnyOrder`, `framesAgainstTheStreamStateEndTheConnection` (h2/connection) |
| 5.2 flow control | done | `aBodyLargerThanTheWindowsArrivesAsItIsRead` (h2/connection) |
| 5.3 priority of RFC 7540 | not done, deprecated | |
| 6.8 GOAWAY and graceful shutdown | done | `shutdownLetsTheStreamsUnderWayFinish`, `streamsTheServerDidNotTakeAreReported` (h2/connection) |
| 8.1 messages, trailers, interim responses, early response | done; a client does not wait for `100 Continue` | `interimTrailersAndHead`, `anEarlyAnswerSurvivesTheReset` (h2/connection) |
| 8.2 and 8.3 fields and pseudo-fields | done | `aMalformedRequestIsRefused`, `aResponseHasOneStatus` (fields) |
| 8.4 server push | disabled and refused | `pushIsRefused` (h2/connection) |
| 8.5 CONNECT | done | `aMalformedRequestIsRefused` (fields) |

## RFC 9114, HTTP/3

Tested against an in-memory fake of QUIC only. No run against another implementation was possible: xl-http has no QUIC.

| Section | Status | Test (file in `src`) |
| --- | --- | --- |
| 3 connection setup | ALPN `h3` and QUIC are the caller's | |
| 4.1 messages, trailers, interim responses, early response | done | `aRequestAndAResponseWithBodies`, `interimTrailersAndHead`, `anEarlyAnswerStopsTheUpload` (h3/connection) |
| 4.2 and 4.3 fields and pseudo-fields | done | `aMalformedRequestIsRefused` (fields) |
| 4.4 CONNECT | done | `aMalformedRequestIsRefused` (fields) |
| 4.6 server push | not done: never allowed, a push is an error | `requestStreamsTakeOnlyTheirFrames`, `eachCriticalStreamComesOnce` (h3/connection) |
| 5.2 GOAWAY | done; one GOAWAY with the next request number | `shutdownRejectsWhatComesLater` (h3/connection) |
| 6 streams | done | `eachCriticalStreamComesOnce`, `anUnknownStreamTypeIsDropped` (h3/connection) |
| 7 frames and settings | done; this end sends no reserved (grease) frames or settings | `theControlStreamStartsWithSettingsAndStaysOpen`, `badSettingsAreRefused`, `requestStreamsTakeOnlyTheirFrames` (h3/connection) |
| 8 error codes | done for the errors in `docs/security.md` | |
| 0-RTT | not done | |

## RFC 9204, QPACK

| Section | Status | Test (file in `src`) |
| --- | --- | --- |
| 3 static and dynamic tables | done | `theStaticTableOfQpackHasItsEnds` (h3/qpack/table), `theExchangesOfAppendixB` (h3/qpack/codec) |
| 4 decoder: instructions, field sections, blocked streams | done, with the exchanges of appendix B | `theExchangesOfAppendixB`, `aCutInstructionWaitsForTheRest` (h3/qpack/codec), `aHeadWaitsForItsQpackInserts` (h3/connection) |
| 4 encoder | partial: static table, literals and Huffman coding only; nothing is inserted | `whatTheEncoderWritesReadsBack` (h3/qpack/codec) |

## RFC 7541, HPACK

| Section | Status | Test |
| --- | --- | --- |
| 5 integers and strings, Huffman code | done | `theExamplesOfTheSpecification` (coding/integer), `theCodeIsCompleteAndMatchesTheTable` (coding/huffman) |
| 2 to 6 tables and representations | done, with the vectors of appendix C.3 to C.6 | `requestsOfAppendixC3`, `requestsOfAppendixC4BothWays`, `responsesOfAppendixC5WithEvictions`, `responsesOfAppendixC6BothWays` (h2/hpack/codec) |

## Other documents

| Document | Status |
| --- | --- |
| RFC 9111 caching | partial: `Cache-Control` is read (`directivesAreReadWithoutCase`, semantics/cache); no cache, `Age` or freshness |
| RFC 8441 extended CONNECT | done: `anExtendedConnectGivesAStreamEachWay`, `anExtendedConnectNeedsTheSetting` (h2) |
| RFC 9218 priorities | partial: in HTTP/2 the `priority` field and `PRIORITY_UPDATE` order what a server sends (`theUrgencyOfAStreamCanBeChanged`, h2/connection); in HTTP/3 they are given to the caller (`theUrgencyOfARequestCanBeChanged`, h3/connection) |
| RFC 9220 extended CONNECT | done: `anExtendedConnectGivesAStreamEachWay` (h3/connection) |
