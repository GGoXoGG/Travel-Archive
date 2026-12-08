plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("cjk_font_ja")
    dynamicDelivery {
        deliveryType.set("on-demand")
    }
}
