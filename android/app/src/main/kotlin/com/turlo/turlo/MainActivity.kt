package com.turlo.turlo

import com.android.billingclient.api.*
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** "Reklamları kaldır" satın alması: Google Play Billing 8 ile tek ürün. */
class MainActivity : FlutterActivity() {
    private lateinit var channel: MethodChannel
    private var client: BillingClient? = null
    private var item: ProductDetails? = null
    private var productId = ""

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "turlo/shop")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> { productId = call.arguments as String; connect(); result.success(null) }
                "buy" -> result.success(buy())
                "restore" -> check { found -> runOnUiThread { result.success(found) } }
                else -> result.notImplemented()
            }
        }
    }

    private fun tell(method: String, arg: Any?) = runOnUiThread { channel.invokeMethod(method, arg) }

    private fun connect() {
        if (client != null) return
        val c = BillingClient.newBuilder(this)
            .setListener { r, list -> if (r.responseCode == BillingClient.BillingResponseCode.OK) list?.forEach(::grant) }
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
            .enableAutoServiceReconnection()
            .build()
        client = c
        c.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(r: BillingResult) {
                if (r.responseCode != BillingClient.BillingResponseCode.OK) return
                query()
                check()
            }
            override fun onBillingServiceDisconnected() {}
        })
    }

    private fun query() {
        val p = QueryProductDetailsParams.Product.newBuilder().setProductId(productId).setProductType(BillingClient.ProductType.INAPP).build()
        client?.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder().setProductList(listOf(p)).build()) { r, found ->
            if (r.responseCode == BillingClient.BillingResponseCode.OK) {
                item = found.productDetailsList.firstOrNull()
                tell("price", item?.oneTimePurchaseOfferDetails?.formattedPrice)
            }
        }
    }

    /** Önceden alınmışsa (yeni telefon, yeniden kurulum) hakkı geri verir. */
    private fun check(done: (Boolean) -> Unit = {}) {
        val c = client ?: return done(false)
        val q = QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build()
        c.queryPurchasesAsync(q) { r, list ->
            val ok = r.responseCode == BillingClient.BillingResponseCode.OK
            if (ok) list.forEach(::grant)
            done(ok && list.any { it.products.contains(productId) && it.purchaseState == Purchase.PurchaseState.PURCHASED })
        }
    }

    private fun grant(p: Purchase) {
        if (!p.products.contains(productId) || p.purchaseState != Purchase.PurchaseState.PURCHASED) return
        tell("owned", true)
        // Onaylanmayan satın almayı Google üç gün sonra iade eder.
        if (!p.isAcknowledged) client?.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(p.purchaseToken).build()) {}
    }

    private fun buy(): Boolean {
        val d = item ?: return false
        val p = BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(d).build()
        val r = client?.launchBillingFlow(this, BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(p)).build())
        return r?.responseCode == BillingClient.BillingResponseCode.OK
    }

    override fun onDestroy() {
        client?.endConnection()
        client = null
        super.onDestroy()
    }
}
