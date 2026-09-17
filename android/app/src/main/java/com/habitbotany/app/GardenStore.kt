package com.habitbotany.app

import android.app.Activity
import android.content.Context
import com.revenuecat.purchases.*
import com.revenuecat.purchases.models.Period
import com.revenuecat.purchases.models.Price
import com.revenuecat.purchases.models.TestStoreProduct
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

data class StoreState(
    val ready: Boolean = false,
    val pro: Boolean = false,
    val packages: List<Package> = emptyList(),
    val seeds: List<Package> = emptyList(),
    val ownedSeeds: Set<String> = emptySet(),
    val busy: Boolean = false,
    val message: String? = null
)

class GardenStore(private val context: Context) {
    private val mutable = MutableStateFlow(StoreState())
    val state = mutable.asStateFlow()
    /** Debug builds without an API key use a local test store (see [configureTestStore]). */
    private var testStore = false
    private val testPrefs by lazy { context.getSharedPreferences("test_store", 0) }
    fun configure() {
        if (BuildConfig.REVENUECAT_API_KEY.isBlank()) {
            if (BuildConfig.DEBUG) configureTestStore()
            return
        }
        Purchases.configure(PurchasesConfiguration.Builder(context, BuildConfig.REVENUECAT_API_KEY).build())
        mutable.value = mutable.value.copy(ready = true)
        refresh()
    }
    private fun update(info: CustomerInfo) {
        mutable.value = mutable.value.copy(pro = info.entitlements["pro"]?.isActive == true,
            ownedSeeds = info.entitlements.active.keys.filter { it.startsWith("seed_") }.map { it.removePrefix("seed_") }.toSet(), busy = false)
    }
    fun refresh() {
        if(!mutable.value.ready || testStore) return
        Purchases.sharedInstance.getCustomerInfoWith(onError = { mutable.value = mutable.value.copy(message = it.message) }, onSuccess = ::update)
        Purchases.sharedInstance.getOfferingsWith(onError = { mutable.value = mutable.value.copy(message = it.message) }) { offerings ->
            mutable.value = mutable.value.copy(packages = offerings.current?.availablePackages.orEmpty(), seeds = offerings["seeds"]?.availablePackages.orEmpty())
        }
    }
    fun purchase(activity: Activity, item: Package) {
        if(mutable.value.busy) return
        mutable.value = mutable.value.copy(busy = true, message = null)
        if(testStore) { testPurchase(item); return }
        Purchases.sharedInstance.purchaseWith(PurchaseParams.Builder(activity, item).build(),
            onError = { error, cancelled -> mutable.value = mutable.value.copy(busy = false, message = if(cancelled) null else error.message) },
            onSuccess = { _, info -> update(info); mutable.value = mutable.value.copy(message = "Your garden has room to grow.") })
    }
    fun restore() {
        if(!mutable.value.ready) { mutable.value = mutable.value.copy(message = "Purchases will be available when the store opens."); return }
        if(testStore) { loadTestEntitlements(); mutable.value = mutable.value.copy(message = if(mutable.value.pro || mutable.value.ownedSeeds.isNotEmpty()) "Your purchases are restored." else "No previous purchases were found."); return }
        mutable.value = mutable.value.copy(busy = true, message = null)
        Purchases.sharedInstance.restorePurchasesWith(onError = { mutable.value = mutable.value.copy(busy = false, message = it.message) }) { info ->
            update(info)
            mutable.value = mutable.value.copy(message = if(mutable.value.pro || mutable.value.ownedSeeds.isNotEmpty()) "Your purchases are restored." else "No previous purchases were found.")
        }
    }

    /**
     * Local stand-in for the RevenueCat offerings so the shop can be exercised on an emulator
     * in debug builds with no API key or Play listing. It uses the README's package identifiers
     * and prices; a "purchase" grants the entitlement in local debug preferences only.
     */
    private fun configureTestStore() {
        testStore = true
        val default = PresentedOfferingContext("default")
        val seedsOffering = PresentedOfferingContext("seeds")
        fun product(id: String, title: String, price: String, micros: Long, period: Period?) =
            TestStoreProduct(id = id, name = title, title = title, description = title, price = Price(price, micros, "USD"),
                period = period, freeTrialPeriod = null, introPrice = null)
        val plans = listOf(
            Package("\$rc_monthly", PackageType.MONTHLY, product("habitbotany_pro_monthly", "HabitBotany Pro (Monthly)", "$4.99", 4_990_000, Period(1, Period.Unit.MONTH, "P1M")), default),
            Package("\$rc_annual", PackageType.ANNUAL, product("habitbotany_pro_annual", "HabitBotany Pro (Yearly)", "$34.99", 34_990_000, Period(1, Period.Unit.YEAR, "P1Y")), default))
        val seeds = listOf("jasmine", "bioluminescent", "eucalyptus", "ghost_orchid", "corpse_flower").map { id ->
            Package(id, PackageType.CUSTOM, product("seed_$id", id.replace('_', ' '), "$1.99", 1_990_000, null), seedsOffering)
        }
        mutable.value = mutable.value.copy(ready = true, packages = plans, seeds = seeds)
        loadTestEntitlements()
    }
    private fun loadTestEntitlements() {
        mutable.value = mutable.value.copy(pro = testPrefs.getBoolean("pro", false), ownedSeeds = testPrefs.getStringSet("seeds", emptySet()).orEmpty(), busy = false)
    }
    private fun testPurchase(item: Package) {
        CoroutineScope(Dispatchers.Main).launch {
            delay(600)
            if(item.packageType == PackageType.CUSTOM) testPrefs.edit().putStringSet("seeds", testPrefs.getStringSet("seeds", emptySet()).orEmpty() + item.identifier).apply()
            else testPrefs.edit().putBoolean("pro", true).apply()
            loadTestEntitlements()
            mutable.value = mutable.value.copy(message = if(item.packageType == PackageType.CUSTOM) "A rare seed is in your collection." else "Your garden has room to grow.")
        }
    }
    /** Debug only: reset the local test store's entitlements. */
    fun resetTestStore() {
        if(!testStore) return
        testPrefs.edit().clear().apply()
        loadTestEntitlements()
    }
}
