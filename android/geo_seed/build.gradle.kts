plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("geo_seed")
    dynamicDelivery {
        deliveryType.set("install-time")
    }
}
