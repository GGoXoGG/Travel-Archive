plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_es")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
