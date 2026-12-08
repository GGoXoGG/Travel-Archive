plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_ja")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
