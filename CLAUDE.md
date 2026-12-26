# xl-http

- The module map is in README.md.
- Code MUST NOT import `std/http`, `std/tls`, or a name that the `std` index takes from them.
- Version folders (`h1`, `h2`, `h3`) MUST depend on the shared modules only, never on each other.
- An `@test` function that uses something under `#if test` MUST stand inside that block too.
- A module a test needs MUST be imported so that a build without tests still compiles; `test/consumer` checks it.
- A claim in `docs/security.md` or `docs/conformance.md` MUST name a test that shows it.
- `test/run.sh` MUST pass before a push.
- Commits go to `main`, in the Conventional Commits form.
