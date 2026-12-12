package com.espoirtv.app

import org.junit.Assert.assertEquals
import org.junit.Test

class ChannelClassifierTest {
    @Test fun groupTitleHasPriorityOverChannelName() {
        assertEquals(ChannelCategory.SPORTS, ChannelClassifier.classify("Sports", "Cinema Movies TV"))
    }

    @Test fun fallsBackToEnglishFrenchAndSwahiliNames() {
        assertEquals(ChannelCategory.KIDS, ChannelClassifier.classify(null, "Dessins Animés Junior"))
        assertEquals(ChannelCategory.MUSIC, ChannelClassifier.classify("", "Muziki Gospel"))
        assertEquals(ChannelCategory.MOVIES, ChannelClassifier.classify(null, "Filamu za Afrika"))
        assertEquals(ChannelCategory.SERIES, ChannelClassifier.classify(null, "Tamthilia"))
        assertEquals(ChannelCategory.NEWS, ChannelClassifier.classify(null, "Habari Leo"))
        assertEquals(ChannelCategory.SPORTS, ChannelClassifier.classify(null, "Football Live"))
    }

    @Test fun unknownChannelsRemainInOther() {
        assertEquals(ChannelCategory.OTHER, ChannelClassifier.classify("General", "World Service"))
    }

    @Test fun categoryMatchingIsCaseInsensitiveAndUsesWordBoundaries() {
        assertEquals(ChannelCategory.MUSIC, ChannelClassifier.classify("MUSIQUE", "Station 1"))
        assertEquals(ChannelCategory.OTHER, ChannelClassifier.classify(null, "Kidsville Business Network"))
    }

    @Test fun stableIdPrefersTvgIdAndFallsBackToStreamUrl() {
        assertEquals("france24.fr", ChannelClassifier.stableId("France24.FR", "https://one.example/live"))
        assertEquals("https://one.example/live", ChannelClassifier.stableId(null, "https://one.example/live"))
    }
}
