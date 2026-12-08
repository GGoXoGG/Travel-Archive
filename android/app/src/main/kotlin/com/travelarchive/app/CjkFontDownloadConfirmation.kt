package com.travelarchive.app

/** Serializes Play's app-wide confirmation dialog. Called only on the main thread. */
internal class CjkFontDownloadConfirmation(
    private val show: ((Boolean) -> Unit, (Exception) -> Unit) -> Unit,
    private val resume: (List<String>) -> Unit,
    private val reject: (List<String>, Exception?) -> Unit,
) {
    private val waiting = linkedSetOf<String>()
    private var activeDialog: Any? = null
    private var closed = false

    fun request(pack: String) {
        if (closed) return
        waiting.add(pack)
        if (activeDialog != null) return
        val dialog = Any()
        activeDialog = dialog
        fun finish(accepted: Boolean, error: Exception?) {
            if (closed || activeDialog !== dialog) return
            activeDialog = null
            val packs = waiting.toList()
            waiting.clear()
            if (packs.isEmpty()) return
            if (accepted) resume(packs) else reject(packs, error)
        }
        try {
            show({ finish(it, null) }, { finish(false, it) })
        } catch (error: Exception) {
            finish(false, error)
        }
    }

    fun remove(pack: String) {
        waiting.remove(pack)
    }

    fun close() {
        closed = true
        activeDialog = null
        waiting.clear()
    }
}
