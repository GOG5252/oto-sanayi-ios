"""Patches godot-sdk-integrations/godot-storekit2 (MIT, ref beabb04) for Bubble Reef v1.1 (gtm/DEV_DURUM.md 3a/3b):
- every transaction dictionary also carries transaction_id, original_id, environment (Production | Sandbox | Xcode),
  revocation_reason (developer_issue | other), price and currency: iap_purchase is logged once per transaction id,
  sandbox purchases mark the device as test, refunds are reported (iap_refund);
- transactions delivered by Transaction.updates / Transaction.unfinished (Ask to Buy, interrupted purchases, refunds)
  are finished after the game got them (upstream never finishes them, so they came back on every launch);
- product info also has price (a number) and currency.
usage: python3 storekit2_patch.py <godot-storekit2 checkout>"""
import os
import sys

root = os.path.join(sys.argv[1], "godot-storekit2")


def patch(name: str, pairs) -> None:
    path = os.path.join(root, name)
    text = open(path, encoding="utf-8").read()
    for old, new in pairs:
        assert text.count(old) >= 1, f"{name}: anchor not found: {old[:70]!r}"
        text = text.replace(old, new)
    open(path, "w", encoding="utf-8", newline="").write(text)
    print("patched", name)


SWIFT_FILL = '''
	// Bubble Reef: identifiers, environment, refund reason and price of a transaction (iOS 15+; environment and
	// currency need iOS 16, older systems read the receipt name)
	static func fill(_ data: TransactionData, _ transaction: Transaction) {
		data.transactionId = String(transaction.id)
		data.originalId = String(transaction.originalID)
		if #available(iOS 16.0, *) {
			data.environment = transaction.environment.rawValue
			data.currencyCode = transaction.currency?.identifier ?? ""
		} else {
			data.environment = Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" ? "Sandbox" : "Production"
		}
		if let reason = transaction.revocationReason {
			data.revocationReason = reason == .developerIssue ? "developer_issue" : "other"
		}
		if let price = transaction.price {
			data.price = (price as NSDecimalNumber).doubleValue
		}
	}

	private func handle(updatedTransaction verificationResult: VerificationResult<Transaction>) {'''

patch("GodotStoreKit2Swift.swift", [
    ("\n\tprivate func handle(updatedTransaction verificationResult: VerificationResult<Transaction>) {", SWIFT_FILL),
    ("\t\tlet transData = TransactionData()\n\t\ttransData.productId = transaction.productID\n",
     "\t\tlet transData = TransactionData()\n\t\ttransData.productId = transaction.productID\n"
     "\t\tGodotStoreKit2Proxy.fill(transData, transaction)\n"),
    ("\t\tself.transactionCallback(transData)\n\t}",
     "\t\tself.transactionCallback(transData)\n"
     "\t\t// Bubble Reef: the game has the transaction now (it de-duplicates by transaction id); finish it so StoreKit\n"
     "\t\t// stops delivering it on every launch\n"
     "\t\tTask { await transaction.finish() }\n\t}"),
    ("\t\t\tcase .verified(let transaction):\n\t\t\t\tawait transaction.finish()\n",
     "\t\t\tcase .verified(let transaction):\n\t\t\t\tGodotStoreKit2Proxy.fill(data, transaction)\n\t\t\t\tawait transaction.finish()\n"),
    ("\tpublic var revocationDate: Date? = nil\n}",
     "\tpublic var revocationDate: Date? = nil\n"
     "\tpublic var transactionId = \"\"\n"
     "\tpublic var originalId = \"\"\n"
     "\tpublic var environment = \"\"\n"
     "\tpublic var revocationReason = \"\"\n"
     "\tpublic var price: Double = 0\n"
     "\tpublic var currencyCode = \"\"\n}"),
])

MM_FIELDS = (
    '\t\t\tresult["transaction_id"] = toGodotString(data.transactionId);\n'
    '\t\t\tresult["original_id"] = toGodotString(data.originalId);\n'
    '\t\t\tresult["environment"] = toGodotString(data.environment);\n'
    '\t\t\tresult["revocation_reason"] = toGodotString(data.revocationReason);\n'
    '\t\t\tresult["price"] = data.price;\n'
    '\t\t\tresult["currency"] = toGodotString(data.currencyCode);\n'
)
patch("godot-storekit2.mm", [
    ('\t\t\tresult["transaction_state"] = (TransactionState)data.transactionState;\n\t\t}',
     '\t\t\tresult["transaction_state"] = (TransactionState)data.transactionState;\n' + MM_FIELDS + '\t\t}'),
    ('\tresult["transaction_state"] = (TransactionState)data.transactionState;\n\n\tcall_deferred',
     '\tresult["transaction_state"] = (TransactionState)data.transactionState;\n'
     + MM_FIELDS.replace("\t\t\t", "\t") + '\n\tcall_deferred'),
    ('\t\t\tresult["localized_price"] = toGodotString(priceInfo.localizedDisplay);\n',
     '\t\t\tresult["localized_price"] = toGodotString(priceInfo.localizedDisplay);\n'
     '\t\t\tresult["price"] = priceInfo.currencyValue.doubleValue;\n'
     '\t\t\tresult["currency"] = toGodotString(priceInfo.currencyCode);\n'),
])
