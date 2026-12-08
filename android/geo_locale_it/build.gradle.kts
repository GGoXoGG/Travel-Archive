plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_it")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
