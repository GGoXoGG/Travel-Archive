plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("cjk_font_ko")
    dynamicDelivery {
        deliveryType.set("on-demand")
    }
}
