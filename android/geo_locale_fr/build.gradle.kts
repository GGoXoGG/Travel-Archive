plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_fr")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
