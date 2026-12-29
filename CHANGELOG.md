# Changelog

## [0.6.2](https://github.com/hasirciogluhq/xl-http/compare/v0.6.1...v0.6.2) (2026-12-29)


### Bug Fixes

* **ci:** publish release tags to the package index ([518c7ec](https://github.com/hasirciogluhq/xl-http/commit/518c7ec7e2dec984e60237e6b876aee6ad9b1979))

## [0.6.1](https://github.com/hasirciogluhq/xl-http/compare/v0.6.0...v0.6.1) (2026-12-29)


### Bug Fixes

* use xl-compress v0.1.1 ([#8](https://github.com/hasirciogluhq/xl-http/issues/8)) ([c0d8944](https://github.com/hasirciogluhq/xl-http/commit/c0d8944bf086889835f8bab09dba6e82f24e8a73))

## [0.6.0](https://github.com/hasirciogluhq/xl-http/compare/v0.5.0...v0.6.0) (2026-12-26)


### Features

* let an HTTP/1 server connection use the caller's Date value ([c647594](https://github.com/hasirciogluhq/xl-http/commit/c647594f0e2f4e70022ed2a00fd1027faab494a8))

## [0.5.0](https://github.com/hasirciogluhq/xl-http/compare/v0.4.1...v0.5.0) (2026-12-26)


### Features

* add HTTP/2 channels, a budget for unread bytes, refuse and public stream sizes ([2b70b95](https://github.com/hasirciogluhq/xl-http/commit/2b70b95715b838fed996a936296281604ad5cdb0))

## [0.4.1](https://github.com/hasirciogluhq/xl-http/compare/v0.4.0...v0.4.1) (2026-12-26)


### Bug Fixes

* read HTTP/3 streams to their end and decide finished streams by number ([1f0ad40](https://github.com/hasirciogluhq/xl-http/commit/1f0ad40c64d7b0a616263cd1a41f6de440c89443))

## [0.4.0](https://github.com/hasirciogluhq/xl-http/compare/v0.3.0...v0.4.0) (2026-12-26)


### Features

* decode and encode gzip and deflate content codings on xl-compress ([252eac4](https://github.com/hasirciogluhq/xl-http/commit/252eac45c41ae25d4dd6f27346fd987251dddeee))

## [0.3.0](https://github.com/hasirciogluhq/xl-http/compare/v0.2.0...v0.3.0) (2026-12-26)


### Features

* add HTTP/3 and QPACK over a QUIC connection of the caller ([4173dec](https://github.com/hasirciogluhq/xl-http/commit/4173decb34451f94f8be835b352ae65ef84b13e2))

## [0.2.0](https://github.com/hasirciogluhq/xl-http/compare/v0.1.0...v0.2.0) (2026-12-26)


### Features

* add HTTP/2 client and server connections with extended CONNECT ([f277931](https://github.com/hasirciogluhq/xl-http/commit/f27793167e3d95a00b498c56b72d90d84c6272c6))

## 0.1.0 (2026-12-26)


### Features

* add HPACK with the shared integer and Huffman coding ([7511315](https://github.com/hasirciogluhq/xl-http/commit/751131542c6890abd48fc8ba050b6aed21e0d71a))
* add HTTP types and HTTP/1.1 client and server connections ([04282b0](https://github.com/hasirciogluhq/xl-http/commit/04282b04f1a62c25b2490ee7ac75fd6e185feb7e))
* add range, conditional, negotiation and cache-control helpers ([39ac79d](https://github.com/hasirciogluhq/xl-http/commit/39ac79de5bbcdaf1c9b734588cd12cdb1cb51b4b))


### Bug Fixes

* build as a dependency and return Result from stream read and write ([3a5a7b7](https://github.com/hasirciogluhq/xl-http/commit/3a5a7b71de5ac33c721946641cc85ae894fd95cc))
* no 100 Continue inside a response, strict Host parsing, bounded readAll reserve ([740fc0c](https://github.com/hasirciogluhq/xl-http/commit/740fc0c6311ac80019abc8c799c1864137a0e201))
