package com.travelarchive.app

import org.junit.Assert.*
import org.junit.Test

class CjkFontDownloadConfirmationTest {
    private class Fixture {
        var shown = 0
        lateinit var answer: (Boolean) -> Unit
        lateinit var fail: (Exception) -> Unit
        val resumed = mutableListOf<List<String>>()
        val rejected = mutableListOf<Pair<List<String>, Exception?>>()
        val confirmation = CjkFontDownloadConfirmation(
            show = { answer, fail ->
                shown++
                this.answer = answer
                this.fail = fail
            },
            resume = { resumed.add(it) },
            reject = { packs, error -> rejected.add(packs to error) },
        )
    }

    @Test fun concurrentPacksShareOneDialogAndResumeOnlyAfterAcceptance() {
        val f = Fixture()
        f.confirmation.request("ja")
        f.confirmation.request("ko")
        f.confirmation.request("ja")
        assertEquals(1, f.shown)
        assertTrue(f.resumed.isEmpty())
        assertTrue(f.rejected.isEmpty())
        f.answer(true)
        assertEquals(listOf(listOf("ja", "ko")), f.resumed)
        f.answer(true)
        assertEquals(1, f.resumed.size)
    }

    @Test fun cancellationRejectsWaitersAndAllowsExplicitRetry() {
        val f = Fixture()
        f.confirmation.request("zh")
        val oldAnswer = f.answer
        f.answer(false)
        assertEquals(listOf("zh"), f.rejected.single().first)
        assertNull(f.rejected.single().second)
        assertTrue(f.resumed.isEmpty())
        f.confirmation.request("zh")
        assertEquals(2, f.shown)
        oldAnswer(true)
        assertTrue(f.resumed.isEmpty())
        f.answer(true)
        assertEquals(listOf(listOf("zh")), f.resumed)
    }

    @Test fun dialogFailureRejectsWaiters() {
        val f = Fixture()
        f.confirmation.request("ja")
        val error = IllegalStateException("Play unavailable")
        f.fail(error)
        assertSame(error, f.rejected.single().second)
        assertTrue(f.resumed.isEmpty())
    }

    @Test fun synchronousDialogFailureDoesNotLeaveRequestPending() {
        val error = IllegalStateException("Activity unavailable")
        var rejected = false
        val confirmation = CjkFontDownloadConfirmation(
            show = { _, _ -> throw error },
            resume = { fail("Must not resume") },
            reject = { packs, actual ->
                assertEquals(listOf("ja"), packs)
                assertSame(error, actual)
                rejected = true
            },
        )
        confirmation.request("ja")
        assertTrue(rejected)
    }

    @Test fun completedOrFailedPacksAreNotResumedByDialog() {
        val f = Fixture()
        f.confirmation.request("ja")
        f.confirmation.request("ko")
        f.confirmation.remove("ja")
        f.answer(true)
        assertEquals(listOf(listOf("ko")), f.resumed)
    }

    @Test fun activityCloseIgnoresLateDialogResults() {
        val f = Fixture()
        f.confirmation.request("ja")
        f.confirmation.close()
        f.answer(true)
        f.fail(IllegalStateException("late failure"))
        f.confirmation.request("ko")
        assertEquals(1, f.shown)
        assertTrue(f.resumed.isEmpty())
        assertTrue(f.rejected.isEmpty())
    }
}
