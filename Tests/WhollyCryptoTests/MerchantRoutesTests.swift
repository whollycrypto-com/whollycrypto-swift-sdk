import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
@testable import WhollyCrypto

final class MerchantRoutesTests: XCTestCase {
    func testDirectSendSingleRequest() async throws {
        let mock = MockTransport(responses: [try response(.object(["data": .object([:])]))])
        let client = WhollyCryptoClient(http: try testHTTP(mock))
        let payload: [String: JSONValue] = ["transfer": ["action": "sweep"], "maximum_fee_atomic": "9007199254740993"]
        _ = try await client.send(projectID: fixtureID, payload: payload, idempotencyKey: "single-send")
        do {
            _ = try await client.send(projectID: fixtureID, payload: ["mode": "preview"], idempotencyKey: "wrong-mode")
            XCTFail("Conflicting modes must fail")
        } catch SDKError.validation { }
        let requests = await mock.requests
        XCTAssertEqual(requests.count, 1)
        let request = try XCTUnwrap(requests.first)
        XCTAssertEqual(request.value(forHTTPHeaderField: "Idempotency-Key"), "single-send")
        XCTAssertEqual(request.httpBody, try JSONValue.object(payload.merging(["mode": "direct"]) { _, v in v }).encoded())
    }
    func testWorkspaceConditionalWrites() async throws {
        let success = try response(.object(["data": .object([:])]))
        let mock = MockTransport(responses: [success, success])
        let client = WhollyCryptoClient(http: try testHTTP(mock))
        let tag = "\"" + String(repeating: "b", count: 64) + "\""
        _ = try await client.updateProject(projectID: fixtureID, settings: ["enabled": .bool(false)], ifMatch: tag)
        _ = try await client.updateStorePaymentAssets(projectID: fixtureID, storeID: fixtureID, assets: [], ifMatch: tag)
        let requests = await mock.requests
        XCTAssertEqual(requests.map { $0.httpMethod }, ["PATCH", "PUT"])
        for request in requests {
            XCTAssertEqual(request.value(forHTTPHeaderField: "If-Match"), tag)
        }
    }

    func testAllMerchantRoutes() async throws {
        let entries = try fixture("api-v1")["endpoints"]!.arrayValue!
        XCTAssertEqual(entries.count, 49)
        for entry in entries {
            let mock = MockTransport(response: try response(entry["response"]!))
            let client = WhollyCryptoClient(http: try testHTTP(mock))
            let body = entry["body"]?.objectValue ?? [:]
            let id = entry["id"]!.stringValue!
            switch id {
            case "api-service-root": _ = try await client.serviceInfo()
            case "api-health": _ = try await client.health()
            case "list-project-payment-assets": _ = try await client.listProjectPaymentAssets(projectID: fixtureID)
            case "update-project-payment-asset": _ = try await client.updateProjectPaymentAsset(projectID: fixtureID, assetID: fixtureID, policy: body)
            case "list-token-candidates": _ = try await client.listTokenCandidates(projectID: fixtureID, chainSlug: "ethereum")
            case "register-token-asset": _ = try await client.registerTokenAsset(projectID: fixtureID, token: body)
            case "discover-custom-dex-pools": _ = try await client.discoverCustomDexPools(projectID: fixtureID, chainSlug: "ethereum", contractAddress: "synthetic-contract")
            case "register-custom-token": _ = try await client.registerCustomToken(projectID: fixtureID, token: body)
            case "list-store-payment-assets": _ = try await client.listStorePaymentAssets(projectID: fixtureID, storeID: fixtureID)
            case "update-store-payment-assets": _ = try await client.updateStorePaymentAssets(projectID: fixtureID, storeID: fixtureID, assets: body["assets"]!.arrayValue!.map { $0.objectValue! })
            case "update-store-confirmation-policy": _ = try await client.updateStoreConfirmationPolicy(projectID: fixtureID, storeID: fixtureID, assetID: fixtureID, policy: body)
            case "list-project-wallets": _ = try await client.listProjectWallets(projectID: fixtureID)
            case "create-invoice":
                var invoice = InvoiceCreateRequest(amount: "49.90", currency: "USD")
                invoice.paymentMethods = [.init(chainSlug: "bitcoin", assetTickers: ["BTC"])]
                invoice.orderID = body["order_id"]?.stringValue; invoice.email = body["email"]?.stringValue
                invoice.description = body["description"]?.stringValue; invoice.ipnURL = body["ipn_url"]?.stringValue
                invoice.redirectURL = body["redirect_url"]?.stringValue; invoice.cancelURL = body["cancel_url"]?.stringValue
                invoice.language = body["language"]?.stringValue; invoice.metadata = body["metadata"]?.objectValue
                invoice.checkoutAppearance = body["checkout_appearance"]?.objectValue
                invoice.exchangeRateSpreadPercent = body["exchange_rate_spread_percent"]?.stringValue
                invoice.underpaymentTolerancePercent = body["underpayment_tolerance_percent"]?.stringValue
                invoice.additionalFields["redirect_automatically"] = body["redirect_automatically"]
                _ = try await client.createInvoice(projectID: fixtureID, storeID: fixtureID, invoice: invoice, idempotencyKey: "invoice-fixture-key")
            case "list-transfers": _ = try await client.listTransfers(projectID: fixtureID)
            case "send-transfer": _ = try await client.previewTransfer(projectID: fixtureID, payload: body, idempotencyKey: "workspace-001")
            case "get-transfer": _ = try await client.getTransfer(projectID: fixtureID, transferID: fixtureID)
            case "cancel-transfer": _ = try await client.cancelTransfer(projectID: fixtureID, transferID: fixtureID, idempotencyKey: "workspace-001")
            case "transfer-activity": _ = try await client.transferActivity(projectID: fixtureID)
            case "get-activity-intent": _ = try await client.getActivityIntent(projectID: fixtureID, intentID: fixtureID)
            case "list-sweeps": _ = try await client.listSweeps(projectID: fixtureID)
            case "get-sweep": _ = try await client.getSweep(projectID: fixtureID, assetID: fixtureID)
            case "save-sweep": _ = try await client.saveSweep(projectID: fixtureID, assetID: fixtureID, payload: body, ifMatch: "\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\"")
            case "check-sweep-gas": _ = try await client.checkSweepGas(projectID: fixtureID, assetID: fixtureID, payload: body)
            case "list-addresses": _ = try await client.listAddresses()
            case "create-address": _ = try await client.createAddress(payload: body, idempotencyKey: "workspace-001")
            case "get-address": _ = try await client.getAddress(entryID: fixtureID)
            case "update-address": _ = try await client.updateAddress(entryID: fixtureID, payload: body, ifMatch: "\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\"")
            case "delete-address": _ = try await client.deleteAddress(entryID: fixtureID, ifMatch: "\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\"")
            case "address-balances": _ = try await client.addressBalances(entryID: fixtureID)
            case "refresh-address": _ = try await client.refreshAddress(entryID: fixtureID)
            case "list-projects": _ = try await client.listProjects()
            case "list-stores": _ = try await client.listStores(projectID: fixtureID)
            case "get-capabilities": _ = try await client.getCapabilities()
            case "get-project": _ = try await client.getProject(projectID: fixtureID)
            case "create-project": _ = try await client.createProject(settings: body, idempotencyKey: "workspace-001")
            case "update-project": _ = try await client.updateProject(projectID: fixtureID, settings: body)
            case "get-store": _ = try await client.getStore(projectID: fixtureID, storeID: fixtureID)
            case "create-store": _ = try await client.createStore(projectID: fixtureID, settings: body, idempotencyKey: "workspace-001")
            case "update-store": _ = try await client.updateStore(projectID: fixtureID, storeID: fixtureID, settings: body)
            case "reports-overview": _ = try await client.getOverview(projectID: fixtureID, filters: ["basis": "settled_at", "timezone": "UTC", "from": "2026-01-01T00:00:00Z", "to": "2026-01-02T00:00:00Z"])
            case "list-project-payments": _ = try await client.listProjectPayments(projectID: fixtureID)
            case "cancel-invoice": _ = try await client.cancelInvoice(projectID: fixtureID, invoiceID: fixtureID, idempotencyKey: "workspace-001")
            case "list-deliveries": _ = try await client.listDeliveries(projectID: fixtureID, storeID: fixtureID)
            case "resend-delivery": _ = try await client.resendDelivery(projectID: fixtureID, storeID: fixtureID, deliveryID: fixtureID, idempotencyKey: "workspace-001")
            case "list-invoices": _ = try await client.listInvoices(projectID: fixtureID)
            case "get-invoice": _ = try await client.getInvoice(projectID: fixtureID, invoiceID: fixtureID)
            case "list-invoice-payments": _ = try await client.listInvoicePayments(projectID: fixtureID, invoiceID: fixtureID)
            case "reconciliation-list": _ = try await client.listReconciliation(projectID: fixtureID)
            case "reconciliation-detail": _ = try await client.getReconciliation(projectID: fixtureID, invoiceID: fixtureID)
            default: XCTFail("Uncovered public route: \(id)")
            }
            let requests = await mock.requests
            XCTAssertEqual(requests.count, 1, id)
            let path = entry["path"]!.stringValue!.replacingOccurrences(of: #"\{[a-z_]+\}"#, with: fixtureID.uuidString.lowercased(), options: .regularExpression)
            XCTAssertEqual(requests[0].url?.path, path, id)
            if ["save-sweep", "update-address", "delete-address"].contains(id) {
                XCTAssertEqual(requests[0].value(forHTTPHeaderField: "If-Match"), "\"" + String(repeating: "a", count: 64) + "\"", id)
            }
            if ["send-transfer",  "cancel-transfer", "create-address"].contains(id) {
                XCTAssertEqual(requests[0].value(forHTTPHeaderField: "Idempotency-Key"), "workspace-001", id)
            }
            XCTAssertEqual(requests[0].httpMethod, entry["method"]?.stringValue, id)
            if entry["body"] != .null { XCTAssertEqual(requests[0].httpBody, try entry["body"]!.encoded(), id) }
        }
    }
}
