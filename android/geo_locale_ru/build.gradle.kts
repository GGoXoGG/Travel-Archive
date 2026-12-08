plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_ru")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
