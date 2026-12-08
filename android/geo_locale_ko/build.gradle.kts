plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_ko")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
