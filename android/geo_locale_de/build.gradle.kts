plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_de")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
