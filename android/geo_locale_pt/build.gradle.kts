plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_locale_pt")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
