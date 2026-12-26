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

## Other documents

| Document | Status |
| --- | --- |
| RFC 9111 caching | partial: `Cache-Control` is read (`directivesAreReadWithoutCase`, semantics/cache); no cache, `Age` or freshness |
| RFC 9113 HTTP/2, RFC 7541 HPACK | not done |
| RFC 9114 HTTP/3, RFC 9204 QPACK | not done |
| RFC 8441 and RFC 9220 extended CONNECT | not done |
| RFC 9218 priorities | not done |
