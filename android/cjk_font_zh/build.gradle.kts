plugins {
    id("com.android.asset-pack")
}

assetPack {
    packName.set("cjk_font_zh")
    dynamicDelivery {
        deliveryType.set("on-demand")
    }
}
