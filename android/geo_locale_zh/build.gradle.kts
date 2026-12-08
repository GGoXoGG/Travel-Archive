plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_zh")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
