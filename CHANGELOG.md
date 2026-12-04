# Changelog

## [0.6.1] - 2026-12-05

### Fixed
- **`Subscription.cancel/3` documents `cancel_at_cycle_end` as an integer.**
  Razorpay's schema is `{"type": "integer", "enum": [0, 1]}`. Sending `true` is
  accepted and silently ignored: the call returns 200, the subscription stays
  `active`, and `has_scheduled_changes` stays `false`. Verified against test
  mode with a real authorised subscription — `true` scheduled nothing, `0`
  cancelled immediately. The docs and the example now use `1`/`0`

### Verified against test mode, with a real payment
- Subscription authorised with a test card: `status=active`, `paid_count=1`,
  `payment_method="card"`
- `pause/3` → `paused`
- `resume/3` → `active`
- `cancel/3` with no params → `cancelled`, `ended_at` set
- `pending_update/2` → `BAD_REQUEST_ERROR: No Pending update for this
  subscription`, which is correct when nothing is scheduled

## [0.6.0] - 2026-12-05

### Added
- `RazorpayEx.Plan` — `create/2`, `fetch/2`, `all/2`. A plan is the shape of a
  subscription: how much, how often, for how many cycles
- `RazorpayEx.Subscription` — `create/2`, `fetch/2`, `all/2`, `cancel/3`,
  `edit/3`, `pending_update/2`, `cancel_scheduled_changes/2`, `pause/3`,
  `resume/3`, `delete_offer/3`. Ported from the Ruby SDK's
  `Razorpay::Subscription`, including `retrieve_scheduled_changes` and
  `cancel_scheduled_changes`
- Both resources take request options, so per-request credentials work the same
  way as in the other resources

### Verified against test mode
- `Plan.create` → `plan_U88MMVmhLZpfal`, monthly, interval 1, ₹300
- `Plan.fetch`, `Plan.all` → correct
- `Subscription.create` → `sub_U88MccV6LOu5iE`, status `created`, total 12
- `Subscription.fetch`, `Subscription.all` → correct
- `Subscription.cancel` reached the API and returned Razorpay's own refusal
  (`Subscription cannot be cancelled since no billing cycle is going on`),
  which confirms the path and the error mapping. The state transitions need an
  authorised subscription, which a bare test account cannot create

## [0.5.1] - 2026-12-05

### Fixed
- **Every resource function accepts request options.** 0.5.0 shipped
  `require_explicit_credentials` but no way to satisfy it: `Payment.fetch/1`,
  `Order.fetch/1` and the rest could not pass a credential, so turning the guard
  on made every resource call return `MISSING_CREDENTIALS`. The options are now
  threaded through:
  `Payment.fetch/2`, `all/2`, `card/2`, `bank_transfer/2`, `refresh/2`,
  `update/3`; `Order.fetch/2`, `all/2`, `update/3`, `payments/3`;
  `Refund.fetch/2`, `all/2`, `for_payment/3`; `Customer.create/2`, `fetch/2`,
  `update/3`, `all/2`. Old arities still compile
- **Removed the idempotency option from orders and payments.** 0.5.0 sent
  `X-Razorpay-Idempotency-Key` on `Order.create/2` and `Payment.capture/3`.
  Razorpay ignores it: `POST /orders` and `POST /payments/:id/capture` declare no
  idempotency header in the OpenAPI spec, and a live test against test mode
  created two different orders from the same key. Sending a header that is
  silently ignored is worse than sending none, because it invites a retry that
  duplicates a charge. Both functions now document that `retry:` must stay at
  zero. `Refund.create/3` keeps `X-Refund-Idempotency`, which Razorpay does
  support

## [0.5.0] - 2026-12-05

### Security
- **Retries no longer duplicate a charge.** A POST or PATCH is retried only when
  the request carries an idempotency key. Previously `retry: 3` on
  `Order.create/2` or `Payment.capture/3` resent the request on a 5xx or 429,
  which can create a second order or capture a payment twice. GET, PUT and
  DELETE are still retried freely
- **`require_explicit_credentials`** (new, default `false`). When true, a request
  without its own `key_id`/`key_secret` (or `access_token`) returns
  `{:error, %RazorpayEx.Error{code: "MISSING_CREDENTIALS"}}` instead of silently
  signing with the configured key. Set it in a multi-tenant application, where
  the silent fallback charges the wrong merchant
- `RazorpayEx.Webhook.event_id/1` reads `x-razorpay-event-id`, so a replayed
  webhook can be recognised. A valid signature proves the payload came from
  Razorpay; it does not prove it is the first delivery
- `RazorpayEx.Utility` documents what a valid signature does **not** prove: the
  order must still be checked for ownership and amount before fulfilment

### Added
- `:idempotency_key` on `Order.create/2` and `Payment.capture/3`, sent as
  `X-Razorpay-Idempotency-Key`. `Refund.create/3` keeps its own
  `X-Refund-Idempotency` header
- `RazorpayEx.Idempotency`, the shared header helper

### Changed
- **Every resource function accepts request options.** `Payment.fetch/2`,
  `Order.fetch/2`, `Refund.fetch/2`, `Customer.fetch/2`, `Payment.all/2`,
  `Order.all/2`, `Refund.all/2`, `Customer.all/2`, `Payment.card/2`,
  `Payment.bank_transfer/2`, `Payment.refresh/2`, `Payment.update/3`,
  `Order.update/3`, `Order.payments/3`, `Refund.for_payment/3`,
  `Customer.create/2`, `Customer.update/3`. Without this,
  `require_explicit_credentials` would have made every resource function fail,
  because none of them could pass a credential
- `Order.create/1` is now `Order.create/2` and `Payment.capture/2` is now
  `Payment.capture/3`; both keep their old arity through a default argument, so
  existing calls compile unchanged

## [0.4.1] - 2026-12-05

### Security
- `RazorpayEx.Client` refuses to send credentials to a non-HTTPS base URL. A
  configured `api_base_url` of `http://` would have put the key secret on the
  wire in cleartext; it now returns `{:error, %RazorpayEx.Error{code: "INSECURE_BASE_URL"}}`.
  Loopback (`localhost`, `127.0.0.1`, `::1`) is still allowed over HTTP so local
  stubs and tests work
- `%RazorpayEx.Error{}` no longer prints `http_body` when inspected. The raw
  response body duplicates the parsed fields and can carry customer data (email,
  contact, card network and last four), so `Logger.error(inspect(error))` was
  writing PII to logs

### Added
- Tests for both: `SEC-06` (error inspection) and `SEC-07` (transport security)

## [0.4.0] - 2026-11-13

### Added
- `RazorpayEx.Utility` for verifying Razorpay signatures: `verify_payment_signature/1..4` (Checkout payment callbacks), `verify_subscription_signature/3,4`, `verify_payment_link_signature/4,5` and `verify_webhook_signature/3`. Checkout callback verification was previously not possible without hand-rolling the HMAC. All functions return a boolean and never raise on a bad signature
- `RazorpayEx.Paginator.all/3`, which walks `count`/`skip` pages until the last short page, with a `:max_pages` guard that returns an error instead of silently truncating
- Opt-in retries on `RazorpayEx.Client.request/4` (`retry:`, `retry_delay:`). Transport errors, 408, 409, 429 and 5xx are retried with exponential backoff, honouring `Retry-After`. Retries are off by default because repeating a non-idempotent request can duplicate work
- `:idempotency_key` option on `RazorpayEx.Refund.create/3`, sent as `X-Refund-Idempotency`
- `RazorpayEx.Config.enable_logging/0` now actually logs each request (method, path, status, duration) at debug level. Query strings, headers and bodies are never logged
- Continuous integration: tests on Elixir 1.17/OTP 27 and Elixir 1.19/OTP 28, plus formatting, credo, retired-package and OSV advisory checks
- `scripts/osv_scan.sh`, which scans `mix.lock` against the OSV advisory database

### Changed
- Webhook signature comparison now goes through the same internal constant-time helper as the new verification functions; behaviour is unchanged
- Test-only dependencies updated (`cowboy`, `cowlib`, `plug`, `plug_cowboy`, `plug_crypto`), clearing the remaining advisories in the lockfile

## [0.3.0] - 2026-11-13

### Breaking changes
- `RazorpayEx.Request.raw_request/4` returns `{:ok, %{status_code: _, body: _, headers: _}}` instead of an `HTTPoison.Response` struct. The module previously raised on every successful response, so no working caller depended on the old shape
- `RazorpayEx.Client` no longer forwards `:params` to the HTTP layer; the query string is encoded into the request URL
- List endpoints return a plain list of entities: `Payment.all/1` and friends now return `{:ok, [%Payment{}]}`, which matches their documented typespecs (previously they returned a `RazorpayEx.Entity` with no items)

### Fixed
- List endpoints (`Payment.all/1`, `Order.all/1`, `Refund.all/1`, `Customer.all/1`, `Order.payments/2`, `Refund.for_payment/2`) discarded the response: `{"entity": "collection", "count": N, "items": [...]}` was cast into an empty `RazorpayEx.Entity`. Collections now return the list of entities
- Entity casting silently dropped every field the target struct did not declare. Unmapped fields are now preserved in an `:extra` map on `RazorpayEx.Entity`, `RazorpayEx.Payment`, `RazorpayEx.Order`, `RazorpayEx.Refund` and `RazorpayEx.Customer`, and entity types without a module keep all of their fields
- `RazorpayEx.Error.from_map/2` looked up error modules under `Razorpay.Errors` (missing `Ex`), so specific error structs were never built. API errors are now always `%RazorpayEx.Error{}`
- `RazorpayEx.Errors.GatewayError` was an empty file; the module now exists
- `RazorpayEx.headers/1` stored headers under the wrong application key, so custom headers were never sent
- Request, configured and default headers now resolve in that order; the request header wins (previously the first value won)
- `RazorpayEx.Client` ignored the configured `:timeout` application setting
- Query parameters can now express repeated keys: `expand: ["card"]` and `expand: "card"` are sent as `expand[]=card`, and list values are sent as repeated `key[]` parameters (`URI.encode_query` raised on lists)
- `RazorpayEx.Request` raised `UndefinedFunctionError` on every success (`Entity.build/1` did not exist); it now delegates to `RazorpayEx.Client`
- `RazorpayEx.Constants.endpoint_path/1` raised because `Inflex` was never a dependency; endpoint names now come from a static map
- `RazorpayEx.Config` now also honours the `:api_url` / `:auth_url` keys, and the test suite configures `:api_base_url` correctly
- `RazorpayEx.Constants.user_agent/0` was interpolated at compile time and lost the version
- `Entity.build/2` dropped string keys, and `Entity.to_map/1` now drops an empty `:extra`

### Added
- `RazorpayEx.Query` for encoding query parameters, including `expand[]` and repeated keys
- Payload-mapping tests covering collections, lossless entity casting, error mapping, header precedence, query encoding and configuration

## [0.2.0] - 2026-11-13

### Breaking changes
- Requires Elixir 1.17+ and Erlang/OTP 27+ (previously Elixir 1.11+), the minimum versions supported by `httpoison` 3.x and `hackney` 4.x
- `httpoison` requirement raised from `~> 1.8 or ~> 2.0` to `~> 3.0`. Applications that pin `httpoison` to 1.x/2.x, or pin `hackney` to 1.x, must upgrade those pins to resolve with this version

### Security
- Upgrade `httpoison` from `~> 2.0` to `~> 3.0`, which moves the underlying HTTP client from `hackney` 1.x to 4.x and clears the advisories reported against `hackney` 1.25.0:
  - `SNYK-HEX-HACKNEY-16877769` / `CVE-2026-47076` - SSRF allowlist bypass via percent-encoded host in `hackney_url:normalize/2`
  - `SNYK-HEX-HACKNEY-17111516` / `CVE-2026-47075` - CRLF injection in query parameters
  - `SNYK-HEX-HACKNEY-16877752` / `CVE-2026-47069` - CRLF injection via cookie `domain`/`path` options
  - `SNYK-HEX-HACKNEY-16877790` / `CVE-2026-47071` - synchronous remote access without a timeout during the SOCKS5 TLS upgrade
- Also picks up the `hackney` 4.9.0 fix for `CVE-2026-115693` (custom `cacerts`/`cacertfile` not restricting trust to the pinned CA)

### Added
- End-to-end HTTP tests that exercise the real HTTPoison/hackney request path (query parameters, JSON bodies, error mapping, connection failures and request timeouts)

## [0.1.3] - 2026-05-15

### Security
- Fix timing attack vulnerability in webhook signature verification by replacing `==` with constant-time HMAC comparison
- Fix atom table exhaustion vulnerability by replacing `String.to_atom/1` with `String.to_existing_atom/1` on API response keys
- Remove sensitive data leakage (response bodies, error internals) from error messages in HTTP client
- Fix undefined function calls in the legacy `Request` module (`Config.get_headers`, `Config.get_auth`, `Config.api_url`)

## [0.1.2] - 2026-02-09

### Fixed
- Bug fix for OAuth function
- Cleaning redundant code

## [0.1.1] - 2026-01-30

### Added
- First release 