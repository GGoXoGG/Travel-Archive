plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_tr")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
