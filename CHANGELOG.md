# Changelog

## 1.0.0-rc.1 - 2026-12-17

- Support 17 treasury and address book routes for Wholly Crypto 9.4.5. Use `send()` for a single authorized send, or preview without spending. Track transfers, configure sweeps and manage destinations with independent permissions.
- Direct sends require an explicitly granted key with USD limits. No key receives this permission automatically.
- Add 14 merchant workspace operations for Wholly Crypto 9.4.3, including discovery, reports, payment changes and delivery retries. Project, store and payment asset edits accept a conditional ETag.

- Merchant 8.0.0 Marketplace client: 45 project-scoped routes, exact monetary
  validation, explicit persisted write keys, payout safety guide and signed-event examples.
- Marketplace contract and prepared route tests added; Apple-platform validation is pending. This is a release candidate.

- Initial Swift Package Manager source for Xcode, targeting iOS 15+ and macOS 12+ with Swift 5.9+.
- Async merchant client, 55 separately authenticated Operator routes and token-only invitation onboarding.
- Typed invoice creation, exact decimal strings, lossless JSON and lazy validated invoice pagination.
- Detailed API diagnostics, Retry-After, explicit idempotency, bounded requests, cancellation and no redirects or automatic retries.
- CryptoKit raw-body verification for IPN and invoice webhooks on Apple platforms.
- UIKit checkout, trusted server, Operator and notification examples; MIT license.
- Public-contract fixtures and prepared macOS, iOS Simulator and Swift 5.9 core tests.
- Swift/Apple compilation and tests are pending; this is not a verified stable release.
